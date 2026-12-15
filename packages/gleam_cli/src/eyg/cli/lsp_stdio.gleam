//// The stdio shell of the LSP server (weave.md W1.1): the event loop that
//// feeds bytes from standard input into `lsp.handle` and writes the replies
//// to standard output. All protocol logic lives in `lsp.gleam`; this module
//// owns only the loop, the mutable state the callbacks need, and the writes.
////
//// Same shape as `tui.execute`: a promise executor with mutable references
//// and guarded callbacks, so an exception in a late event cannot take the
//// process down without a report. Writes go through `io.print`, which is an
//// exact write with no trailing newline - the Content-Length framing
//// requires exact bytes, and the CLI's own stdout channel rides the same
//// primitive (`loam/system` write_stdout -> io.print).

import eyg/cli/lsp
import gleam/bool
import gleam/int
import gleam/io
import gleam/javascript/promise
import gleam/list
import gleam/string
import javascript/mutable_reference.{type MutableReference}
import plinthx/node/process
import plinthx/node/tty

pub fn execute() -> promise.Promise(Result(Int, String)) {
  let assert Ok(global_process) = process.get()
  let stdin = tty.stdin(global_process)
  let stdout = tty.stdout(global_process)
  // An LSP server reads a piped stdio; an interactive terminal is a mistake
  // worth naming, not a framing error worth guessing at.
  use <- bool.guard(
    tty.is_read_tty(stdin),
    promise.resolve(Error("the lsp server reads a piped stdio, not a terminal")),
  )

  let state_ref = mutable_reference.new(lsp.initial())
  let buffer_ref = mutable_reference.new("")
  let finished = mutable_reference.new(False)
  let listeners = mutable_reference.new([])

  promise.new(fn(resolve) {
    let finish = fn(result) {
      case mutable_reference.set(finished, True) {
        True -> Nil
        False -> resolve(result)
      }
    }
    // A promise executor catches exceptions even when invoked by a later
    // event.
    let guard = fn(action) {
      let _ =
        promise.new(fn(done) {
          case mutable_reference.get(finished) {
            True -> Nil
            False -> action()
          }
          done(Nil)
        })
        |> promise.rescue(fn(error) { finish(Error(string.inspect(error))) })
      Nil
    }
    let subscribe = fn(remove) {
      let _ = mutable_reference.update(listeners, fn(all) { [remove, ..all] })
      Nil
    }
    let write = fn(message: String) {
      io.print(
        "Content-Length: "
        <> int.to_string(string.byte_size(message))
        <> "\r\n\r\n"
        <> message,
      )
    }
    let on_text = fn(chunk) {
      use <- guard
      let buffered = mutable_reference.get(buffer_ref) <> chunk
      let _ = mutable_reference.set(buffer_ref, buffered)
      case lsp.frame_all(buffered) {
        Error(reason) -> finish(Error("lsp: " <> reason))
        Ok(#(messages, rest)) -> {
          let _ = mutable_reference.set(buffer_ref, rest)
          feed(messages, state_ref, write, finish)
        }
      }
    }
    guard(fn() {
      subscribe(tty.on_end(stdin, fn() { finish(Ok(0)) }))
      subscribe(tty.on_read_error(stdin, fn(reason) { finish(Error(reason)) }))
      subscribe(
        tty.on_write_error(stdout, fn(reason) { finish(Error(reason)) }),
      )
      subscribe(tty.on_text(stdin, on_text))
      Nil
    })
  })
  |> promise.map(fn(result) {
    list.each(mutable_reference.get(listeners), fn(remove) { remove() })
    tty.pause(stdin)
    result
  })
  |> promise.rescue(fn(error) { Error(string.inspect(error)) })
}

fn feed(
  messages: List(String),
  state_ref: MutableReference(lsp.State),
  write: fn(String) -> Nil,
  finish: fn(Result(Int, String)) -> Nil,
) -> Nil {
  case messages {
    [] -> Nil
    [message, ..rest] -> {
      let #(state, responses, stop) =
        lsp.handle(mutable_reference.get(state_ref), message)
      let _ = mutable_reference.set(state_ref, state)
      list.each(responses, write)
      // `exit` ends the session; well-behaved clients send nothing after
      // it, and a client that does is answered by closing, not by obeying.
      case stop {
        True -> finish(Ok(0))
        False -> feed(rest, state_ref, write, finish)
      }
    }
  }
}
