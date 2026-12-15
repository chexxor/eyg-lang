//// A shadow provenance tracer over the PURE subset of EYG IR (lever.md L1.1).
////
//// `eyg_interpreter` is a CEK machine whose `Value` carries no node path, and
//// that type is shared by the CLI, website, morph and overlay. Rather than
//// change it, lever evaluates the pure subset itself and returns, alongside
//// every value, the IR path that produced it. Programs that need builtins or
//// effects are refused (`Unsupported`) and fall through to the freshness gate
//// (L1.5): the real interpreter renders them, editing is not offered.
////
//// The tracer is the only evaluator for traced programs, so it is not an
//// optimizing one - pitfall 2 (source §1) is satisfied by construction.

import eyg/interpreter/value as v
import eyg/ir/tree as ir
import gleam/bit_array
import gleam/dict
import gleam/int
import gleam/list
import gleam/result
import gleam/string

/// The interpreter value type the tracer produces. The metadata parameter
/// matches the parser's spans; the effect-context parameter is unused (no
/// effects are traced), so it is `Nil`.
pub type TVal =
  v.Value(#(Int, Int), Nil)

/// A step from one IR node to a child node. A path is the list of steps from
/// the program's root node to the node in question, root step first.
pub type IrStep {
  /// The `definition` of a `let`.
  LetDef
  /// The `body` of a `let`.
  LetBody
  /// The `func` of an application.
  ApplyFunc
  /// The `argument` of an application.
  ApplyArg
  /// The `body` of a lambda.
  LambdaBody
}

pub type IrPath =
  List(IrStep)

/// Why a value is where it came from in the IR.
pub type Origin {
  /// A leaf produced by the IR node at this path - a literal, or any
  /// subexpression a lens may patch.
  At(path: IrPath)
  /// A record: the origin of each field, in field order.
  RecordFields(fields: List(#(String, Origin)))
  /// A list: the origin of each element, head first.
  Elements(elements: List(Origin))
  /// A tagged value: the origin of its payload.
  TagPayload(payload: Origin)
  /// Not traced to a single node: a builtin result, a closure, an inferred
  /// intermediate. Editing degrades to "show the code that made this" (L1.4).
  Computed(reason: String)
}

/// A value under trace: the interpreter value, its origin, and - for a
/// partially applied constructor - the arguments applied so far with their
/// provenance (the interpreter's `Value` keeps only the plain values).
pub type Traced {
  Traced(value: TVal, origin: Origin, pending: List(Traced))
}

pub type TraceError {
  /// A variable with no binding in scope.
  Unbound(name: String)
  /// Applied something that is not a function or constructor.
  NotAFunction(value: TVal)
  /// A construct outside the pure subset: a builtin, an effect, a reference,
  /// a hole. The message names it so the UI can say why editing is refused.
  Unsupported(reason: String)
  /// A record field access on a non-record, a list op on a non-list, etc.
  ShapeMismatch(what: String)
  /// A `match` with no matching case.
  NoMatch
  /// A hole: no value.
  Vacant
}

/// The evaluation environment: each bound name carries its traced value, so
/// provenance flows through `let` and lambda parameters.
pub type Env =
  dict.Dict(String, Traced)

pub fn empty_env() -> Env {
  dict.new()
}

/// Trace a whole program: its value and the origin of that value.
pub fn trace_program(node: ir.Node(#(Int, Int))) -> Result(Traced, TraceError) {
  trace(node, empty_env(), [])
}

fn child(path: IrPath, step: IrStep) -> IrPath {
  list.append(path, [step])
}

fn trace(
  node: ir.Node(#(Int, Int)),
  env: Env,
  path: IrPath,
) -> Result(Traced, TraceError) {
  let #(exp, _meta) = node
  case exp {
    // Literals: the origin is the node itself.
    ir.Integer(value:) -> Ok(leaf(v.Integer(value), path))
    ir.String(value:) -> Ok(leaf(v.String(value), path))
    ir.Binary(value:) -> Ok(leaf(v.Binary(value), path))

    // An empty record is the base of record construction.
    ir.Empty -> Ok(Traced(value: v.unit(), origin: At(path), pending: []))
    ir.Tail -> Ok(leaf(v.LinkedList([]), path))

    // Constructors: partial applications carried in `pending`.
    ir.Extend(label:) ->
      Ok(
        Traced(
          value: v.Partial(v.Extend(label), []),
          origin: computed("extend"),
          pending: [],
        ),
      )
    ir.Overwrite(label:) ->
      Ok(
        Traced(
          value: v.Partial(v.Overwrite(label), []),
          origin: computed("overwrite"),
          pending: [],
        ),
      )
    ir.Select(label:) ->
      Ok(
        Traced(
          value: v.Partial(v.Select(label), []),
          origin: computed("select"),
          pending: [],
        ),
      )
    ir.Tag(label:) ->
      Ok(
        Traced(
          value: v.Partial(v.Tag(label), []),
          origin: computed("tag"),
          pending: [],
        ),
      )
    ir.Cons ->
      Ok(
        Traced(
          value: v.Partial(v.Cons, []),
          origin: computed("cons"),
          pending: [],
        ),
      )
    ir.Case(label:) ->
      Ok(
        Traced(
          value: v.Partial(v.Match(label), []),
          origin: computed("match"),
          pending: [],
        ),
      )
    ir.NoCases ->
      Ok(
        Traced(
          value: v.Partial(v.NoCases, []),
          origin: computed("no cases"),
          pending: [],
        ),
      )

    ir.Variable(label:) ->
      case dict.get(env, label) {
        Ok(traced) -> Ok(traced)
        Error(Nil) -> Error(Unbound(label))
      }

    ir.Let(label, definition, body) -> {
      use bound <- result.try(trace(definition, env, child(path, LetDef)))
      let env = dict.insert(env, label, bound)
      trace(body, env, child(path, LetBody))
    }

    ir.Apply(func:, argument:) -> {
      use fun <- result.try(trace(func, env, child(path, ApplyFunc)))
      use arg <- result.try(trace(argument, env, child(path, ApplyArg)))
      apply(fun, arg, env)
    }

    ir.Lambda(label:, body:) ->
      // A closure value for fidelity; its application is handled in `apply`
      // by tracing the body with the parameter bound. Provenance through a
      // captured environment is not reconstructed here (Computed).
      Ok(
        Traced(
          value: v.Closure(param: label, body: body, env: []),
          origin: computed("lambda"),
          pending: [],
        ),
      )

    ir.Vacant -> Error(Vacant)
    ir.Builtin(identifier:) -> Error(Unsupported("builtin " <> identifier))
    ir.Reference(_) -> Error(Unsupported("module reference"))
    ir.Perform(label:) -> Error(Unsupported("effect " <> label))
    ir.Handle(label:) -> Error(Unsupported("effect handler " <> label))
  }
}

fn leaf(value: TVal, path: IrPath) -> Traced {
  Traced(value: value, origin: At(path), pending: [])
}

fn computed(reason: String) -> Origin {
  Computed(reason)
}

/// Apply a traced function/constructor to a traced argument, mirroring
/// `eyg_interpreter`'s `call` for the pure subset.
fn apply(fun: Traced, arg: Traced, env: Env) -> Result(Traced, TraceError) {
  case fun.value {
    v.Closure(param:, body:, ..) -> {
      // The body is traced for its value, but its origin is marked Computed:
      // the body's IR path is relative to the lambda's definition site, not
      // the application site, so a patch here would point at the wrong node.
      // Closures are not editable handles at M1 (L1.4 degrades to "show the
      // code").
      let env = dict.insert(env, param, arg)
      use traced <- result.try(trace(body, env, []))
      Ok(
        Traced(
          value: traced.value,
          origin: computed("lambda application"),
          pending: [],
        ),
      )
    }

    v.Partial(switch:, ..) ->
      case switch, fun.pending {
        // Extend/Overwrite: first argument is the field value, second is the
        // record being extended.
        v.Extend(label), [] ->
          Ok(
            Traced(
              value: v.Partial(v.Extend(label), [arg.value]),
              origin: computed("extend"),
              pending: [arg],
            ),
          )
        v.Extend(label), [value] -> {
          use fields <- result.try(record_fields(arg.value))
          let fields = dict.insert(fields, label, value.value)
          Ok(
            Traced(
              value: v.Record(fields),
              origin: extend_origin(arg.origin, label, value.origin),
              pending: [],
            ),
          )
        }

        v.Overwrite(label), [] ->
          Ok(
            Traced(
              value: v.Partial(v.Overwrite(label), [arg.value]),
              origin: computed("overwrite"),
              pending: [arg],
            ),
          )
        v.Overwrite(label), [value] -> {
          use fields <- result.try(record_fields(arg.value))
          use _ <- result.try(
            dict.get(fields, label)
            |> result.replace_error(ShapeMismatch("overwrite a missing field")),
          )
          let fields = dict.insert(fields, label, value.value)
          Ok(
            Traced(
              value: v.Record(fields),
              origin: extend_origin(arg.origin, label, value.origin),
              pending: [],
            ),
          )
        }

        // Select: one argument, the record; the result is one field.
        v.Select(label), [] -> {
          use fields <- result.try(record_fields(arg.value))
          use field <- result.try(
            dict.get(fields, label)
            |> result.replace_error(ShapeMismatch("missing field " <> label)),
          )
          Ok(
            Traced(
              value: field,
              origin: select_origin(arg.origin, label),
              pending: [],
            ),
          )
        }

        // Tag: one argument, the payload.
        v.Tag(label), [] ->
          Ok(
            Traced(
              value: v.Tagged(label, arg.value),
              origin: TagPayload(arg.origin),
              pending: [],
            ),
          )

        // Cons: first argument is the element, second is the list.
        v.Cons, [] ->
          Ok(
            Traced(
              value: v.Partial(v.Cons, [arg.value]),
              origin: computed("cons"),
              pending: [arg],
            ),
          )
        v.Cons, [element] -> {
          use elements <- result.try(list_elements(arg.value))
          Ok(
            Traced(
              value: v.LinkedList([element.value, ..elements]),
              origin: Elements([element.origin, ..list_origin(arg.origin)]),
              pending: [],
            ),
          )
        }

        // Match: two arguments (matching branch, otherwise), then the tagged
        // value.
        v.Match(label), [branch, otherwise] -> {
          use tagged <- result.try(tagged_value(arg.value))
          let #(matched_label, inner) = tagged
          case matched_label == label {
            // The interpreter applies the matching branch to the tag's inner
            // value, and the otherwise branch to the whole tagged value.
            True ->
              apply(
                branch,
                Traced(
                  value: inner,
                  origin: computed("match payload"),
                  pending: [],
                ),
                env,
              )
            False -> apply(otherwise, arg, env)
          }
        }

        v.NoCases, [] -> Error(NoMatch)

        switch, _pending ->
          // Any other partial application (including builtins collected as
          // partials) is outside the traced subset.
          Error(Unsupported(describe_switch(switch)))
      }

    other -> Error(NotAFunction(other))
  }
}

fn record_fields(value: TVal) -> Result(dict.Dict(String, TVal), TraceError) {
  case value {
    v.Record(fields) -> Ok(fields)
    _ -> Error(ShapeMismatch("expected a record"))
  }
}

fn list_elements(value: TVal) -> Result(List(TVal), TraceError) {
  case value {
    v.LinkedList(elements) -> Ok(elements)
    _ -> Error(ShapeMismatch("expected a list"))
  }
}

fn tagged_value(value: TVal) -> Result(#(String, TVal), TraceError) {
  case value {
    v.Tagged(label, inner) -> Ok(#(label, inner))
    _ -> Error(ShapeMismatch("expected a tagged value"))
  }
}

/// The origin of a record after `label` is (re)bound to `value_origin`.
fn extend_origin(base: Origin, label: String, value_origin: Origin) -> Origin {
  case base {
    RecordFields(fields) -> {
      let fields = case list.key_find(fields, label) {
        Ok(_) ->
          list.map(fields, fn(field) {
            case field.0 == label {
              True -> #(label, value_origin)
              False -> field
            }
          })
        Error(Nil) -> list.append(fields, [#(label, value_origin)])
      }
      RecordFields(fields)
    }
    // Extending an empty record (or a non-record-shaped origin) starts the
    // field list.
    _ -> RecordFields([#(label, value_origin)])
  }
}

/// The origin of one field of a record value.
fn select_origin(base: Origin, label: String) -> Origin {
  case base {
    RecordFields(fields) ->
      case list.key_find(fields, label) {
        Ok(field_origin) -> field_origin
        Error(Nil) -> Computed("missing field " <> label)
      }
    _ -> Computed("field " <> label <> " of an untraced record")
  }
}

/// The origins of a list value's elements.
fn list_origin(base: Origin) -> List(Origin) {
  case base {
    Elements(elements) -> elements
    _ -> []
  }
}

fn describe_switch(switch: v.Switch(Nil)) -> String {
  case switch {
    v.Cons -> "cons"
    v.Extend(label:) -> "extend " <> label
    v.Overwrite(label:) -> "overwrite " <> label
    v.Select(label:) -> "select " <> label
    v.Tag(label:) -> "tag " <> label
    v.Match(label:) -> "match " <> label
    v.NoCases -> "no cases"
    v.Perform(label:) -> "perform " <> label
    v.Handle(label:) -> "handle " <> label
    v.Resume(_) -> "resume"
    v.Builtin(identifier:) -> "builtin " <> identifier
  }
}

/// Render any traced-subset value to a comparable string, independent of the
/// value's type parameters, so the cross-check test can compare the tracer's
/// value against the real interpreter's.
pub fn show(value: v.Value(a, b)) -> String {
  case value {
    v.Integer(value:) -> int_show(value)
    v.String(value:) -> "\"" <> value <> "\""
    v.Binary(value:) -> "bytes(" <> int_show(bit_size(value)) <> ")"
    v.LinkedList(elements:) ->
      "[" <> string.join(list.map(elements, show), ", ") <> "]"
    v.Record(fields:) ->
      "{"
      <> string.join(
        list.map(
          fields
            |> dict.to_list
            |> list.sort(fn(a, b) { string.compare(a.0, b.0) }),
          fn(field) { field.0 <> ": " <> show(field.1) },
        ),
        ", ",
      )
      <> "}"
    v.Tagged(label:, value:) -> label <> "(" <> show(value) <> ")"
    v.Closure(param:, ..) -> "lambda(" <> param <> ")"
    v.Partial(switch:, ..) -> describe_switch_nil(switch)
  }
}

fn describe_switch_nil(switch: v.Switch(b)) -> String {
  // `show` is generic over the context parameter, so it cannot call
  // `describe_switch` (fixed at Nil); re-describe here.
  case switch {
    v.Cons -> "cons"
    v.Extend(label:) -> "extend " <> label
    v.Overwrite(label:) -> "overwrite " <> label
    v.Select(label:) -> "select " <> label
    v.Tag(label:) -> "tag " <> label
    v.Match(label:) -> "match " <> label
    v.NoCases -> "no cases"
    v.Perform(label:) -> "perform " <> label
    v.Handle(label:) -> "handle " <> label
    v.Resume(_) -> "resume"
    v.Builtin(identifier:) -> "builtin " <> identifier
  }
}

fn int_show(value: Int) -> String {
  int.to_string(value)
}

fn bit_size(value: BitArray) -> Int {
  bit_array.byte_size(value)
}
