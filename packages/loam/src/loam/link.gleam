import eyg/analysis/type_/binding.{type Mono}
import eyg/analysis/type_/extern_ascription
import eyg/analysis/type_/isomorphic as t
import eyg/interpreter/expression
import eyg/interpreter/state
import eyg/ir/link
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/location
import eyg/parser/parser as parse
import gleam/int
import gleam/list
import gleam/result
import loam/execute
import loam/system
import touch_grass/source

/// Change B of the module-as-lambda proposal (spike/module-as-lambda/
/// PROPOSAL.md §3): loading a module that declares externs, with its
/// answers.
///
/// The loader consumes the declaration table the Change A parser builds and
/// links in §3's order: coverage (every extern has an answer), ascription
/// checking (the answer fits its parsed ascription, even when the module
/// body never uses the extern), fill (the answer's IR replaces the named
/// Vacant binding). A module that refuses to link never runs its code; a
/// filled module runs through the ordinary evaluation loop, so references
/// inside it resolve as any import does.
/// Why a module did not produce a value through `linked`.
pub type Outcome {
  /// The module source, or one of the answers, could not be read or parsed.
  Unreadable(message: String)
  /// The link refused the module — coverage or ascription. No module code ran.
  Refused(failure: link.Failure)
  /// The linked module failed while evaluating, with its own position and
  /// stack.
  EvaluationFailed(debug: state.Debug(source.Location))
}

