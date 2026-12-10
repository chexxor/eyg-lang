//// The CLI's one diagnostic channel.
////
//// Standard output carries what a command produces: an inferred type, a value,
//// IR JSON, generated JavaScript, a CID. Standard error carries why it did not.
//// One function writes a failure, so no command can choose a different stream
//// and `2>/dev/null` silences every command the same way.
////
//// The channel has two encodings, chosen by `--format`. Text is what a reader
//// sees; JSON is the same list of diagnostics for a tool. The stream does not
//// change with the encoding: a machine reading stderr and a human reading
//// stderr get the same report in different clothes.

import eyg/parser/diagnostic
import gleam/json
import gleam/option.{type Option, None, Some}
import gleam/string
import loam/system

/// How the channel encodes a failure.
pub type Format {
  /// The default: `error:`, `hint:`, then the file, line and caret.
  Text
  /// The same diagnostics as a JSON array. See `diagnostic.to_json`.
  Json
}

/// A failure the CLI reports, in the shape the channel can carry.
pub type Failure {
  /// Stage diagnostics: the parser's, the checker's or the runtime's. Each one
  /// names a position the reader can go to.
  Diagnostics(List(diagnostic.Diagnostic))
  /// Words from a boundary that has no position to name: reading a file, a hub
  /// call. The platform pair renders its failure in the text encoding the
  /// container produces - an `error:` row and a `hint:` row - so text mode
  /// writes it as it stands rather than through the renderer, which would
  /// decorate it twice, and machine mode decodes it back into the container's
  /// own `message` and `hint` fields. Words that are not in that shape stay
  /// one message with no hint.
  Words(String)
}

/// Stage diagnostics, each with a position.
pub fn diagnostics(list: List(diagnostic.Diagnostic)) -> Failure {
  Diagnostics(list)
}

/// A boundary failure that only has words.
pub fn words(reason: String) -> Failure {
  Words(reason)
}

/// Write the failure on standard error, then continue. The caller signals the
/// failure by exiting non-zero: the text is already on the channel.
pub fn write(
  failure: Failure,
  format: Format,
  then: fn(Nil) -> system.Effect(a),
) -> system.Effect(a) {
  let text = case failure, format {
    Diagnostics(diagnostics), Text -> diagnostic.render(diagnostics) <> "\n"
    // The machine form has no words-only shape: a boundary failure becomes one
    // host-stage diagnostic with no site, so a tool reads one kind of thing.
    Diagnostics(diagnostics), Json ->
      json.to_string(diagnostic.to_json(diagnostics)) <> "\n"
    Words(reason), Text -> reason <> "\n"
    Words(reason), Json -> {
      let #(message, hint) = split_host_words(reason)
      let host = case hint {
        Some(hint) -> diagnostic.host_hinted(message, hint)
        None -> diagnostic.host(message)
      }
      json.to_string(diagnostic.to_json([host])) <> "\n"
    }
  }
  system.write_stderr(text)
  |> system.then(then)
}

/// The boundary's words, decoded back into the container's own fields.
///
/// The platform pair (`loam/system.file_error`) renders its failure in the
/// shape the container's text encoding produces - an `error:` row and a
/// `hint:` row - so the machine form can decode it: the message without the
/// decoration, the hint in a field of its own.
///
/// The decode only accepts the shape the producer renders and no other: one
/// `hint:` row, and the hint is the last line with no newline in it (every
/// hint the tools have is a single line). A collision - a file path or a
/// boundary's own words that happen to carry a hint-shaped row - stays one
/// message with no hint rather than being mis-decoded into the wrong fields.
/// The channel between a boundary and this report is still words on a string;
/// carrying the pair typed would mean changing every command's error channel,
/// which is a larger refactor than this decoding guard needs.
fn split_host_words(reason: String) -> #(String, Option(String)) {
  case reason {
    "error: " <> rest ->
      case string.split(rest, "\nhint: ") {
        [message, hint] ->
          // The hint must be the last line: a newline in it means the words
          // are not the shape the producer renders.
          case string.contains(hint, "\n") {
            False -> #(message, Some(hint))
            True -> #(reason, None)
          }
        _ -> #(reason, None)
      }
    _ -> #(reason, None)
  }
}

/// A parse failure is a diagnostic, so it goes on the channel and the command
/// exits 1, rather than travelling up as text for someone else to print.
///
/// `share` and `publish` keep their parse step inside a bundle build whose
/// failure is a value their caller turns into a hub request, so a parse failure
/// there still travels as words on this channel; it is encoded as one host
/// stage in the machine form.
pub fn try_parse(
  parsed: Result(a, diagnostic.Diagnostic),
  format: Format,
  then: fn(a) -> system.Effect(Result(Int, String)),
) -> system.Effect(Result(Int, String)) {
  case parsed {
    Ok(source) -> then(source)
    Error(failure) -> {
      use Nil <- write(diagnostics([failure]), format)
      system.Done(Ok(1))
    }
  }
}

/// Findings a stage produced before the command made anything: an empty list
/// carries on, anything else stops the command. The report goes on the channel
/// and the exit says failure, and the command produces nothing on standard
/// output - a tool that captured the emitted JavaScript gets an empty file and a
/// diagnostic on stderr, not half a program.
///
/// Concrete in the command result type for the same reason as `try_parse`: the
/// `Ok(1)` it returns is an exit status, not a value the caller chooses.
pub fn halt_on(
  failures: List(diagnostic.Diagnostic),
  format: Format,
  then: fn(Nil) -> system.Effect(Result(Int, String)),
) -> system.Effect(Result(Int, String)) {
  case failures {
    [] -> then(Nil)
    _ -> {
      use Nil <- write(diagnostics(failures), format)
      system.Done(Ok(1))
    }
  }
}