/// Link `code` with `answers` — name to the EYG source of that extern's
/// value — and evaluate the result. References inside the module resolve
/// through the supplied state's hub, as any import does.
pub fn linked(
  code: String,
  origin: source.Origin,
  answers: List(#(String, String)),
  state: execute.State,
) -> system.Effect(#(Result(execute.Value, Outcome), execute.State)) {
  case plan(code, origin, answers) {
    Error(outcome) -> system.Done(#(Error(outcome), state))
    Ok(filled) ->
      system.then(
        execute.pure_loop(expression.execute(filled, []), state),
        fn(pair) {
          let #(outcome, state) = pair
          system.Done(#(result.map_error(outcome, EvaluationFailed), state))
        },
      )
  }
}

/// The pure half of `linked`: parse the module and its answers, check
/// coverage and ascriptions, and fill. The IR that comes back is what
/// `linked` evaluates; a refusal comes back before any module code runs.
pub fn plan(
  code: String,
  origin: source.Origin,
  answers: List(#(String, String)),
) -> Result(ir.Node(source.Location), Outcome) {
  case source.parse(code, origin) {
    Error(message) -> Error(Unreadable(message))
    Ok(module) ->
      case parser.block_with_declarations_from_string(code) {
        Error(_) ->
          // The same source parsed a moment ago; a grammar here and not
          // there would be a toolchain bug, not an authoring one.
          Error(Unreadable("the module source is invalid"))
        Ok(#(_, declarations, _)) ->
          case parse_answers(answers, origin) {
            Error(outcome) -> Error(outcome)
            Ok(answered) ->
              case coverage(declarations, answered) {
                Error(failure) -> Error(Refused(failure))
                Ok(Nil) ->
                  case ascriptions(declarations, answered) {
                    Error(failure) -> Error(Refused(failure))
                    Ok(Nil) -> Ok(link.fill(answered, module))
                  }
              }
          }
      }
  }
}

fn parse_answers(
  answers: List(#(String, String)),
  origin: source.Origin,
) -> Result(List(#(String, ir.Node(source.Location))), Outcome) {
  list.try_map(answers, fn(pair) {
    let #(name, code) = pair
    case source.parse(code, origin) {
      Ok(answer) -> Ok(#(name, answer))
      Error(message) ->
        Error(Unreadable("the answer for `" <> name <> "`: " <> message))
    }
  })
}

fn coverage(
  declarations: List(parse.Declaration),
  answered: List(#(String, ir.Node(source.Location))),
) -> Result(Nil, link.Failure) {
  let table =
    list.map(declarations, fn(declaration) {
      #(declaration.name, declaration.type_)
    })
  let names = list.map(answered, fn(pair) { pair.0 })
  case link.first_undefined(table, names) {
    Ok(Nil) -> Ok(Nil)
    Error(name) -> Error(link.UndefinedSymbol(name))
  }
}

/// Change C: every answer is checked against its parsed ascription, not only
/// where a use site happens to fix the type - an extern the module body never
/// uses is still checked, from the declaration table. An ascription the
/// checker cannot read (a type name it does not know, or text outside the
/// minimal grammar) keeps the ordinary verdict: Change B's category check,
/// not a guess.
fn ascriptions(
  declarations: List(parse.Declaration),
  answered: List(#(String, ir.Node(source.Location))),
) -> Result(Nil, link.Failure) {
  case
    list.try_map(declarations, fn(declaration) {
      case list.key_find(answered, declaration.name) {
        Ok(answer) ->
          case extern_ascription.parse(declaration.type_) {
            Ok(mono) ->
              ascribed(#(declaration.name, declaration.type_), answer, mono)
            Error(_) ->
              link.shape(
                #(declaration.name, declaration.type_),
                answer.0,
                position_of(answer),
              )
          }
        // Coverage has already refused a missing answer.
        Error(Nil) -> Ok(Nil)
      }
    })
  {
    Ok(_) -> Ok(Nil)
    Error(failure) -> Error(failure)
  }
}

/// A function ascription demands an answer callable to the ascription's
/// depth, its result checked against the residual type; a leaf ascription
/// demands a non-callable answer whose literal, if it is one, does not
/// contradict the leaf. Expressions of unknown type - variables,
/// applications - pass: link-time checking is shallow by design, full
/// inference stays the checker's job.
///
/// The answer travels as a node, not a bare expression: Change C4's refusal
/// names the answer's position, and the byte span lives on the node's
/// annotation. The walk descends through lambda bodies, so the position a
/// refusal carries is the construct that broke - not the lambda's head.
fn ascribed(
  declaration: #(String, String),
  answer: ir.Node(source.Location),
  mono: Mono,
) -> Result(Nil, link.Failure) {
  let #(name, ascribed_text) = declaration
  let #(answer_expr, answer_meta) = answer
  case mono {
    t.Fun(_, _, rest) ->
      case answer_expr {
        ir.Lambda(_, body) -> ascribed(declaration, body, rest)
        // A builtin's arity is opaque at link time; the category verdict
        // stands, and the checker sees it through use.
        ir.Builtin(..) -> Ok(Nil)
        _ ->
          Error(link.ShapeMismatch(
            name,
            ascribed_text,
            link.describe(answer_expr),
            position_of_meta(answer_meta),
          ))
      }
    _ ->
      case answer_expr {
        ir.Lambda(..) | ir.Builtin(..) ->
          Error(link.ShapeMismatch(
            name,
            ascribed_text,
            link.describe(answer_expr),
            position_of_meta(answer_meta),
          ))
        _ -> leaf(name, ascribed_text, mono, answer)
      }
  }
}

/// A leaf ascription against a non-callable answer: a known literal that is
/// not the leaf refuses; anything else - an unknown expression, or a leaf
/// outside the closed set - passes rather than guessing.
fn leaf(
  name: String,
  ascribed_text: String,
  mono: Mono,
  answer: ir.Node(source.Location),
) -> Result(Nil, link.Failure) {
  let #(answer_expr, answer_meta) = answer
  case mono, shallow(answer_expr) {
    t.String, Ok(t.String) -> Ok(Nil)
    t.Integer, Ok(t.Integer) -> Ok(Nil)
    t.Binary, Ok(t.Binary) -> Ok(Nil)
    t.String, Ok(_) ->
      Error(link.ShapeMismatch(
        name,
        ascribed_text,
        link.describe(answer_expr),
        position_of_meta(answer_meta),
      ))
    t.Integer, Ok(_) ->
      Error(link.ShapeMismatch(
        name,
        ascribed_text,
        link.describe(answer_expr),
        position_of_meta(answer_meta),
      ))
    t.Binary, Ok(_) ->
      Error(link.ShapeMismatch(
        name,
        ascribed_text,
        link.describe(answer_expr),
        position_of_meta(answer_meta),
      ))
    _, _ -> Ok(Nil)
  }
}

/// The answer's position for a refusal: the `line:column` of the node's
/// byte span, counted in the answer's own source. The node's annotation
/// carries the source the span was cut from (`Text(code, span)`), so the
/// walk and the text it counts cannot disagree - the same property the CLI's
/// carets have (ADR-008).
fn position_of(answer: ir.Node(source.Location)) -> String {
  let #(_, meta) = answer
  position_of_meta(meta)
}

fn position_of_meta(meta: source.Location) -> String {
  case meta {
    source.Location(_, source.Text(code: code, span: span)) ->
      case location.is_empty(span) {
        True -> ""
        False -> {
          let #(line, column) = location.position_at(code, span.0)
          int.to_string(line) <> ":" <> int.to_string(column)
        }
      }
    source.Location(_, source.Json) -> ""
  }
}

/// The type an IR literal carries by construction; everything else is
/// unknown at link time.
fn shallow(exp: ir.Expression(a)) -> Result(Mono, Nil) {
  case exp {
    ir.Integer(..) -> Ok(t.Integer)
    ir.String(..) -> Ok(t.String)
    ir.Binary(..) -> Ok(t.Binary)
    _ -> Error(Nil)
  }
}
