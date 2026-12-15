import eyg/analysis/inference/levels_j/nearby
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result.{try}
import gleam/set

// A builtin a program is allowed to name, with the shape the contract declares
// for it. `callbacks` is ["*"] when the entry resumes with whatever effect row
// is in scope - today's behaviour - and a list of labels when the entry is
// restricted to those labels.
pub type Grant {
  Grant(type_: binding.Poly, kind: String, callbacks: List(String))
}

pub type Context {
  Context(
    env: List(#(String, binding.Poly)),
    eff: binding.Mono,
    level: Int,
    bindings: Dict(Int, binding.Binding),
    expected_type: Option(binding.Mono),
    /// The module's extern declaration table: name to the type its
    /// ascription declares. A `Let` whose value is a Vacant with a name in
    /// this table is a declared hole of that type, not unfinished code
    /// (notes/externs-checker-design.md, Decision 2). Value semantics do
    /// not move: the Vacant still fails at run time.
    declarations: Dict(String, binding.Mono),
    // The granted set. Empty means "no builtin is available"; the callers that
    // build a context always fill it, either from spec/builtins.json or from
    // the fallback table in `builtins()`.
    builtins: Dict(String, Grant),
  )
}

/// pure creates a new inference context to infer an expression with no effects.
/// Any effect from the expression will be a type error
pub fn pure() {
  let bindings = dict.new()
  Context([], t.Empty, 1, bindings, None, dict.new(), default_grant())
}

/// unpure creates a new inference context which accepts any effect.
pub fn unpure() {
  let bindings = dict.new()
  let #(t, bindings) = binding.mono(1, bindings)
  Context([], t, 1, bindings, None, dict.new(), default_grant())
}

pub fn with_effect(context, label, lift, lower) {
  let Context(eff:, ..) = context
  let eff = t.EffectExtend(label, #(lift, lower), eff)
  Context(..context, eff:)
}

pub fn with_effects(context: Context, effects) {
  list.fold_right(effects, context, fn(context, effect) {
    let #(label, #(lift, lower)) = effect
    with_effect(context, label, lift, lower)
  })
}

/// Replace the builtin set the expression is inferred against. This is the
/// primitive half of the surface: `infer.with_effects(...)` says which labels
/// a program may perform, `infer.with_builtins(...)` says which primitives it
/// may call. A name outside the grant is a check-time error, not a run-time
/// break.
pub fn with_builtins(
  context: Context,
  grant: List(#(String, Grant)),
) -> Context {
  Context(..context, builtins: dict.from_list(grant))
}

/// Require the expression's result to match this monotype. The caller must
/// register its variables in the context's bindings, as with scope and effect
/// types. Calling this again replaces the previous expectation.
pub fn with_expected_type(context: Context, expected: binding.Mono) -> Context {
  Context(..context, expected_type: Some(expected))
}

/// Carry the module's extern declaration table into inference: every name in
/// it turns the Vacant bound to that name into a declared hole of the
/// ascribed type (see `Context.declarations`).
pub fn with_declarations(
  context: Context,
  declarations: Dict(String, binding.Mono),
) -> Context {
  Context(..context, declarations:)
}

pub type Analysis(meta) {
  Analysis(
    bindings: Dict(Int, binding.Binding),
    tree: ir.Node(
      #(
        Result(Nil, error.Reason),
        binding.Mono,
        binding.Mono,
        List(#(String, binding.Poly)),
      ),
    ),
    original: ir.Node(meta),
  )
}

pub fn check(context: Context, source: ir.Node(a)) -> Step(Analysis(_)) {
  let Context(
    env:,
    eff:,
    level:,
    bindings:,
    expected_type:,
    declarations:,
    builtins:,
  ) = context
  use #(bindings, _type, _eff, tree) <- bind(do_infer(
    source,
    env,
    eff,
    level,
    bindings,
    declarations,
    builtins,
  ))
  // TODO make opaque analysis
  let analysis = Analysis(bindings:, tree:, original: source)
  Done(case expected_type {
    None -> analysis
    Some(expected) -> check_expected_type(analysis, expected, level)
  })
}

fn check_expected_type(analysis, expected, level) {
  let Analysis(bindings:, tree:, ..) = analysis
  let #(expression, #(result, type_, eff, env)) = tree
  case unify.unify_with_bindings(type_, expected, level, bindings) {
    Ok(bindings) -> Analysis(..analysis, bindings:)
    Error(#(reason, bindings)) -> {
      let result = case result {
        Ok(Nil) -> Error(reason)
        Error(_) -> result
      }
      let tree = #(expression, #(result, type_, eff, env))
      Analysis(..analysis, bindings:, tree:)
    }
  }
}

pub fn check_with_references(context: Context, refs, source: ir.Node(_)) {
  loop_with_references(check(context, source), refs)
}

fn loop_with_references(step, refs) {
  case step {
    Done(analysis) -> analysis
    Lookup(reference:, resume:) -> {
      let result = case reference {
        ir.Content(cid) | ir.Pinned(ir.Release(module: cid, ..)) ->
          dict.get(refs, cid)

        _ -> Error(Nil)
      }
      loop_with_references(resume(result), refs)
    }
  }
}

pub fn missing_references(inference) {
  error.missing_references(all_errors(inference))
}

/// One reported error, with what the analysis knows about the node it blames.
///
/// `context` is what lets a report name the unresolved parts of a type instead
/// of printing the number inference gave them, and say whether the node was
/// handed to a function or applied as one.
pub type Report(a) {
  Report(
    node: a,
    reason: error.Reason,
    context: debug.Context,
    origin: Option(Origin(a)),
  )
}

/// What set one side of a mismatch, and the node the reader can see.
///
/// A mismatch says what type a position needs; an origin says which construct
/// made that position need it, so the requirement is not a bare assertion. The
/// CLI turns an origin into a second site beside the caret.
pub type Origin(a) {
  Origin(node: a, by: By)
}

pub type By {
  /// The callee's own parameter type set the requirement:
  /// `!int_add(1, "2")`.
  Parameter
  /// A use in the body of a lambda definition fixed the parameter:
  /// `let f = (x) -> { !int_add(x, 1) }  f("s")`.
  Body
  /// The callee's own definition set the requirement.
  Definition
  /// The first element of a list literal set the element type:
  /// `[1, "a"]`.
  Element
  /// The application itself is what requires a function: `1(2)`.
  /// (`Offender` already owns the name `Application` in this module.)
  Applied
}

/// Every error of an analysis, each with the reason resolved against the
/// retained bindings, the context of the node it was blamed on, and what set
/// the requirement when the reason is a type mismatch.
pub fn all_reports(inference: Analysis(a)) -> List(Report(a)) {
  let Analysis(bindings, acc, source) = inference
  let meta = ir.get_annotation(source)
  let info = ir.get_annotation(acc)
  let where_ = places(acc, debug.Application)
  let origins = origins(source, [], None)
  let assert Ok(zip) = list.strict_zip(meta, list.zip(info, where_))
  let assert Ok(zip) = list.strict_zip(origins, zip)

  zip
  |> list.filter_map(fn(entry) {
    let #(origin, pair) = entry
    let #(node, info) = pair
    let #(result, type_, eff, _scope) = info.0
    case result {
      Ok(Nil) -> Error(Nil)
      Error(reason) ->
        Ok(Report(
          node: node,
          reason: error.resolve(reason, bindings),
          context: report_context(type_, eff, info.1, bindings),
          origin: origin,
        ))
    }
  })
}

pub fn all_errors(inference) {
  all_reports(inference)
  |> list.map(fn(report) { #(report.node, report.reason) })
}

fn report_context(
  type_: binding.Mono,
  eff: binding.Mono,
  place: Place,
  bindings: Dict(Int, binding.Binding),
) -> debug.Context {
  let names = case place.owner {
    Some(owner) ->
      debug.name_vars_of(
        binding.resolve(type_, bindings),
        binding.resolve(eff, bindings),
        owner,
      )
    None -> dict.new()
  }
  debug.Context(role: place.role, names: names)
}

/// Where a node stands in the construct that failed, and the name the reader
/// would use for it.
type Place {
  Place(role: debug.Role, owner: Option(String))
}

/// What each node of the inferred tree was doing, in the order `get_annotation`
/// reads the tree. A child of an application is either the thing applied or the
/// thing given to it, which is exactly the difference between `5(1)` being about
/// `5` and `!int_add(n, "str")` being about `"str"`.
fn places(node: ir.Node(a), role: debug.Role) -> List(Place) {
  let #(exp, _meta) = node
  let at = Place(role: role, owner: owner_of(exp))
  case exp {
    ir.Lambda(_, body) -> [at, ..places(body, debug.Application)]
    ir.Apply(func, argument) -> [
      at,
      ..list.append(
        places(func, debug.Callee),
        places(argument, debug.Argument),
      )
    ]
    ir.Let(_, definition, body) -> [
      at,
      ..list.append(
        places(definition, debug.Application),
        places(body, debug.Application),
      )
    ]
    _ -> [at]
  }
}

/// One origin per node, in the pre-order `ir.get_annotation` reads the tree.
///
/// A node is blamed for a mismatch in one of two structural positions. The
/// argument of an application carries the origin of the construct the
/// requirement came from - the callee's parameter, the body use that fixed a
/// lambda parameter, or the first element of a list literal. The callee of an
/// application carries the application itself: `1(2)` needs a function because
/// it is an application. The application node, a lambda body and a let
/// definition are not blamed positions and carry none.
///
/// `enclosing` are the let definitions visible at this node, innermost first;
/// they are what a callee variable's origin is looked up in.
fn origins(
  source: ir.Node(a),
  enclosing: List(#(String, ir.Node(a))),
  blamed: Option(Origin(a)),
) -> List(Option(Origin(a))) {
  let #(exp, meta) = source
  case exp {
    ir.Apply(func, argument) ->
      list.append(
        [blamed],
        list.append(
          origins(func, enclosing, Some(Origin(node: meta, by: Applied))),
          origins(argument, enclosing, argument_origin(func, enclosing)),
        ),
      )
    ir.Lambda(_, body) -> list.append([blamed], origins(body, enclosing, None))
    ir.Let(label, definition, body) ->
      list.append(
        [blamed],
        list.append(
          origins(definition, enclosing, None),
          origins(body, [#(label, definition), ..enclosing], None),
        ),
      )
    _ -> [blamed]
  }
}

/// What set the requirement on the argument of an application: the callee,
/// followed down its own applications to the construct that gives the type.
fn argument_origin(
  func: ir.Node(a),
  enclosing: List(#(String, ir.Node(a))),
) -> Option(Origin(a)) {
  let #(exp, meta) = func
  case exp {
    ir.Builtin(_) -> Some(Origin(node: meta, by: Parameter))
    // A list literal is nested cons applications; the leftmost one carries the
    // first element, and that element is what sets the type of the whole list.
    ir.Apply(#(ir.Cons, _cons), item) -> Some(Origin(node: item.1, by: Element))
    ir.Apply(inner, _argument) -> argument_origin(inner, enclosing)
    ir.Variable(label) -> variable_origin(label, meta, enclosing)
    _ -> Some(Origin(node: meta, by: Parameter))
  }
}

/// The definition a callee variable resolves to, and what in it fixed the
/// parameter's type. A variable no visible let binds is pointed at as it is.
fn variable_origin(
  label: String,
  callee: a,
  enclosing: List(#(String, ir.Node(a))),
) -> Option(Origin(a)) {
  case list.key_find(enclosing, label) {
    Error(Nil) -> Some(Origin(node: callee, by: Parameter))
    Ok(definition) ->
      case definition {
        #(ir.Lambda(parameter, body), meta) ->
          case body_use(body, parameter) {
            Ok(fixing) -> Some(Origin(node: fixing, by: Body))
            Error(Nil) -> Some(Origin(node: meta, by: Definition))
          }
        #(_, meta) -> Some(Origin(node: meta, by: Definition))
      }
  }
}

/// The first application in a lambda body that gives the parameter to
/// something: the use that fixed the parameter's type. Pre-order, so the
/// application a reader sees as one use is found before its parts.
fn body_use(node: ir.Node(a), parameter: String) -> Result(a, Nil) {
  let #(exp, meta) = node
  case exp {
    ir.Apply(func, argument) ->
      case uses(argument, parameter) {
        True -> Ok(meta)
        False ->
          case body_use(func, parameter) {
            Error(Nil) -> body_use(argument, parameter)
            result -> result
          }
      }
    ir.Lambda(_, body) -> body_use(body, parameter)
    ir.Let(_, definition, body) ->
      case body_use(definition, parameter) {
        Error(Nil) -> body_use(body, parameter)
        result -> result
      }
    _ -> Error(Nil)
  }
}

/// Whether a label appears anywhere in a node's subtree.
fn uses(node: ir.Node(a), label: String) -> Bool {
  case node {
    #(ir.Variable(name), _) -> name == label
    _ -> list.any(ir.children(node), fn(child) { uses(child, label) })
  }
}

/// The name a node already has in the reader's source, if it has one.
fn owner_of(exp: ir.Expression(a)) -> Option(String) {
  case exp {
    ir.Variable(label) -> Some(label)
    ir.Builtin(identifier) -> Some("!" <> identifier)
    ir.Lambda(label, _) -> Some(label)
    _ -> None
  }
}

/// Information attached to one node. Types in status, type and effect are
/// resolved against the analysis bindings; scope retains polymorphic schemes.
pub type NodeInfo {
  NodeInfo(
    status: Result(Nil, error.Reason),
    type_: binding.Mono,
    effect: binding.Mono,
    scope: List(#(String, binding.Poly)),
  )
}

/// Looks up a node by its original annotation. An erroneous node still returns
/// `Ok(NodeInfo(...))` with its error in `status` and its best-effort type.
/// `Error(Nil)` means no matching annotation was found.
pub fn info_at(inference: Analysis(a), desired: a) -> Result(NodeInfo, Nil) {
  let Analysis(bindings, acc, source) = inference
  let meta = ir.get_annotation(source)
  let info = ir.get_annotation(acc)
  let assert Ok(info) = list.strict_zip(meta, info)
  info
  |> list.find_map(fn(pair) {
    let #(meta, info) = pair
    case meta == desired {
      True -> {
        let #(status, type_, effect, scope) = info
        Ok(NodeInfo(
          status: result.map_error(status, error.resolve(_, bindings)),
          type_: binding.resolve(type_, bindings),
          effect: binding.resolve(effect, bindings),
          scope:,
        ))
      }
      False -> Error(Nil)
    }
  })
}

pub fn type_at(inference: Analysis(_), desired) {
  use info <- try(info_at(inference, desired))
  Ok(info.type_)
}

pub fn scope_at(inference: Analysis(_), desired) {
  use info <- try(info_at(inference, desired))
  Ok(info.scope)
}

pub fn arity_at(inference: Analysis(_), desired) {
  use type_ <- try(type_at(inference, desired))
  count_args(type_)
}

pub fn count_args(type_) {
  case type_ {
    t.Fun(_, _, return) -> Ok(do_count_args(return, 1))
    _ -> Error(Nil)
  }
}

fn do_count_args(type_, acc) {
  case type_ {
    t.Fun(_, _, return) -> do_count_args(return, acc + 1)
    _ -> acc
  }
}

/// Returns the top type from the analysis over an expression
pub fn type_(inference) {
  let Analysis(bindings, acc, _source) = inference
  let #(_tree, #(_error, type_, _eff, _env)) = acc
  binding.resolve(type_, bindings)
}

pub fn poly_type(inference) {
  let Analysis(bindings, acc, _source) = inference
  let #(_tree, #(_error, type_, _eff, _env)) = acc
  let mono = binding.resolve(type_, bindings)
  binding.gen(mono, 0, bindings)
}

// --- old direct code

fn open_effect(eff, level, bindings) {
  case eff {
    t.Empty -> binding.mono(level, bindings)
    t.EffectExtend(label, type_, eff) -> {
      let #(eff, bindings) = open_effect(eff, level, bindings)
      #(t.EffectExtend(label, type_, eff), bindings)
    }
    other -> #(other, bindings)
  }
}

fn open(type_, level, bindings) {
  case type_ {
    t.Fun(args, eff, ret) -> {
      let #(eff, bindings) = open_effect(eff, level, bindings)
      let #(ret, bindings) = open(ret, level, bindings)
      #(t.Fun(args, eff, ret), bindings)
    }
    other -> #(other, bindings)
  }
}

pub fn ftv(type_) {
  case type_ {
    t.Var(x) -> set.from_list([x])
    t.Fun(arg, eff, ret) -> set.union(ftv(arg), set.union(ftv(eff), ftv(ret)))
    t.Integer | t.Binary | t.String -> set.new()
    t.List(el) -> ftv(el)
    t.Record(rows) -> ftv(rows)
    t.Union(inner) -> ftv(inner)
    t.Empty -> set.new()
    t.RowExtend(_, field, tail) -> set.union(ftv(field), ftv(tail))
    t.EffectExtend(_, #(lift, reply), tail) ->
      set.union(ftv(lift), set.union(ftv(reply), ftv(tail)))
    t.Never -> set.new()
    t.Promise(inner) -> ftv(inner)
  }
}

fn close(type_, level, bindings) {
  case binding.resolve(type_, bindings) {
    t.Fun(arg, eff, ret) -> {
      let eff = close_eff(arg, eff, ret, level, bindings)
      t.Fun(arg, eff, close(ret, level, bindings))
    }
    _ -> type_
  }
}

fn close_eff(arg, eff, ret, level, bindings) {
  let #(last, mapped) = eff_tail(eff)
  case last {
    Ok(i) -> {
      //  can only close if would also generalise
      let assert Ok(binding.Unbound(l)) = dict.get(bindings, i)
      case !set.contains(set.union(ftv(arg), ftv(ret)), i) && l > level {
        True -> mapped
        False -> eff
      }
    }
    Error(Nil) -> eff
  }
}

fn eff_tail(eff) {
  case eff {
    t.Var(x) -> #(Ok(x), t.Empty)
    t.EffectExtend(l, f, tail) -> {
      let #(result, tail) = eff_tail(tail)
      #(result, t.EffectExtend(l, f, tail))
    }
    _ -> #(Error(Nil), eff)
  }
}

pub type Env =
  List(#(String, binding.Poly))

pub type Step(a) {
  Done(a)
  Lookup(
    reference: ir.Reference,
    resume: fn(Result(binding.Poly, Nil)) -> Step(a),
  )
}

pub fn bind(step: Step(a), f: fn(a) -> Step(b)) -> Step(b) {
  case step {
    Done(value) -> f(value)
    Lookup(reference:, resume:) ->
      Lookup(reference:, resume: fn(answer) { bind(resume(answer), f) })
  }
}

// What inference records on a node: its status, best effort type and effect,
// and the scope it was checked in.
type Meta =
  #(Result(Nil, error.Reason), binding.Mono, binding.Mono, Env)

type Offender {
  Argument
  Caller
  Application
}

/// Which node a failed unification belongs to. When the callee is a function it
/// is the argument that disagrees (`!int_add(n, "str")` is about `"str"`,
/// `perform Log(5)` is about `5`); when the callee is not a function it is the
/// callee (`5(1)` is about `5`). The application keeps the diagnostic only when
/// neither child can carry it, so one failure is reported once, at the construct
/// the reader has to fix.
///
/// Blaming also decides which side of a `TypeMismatch` is `supplied`: the pair
/// reached us as `(built from the argument, the callee)`, which is the truth
/// about the argument and the inverse truth about the callee. The `Caller` case
/// therefore flips it with `error.swap` so a report never has to know which
/// order `unify` happened to be called in.
/// The effect labels the row in scope carries, in row order. A variable tail
/// is followed through its binding; an unbound tail, the empty row, or any
/// non-row ends the walk. The step cap is defence only: a well-formed row is
/// finite - the occurs check rejects a cyclic one - and a pathological row
/// ends the walk instead of the report.
fn effect_labels(eff, bindings) -> List(String) {
  effect_labels_go(eff, bindings, 0)
}

fn effect_labels_go(eff, bindings, depth: Int) -> List(String) {
  case depth > 256 {
    True -> []
    False ->
      case binding.resolve(eff, bindings) {
        t.EffectExtend(label, _, rest) -> [
          label,
          ..effect_labels_go(rest, bindings, depth + 1)
        ]
        t.Empty -> []
        _ -> []
      }
  }
}

fn blame(
  fun: ir.Node(Meta),
  arg: ir.Node(Meta),
  ty_fun: binding.Mono,
  reason: error.Reason,
  bindings: Dict(Int, binding.Binding),
) -> #(ir.Node(Meta), ir.Node(Meta), Result(Nil, error.Reason)) {
  let #(fun_exp, #(fun_status, fun_type, fun_eff, fun_env)) = fun
  let #(arg_exp, #(arg_status, arg_type, arg_eff, arg_env)) = arg
  let offender = case reason, binding.resolve(ty_fun, bindings) {
    error.TypeMismatch(_, _), t.Fun(..) -> Argument
    error.TypeMismatch(_, _), _ -> Caller
    _, _ -> Application
  }
  case offender, arg_status, fun_status {
    Argument, Ok(Nil), _ -> #(
      fun,
      #(arg_exp, #(Error(reason), arg_type, arg_eff, arg_env)),
      Ok(Nil),
    )
    Caller, _, Ok(Nil) -> #(
      #(fun_exp, #(Error(error.swap(reason)), fun_type, fun_eff, fun_env)),
      arg,
      Ok(Nil),
    )
    _, _, _ -> #(fun, arg, Error(reason))
  }
}

pub fn do_infer(
  source,
  env,
  eff,
  level,
  bindings,
  declarations: Dict(String, binding.Mono),
  builtins: Dict(String, Grant),
) -> Step(_) {
  let #(exp, _meta) = source
  case exp {
    ir.Variable(x) ->
      case list.key_find(env, x) {
        Ok(scheme) -> {
          let #(type_, bindings) = binding.instantiate(scheme, level, bindings)
          let #(type_, bindings) = open(type_, level, bindings)
          let meta = #(Ok(Nil), type_, t.Empty, env)
          Done(#(bindings, type_, eff, #(ir.Variable(x), meta)))
        }
        Error(Nil) -> {
          let #(type_, bindings) = binding.mono(level, bindings)
          // The environment is in scope here and nowhere else in the report
          // path: candidates are ranked now, or never.
          let candidates =
            nearby.nearby(x, list.map(env, fn(entry) { entry.0 }), 3)
          let meta = #(
            Error(error.MissingVariable(label: x, candidates: candidates)),
            type_,
            t.Empty,
            env,
          )
          Done(#(bindings, type_, eff, #(ir.Variable(x), meta)))
        }
      }
    ir.Lambda(x, body) -> {
      let #(type_x, bindings) = binding.mono(level, bindings)
      let assert t.Var(i) = type_x
      let scheme_x = t.Var(#(False, i))
      let level = level + 1
      let #(type_eff, bindings) = binding.mono(level, bindings)

      use #(bindings, type_r, type_eff, inner) <- bind(do_infer(
        body,
        [#(x, scheme_x), ..env],
        type_eff,
        level,
        bindings,
        declarations,
        builtins,
      ))

      let type_ = t.Fun(type_x, type_eff, type_r)
      let level = level - 1
      let record = close(type_, level, bindings)
      let meta = #(Ok(Nil), record, t.Empty, env)
      Done(#(bindings, type_, eff, #(ir.Lambda(x, inner), meta)))
    }
    ir.Apply(fun, arg) -> {
      // Effects are passed to inner infer because they are effect for creating evaluatin the func and arg,
      // not the effect of applying them
      let level = level + 1
      use #(bindings, ty_fun, eff, fun) <- bind(do_infer(
        fun,
        env,
        eff,
        level,
        bindings,
        declarations,
        builtins,
      ))
      use #(bindings, ty_arg, eff, arg) <- bind(do_infer(
        arg,
        env,
        eff,
        level,
        bindings,
        declarations,
        builtins,
      ))

      let #(ty_ret, bindings) = binding.mono(level, bindings)
      let #(test_eff, bindings) = binding.mono(level, bindings)

      let #(bindings, mismatch) = case
        unify.unify_with_bindings(
          t.Fun(ty_arg, test_eff, ty_ret),
          ty_fun,
          level,
          bindings,
        )
      {
        Ok(bindings) -> #(bindings, Ok(Nil))
        Error(#(reason, bindings)) -> #(bindings, Error(reason))
      }

      let level = level - 1
      // At this point we just check that the effects would generalise a level up.
      // It doesn't matter if the eftects are in arg because we apply the arg here
      // so we're only interested in final effects
      let #(last, mapped) = eff_tail(binding.resolve(test_eff, bindings))
      let raised = case last {
        Error(Nil) -> test_eff
        Ok(i) -> {
          let assert Ok(binding) = dict.get(bindings, i)
          let level = level - 1
          case binding {
            binding.Unbound(l) if l > level -> {
              mapped
            }
            _ -> test_eff
          }
        }
      }

      let #(bindings, effect_mismatch) = case
        unify.unify_with_bindings(test_eff, eff, level, bindings)
      {
        Ok(bindings) -> #(bindings, Ok(Nil))
        // First error wins: the type mismatch already names the offending
        // construct, an effect clash on top of it would only repeat it.
        //
        // This unification walks the effect row, so a missing row here is an
        // effect the application raises and nothing in scope handles - the
        // effect vocabulary, not the row vocabulary. The row is in scope here
        // and nowhere else in the report path: candidates are ranked now, or
        // never. The rule is the site, not the callee's syntax: a perform
        // that travels through a lambda (`let f = (x) -> { perform Log(x) }
        // f(1)`) clashes here too, and says so.
        Error(#(error.MissingRow(label), bindings)) -> #(
          bindings,
          Error(error.MissingEffect(
            label: label,
            candidates: nearby.nearby(label, effect_labels(eff, bindings), 3),
          )),
        )
        Error(#(reason, bindings)) -> #(bindings, Error(reason))
      }
      // A type mismatch belongs to the child the reader has to fix; an effect
      // the application cannot raise stays with the application.
      let #(fun, arg, result) = case mismatch {
        Error(reason) -> blame(fun, arg, ty_fun, reason, bindings)
        Ok(Nil) -> #(fun, arg, effect_mismatch)
      }
      let result = case
        callback_is_within_declaration(fun, ty_arg, bindings, builtins)
      {
        Ok(Nil) -> result
        Error(reason) ->
          case result {
            Ok(Nil) -> Error(reason)
            existing -> existing
          }
      }
      let record = close(ty_ret, level, bindings)
      let meta = #(result, record, raised, env)

      // This returns the raised effect even if error
      Done(#(bindings, ty_ret, eff, #(ir.Apply(fun, arg), meta)))
    }
    ir.Let(label, value, then) -> {
      let level = level + 1
      // A declared extern is a hole of its ascribed type, not unfinished
      // code (Decision 2 in notes/externs-checker-design.md): the binding
      // takes the declared type and no Todo verdict. The Vacant node itself
      // is untouched, so running the module still refuses it.
      case value, dict.get(declarations, label) {
        #(ir.Vacant, _), Ok(declared) -> {
          let sch_value = binding.gen(declared, level, bindings)
          use #(bindings, ty_then, eff, then) <- bind(do_infer(
            then,
            [#(label, sch_value), ..env],
            eff,
            level,
            bindings,
            declarations,
            builtins,
          ))
          let meta = #(Ok(Nil), ty_then, t.Empty, env)
          // The annotated child carries the declared type and an Ok verdict,
          // as the Vacant case rebuilds its own node; the source-level value
          // node is not reused here, its meta type is not the annotation.
          let hole = #(ir.Vacant, #(Ok(Nil), declared, t.Empty, env))
          Done(#(bindings, ty_then, eff, #(ir.Let(label, hole, then), meta)))
        }
        _, _ -> {
          use #(bindings, ty_value, eff, value) <- bind(do_infer(
            value,
            env,
            eff,
            level,
            bindings,
            declarations,
            builtins,
          ))
          let level = level - 1
          let sch_value =
            binding.gen(close(ty_value, level, bindings), level, bindings)

          use #(bindings, ty_then, eff, then) <- bind(do_infer(
            then,
            [#(label, sch_value), ..env],
            eff,
            level,
            bindings,
            declarations,
            builtins,
          ))
          let meta = #(Ok(Nil), ty_then, t.Empty, env)
          Done(#(bindings, ty_then, eff, #(ir.Let(label, value, then), meta)))
        }
      }
    }
    ir.Vacant -> {
      let #(type_, bindings) = binding.mono(level, bindings)
      let meta = #(Error(error.Todo), type_, t.Empty, env)
      Done(#(bindings, type_, eff, #(ir.Vacant, meta)))
    }
    ir.Integer(value) ->
      prim(t.Integer, env, eff, level, bindings, builtins, ir.Integer(value))
    ir.Binary(value) ->
      prim(t.Binary, env, eff, level, bindings, builtins, ir.Binary(value))
    ir.String(value) ->
      prim(t.String, env, eff, level, bindings, builtins, ir.String(value))
    ir.Tail -> prim(t.List(q(0)), env, eff, level, bindings, builtins, ir.Tail)
    ir.Cons -> prim(cons(), env, eff, level, bindings, builtins, ir.Cons)
    ir.Empty ->
      prim(t.Record(t.Empty), env, eff, level, bindings, builtins, ir.Empty)
    ir.Extend(label) ->
      prim(extend(label), env, eff, level, bindings, builtins, ir.Extend(label))
    ir.Overwrite(label) ->
      prim(
        overwrite(label),
        env,
        eff,
        level,
        bindings,
        builtins,
        ir.Overwrite(label),
      )
    ir.Select(label) ->
      prim(select(label), env, eff, level, bindings, builtins, ir.Select(label))
    ir.Tag(label) ->
      prim(tag(label), env, eff, level, bindings, builtins, ir.Tag(label))
    ir.Case(label) ->
      prim(case_(label), env, eff, level, bindings, builtins, ir.Case(label))
    ir.NoCases ->
      prim(nocases(), env, eff, level, bindings, builtins, ir.NoCases)
    ir.Perform(label) ->
      prim(
        perform(label),
        env,
        eff,
        level,
        bindings,
        builtins,
        ir.Perform(label),
      )
    ir.Handle(label) ->
      prim(handle(label), env, eff, level, bindings, builtins, ir.Handle(label))
    ir.Builtin(id) ->
      case dict.get(builtins, id) {
        Ok(grant) ->
          prim(
            callback_row(grant),
            env,
            eff,
            level,
            bindings,
            builtins,
            ir.Builtin(id),
          )
        Error(Nil) -> {
          let #(type_, bindings) = binding.mono(level, bindings)
          // The builtin list is in scope here and nowhere else in the report
          // path: candidates are ranked now, or never.
          let candidates =
            nearby.nearby(
              id,
              list.map(dict.to_list(builtins), fn(entry) { entry.0 }),
              3,
            )
          let meta = #(
            Error(error.MissingBuiltin(label: id, candidates: candidates)),
            type_,
            t.Empty,
            env,
          )
          Done(#(bindings, type_, eff, #(ir.Builtin(id), meta)))
        }
      }
    ir.Reference(reference) ->
      lookup_ref(reference, env, eff, level, bindings, builtins)
  }
}

fn lookup_ref(reference, env, eff, level, bindings, builtins) {
  Lookup(reference:, resume: fn(result) {
    case result {
      Ok(poly) ->
        prim(
          poly,
          env,
          eff,
          level,
          bindings,
          builtins,
          ir.Reference(reference:),
        )
      Error(Nil) -> {
        let #(type_, bindings) = binding.mono(level, bindings)
        let meta = #(
          Error(error.MissingReference(reference:)),
          type_,
          t.Empty,
          env,
        )
        Done(#(bindings, type_, eff, #(ir.Reference(reference), meta)))
      }
    }
  })
}

fn prim(scheme, env, eff, level, bindings, _builtins, exp) {
  let #(type_, bindings) = binding.instantiate(scheme, level, bindings)
  let #(t, bindings) = open(type_, level, bindings)
  let meta = #(Ok(Nil), type_, t.Empty, env)
  Done(#(bindings, t, eff, #(exp, meta)))
}

fn pure1(arg1, ret) {
  t.Fun(arg1, t.Empty, ret)
}

fn pure2(arg1, arg2, ret) {
  t.Fun(arg1, t.Empty, t.Fun(arg2, t.Empty, ret))
}

fn pure3(arg1, arg2, arg3, ret) {
  t.Fun(arg1, t.Empty, t.Fun(arg2, t.Empty, t.Fun(arg3, t.Empty, ret)))
}

// q for quantified
pub fn q(i) {
  t.Var(#(True, i))
}

fn cons() {
  pure2(q(0), t.List(q(0)), t.List(q(0)))
}

fn extend(l) {
  pure2(q(0), t.Record(q(1)), t.Record(t.RowExtend(l, q(0), q(1))))
}

fn overwrite(l) {
  pure2(
    q(0),
    t.Record(t.RowExtend(l, q(1), q(2))),
    t.Record(t.RowExtend(l, q(0), q(2))),
  )
}

fn select(l) {
  pure1(t.Record(t.RowExtend(l, q(0), q(1))), q(0))
}

fn tag(l) {
  pure1(q(0), t.Union(t.RowExtend(l, q(0), q(1))))
}

pub fn case_(label) {
  let inner = q(0)
  let eff = q(1)
  let return = q(2)
  let tail = q(3)
  let input = t.Union(t.RowExtend(label, inner, tail))
  let branch = t.Fun(inner, eff, return)
  let otherwise = t.Fun(t.Union(tail), eff, return)
  let exec = t.Fun(input, eff, return)
  pure2(branch, otherwise, exec)
}

// The value built by fix is always applied to the self reference, which at
// runtime is a function. Therefore the fixed value must be a function,
// `((a) -> b)` and the constructor has type `((a) -> b) -> ((a) -> b)`.
// The constructor itself is pure.
pub fn fix() {
  let self = t.Fun(q(0), q(1), q(2))
  t.Fun(t.Fun(self, t.Empty, self), t.Empty, self)
}

pub fn nocases() {
  pure1(t.Union(t.Empty), q(0))
}

fn perform(l) {
  t.Fun(q(0), t.EffectExtend(l, #(q(0), q(1)), t.Empty), q(1))
}

pub fn handle(label) {
  let lift = q(0)
  let reply = q(1)
  let tail = q(2)
  let return = q(3)
  let kont = t.Fun(reply, tail, return)
  let handler = t.Fun(lift, t.Empty, t.Fun(kont, tail, return))

  let exec =
    t.Fun(
      t.Record(t.Empty),
      t.EffectExtend(label, #(lift, reply), tail),
      return,
    )
  t.Fun(handler, t.Empty, t.Fun(exec, tail, return))
}

// equal fn should be open in fn that takes boolean and other union
// The table a context that was never given a grant falls back to. It is the
// same set spec/builtins.json declares - the contract test proves it - with
// the four re-entrant entries declared as such.
pub fn default_grant() -> Dict(String, Grant) {
  dict.from_list(
    list.map(builtins(), fn(pair) {
      let #(name, type_) = pair
      #(
        name,
        Grant(type_: type_, kind: "", callbacks: case name {
          "fix" | "list_fold" | "binary_fold" -> ["*"]
          _ -> []
        }),
      )
    }),
  )
}

// A reentrant entry whose callbacks are a closed set fixes the effect row of
// its function argument to those labels. A callback that performs a label
// outside the set then fails unification at check time instead of reaching
// run time as `UnhandledEffect`. The labels are checked; the lift and lower
// types of the row are left to the granted effect surface.
fn callback_row(grant: Grant) -> binding.Poly {
  case grant.callbacks {
    ["*"] -> grant.type_
    _ -> grant.type_
  }
}

// The head of a curried application: `!list_fold(xs, zero, f)` is Apply(Apply(Apply
// (Builtin("list_fold"), xs), zero), f). Walking the function side gets the name.
fn builtin_head(node: ir.Node(a)) -> Result(String, Nil) {
  let #(exp, _meta) = node
  case exp {
    ir.Builtin(identifier) -> Ok(identifier)
    ir.Apply(function, _argument) -> builtin_head(function)
    _ -> Error(Nil)
  }
}

// The labels a resolved row performs.
fn row_labels(row: binding.Mono) -> List(String) {
  case row {
    t.EffectExtend(label, _lift_lower, rest) -> [label, ..row_labels(rest)]
    _ -> []
  }
}

// The re-entrancy rule, enforced statically.
//
// A builtin declared with a closed callback set resumes its function argument in a
// row the declaration fixes. The rule is not "the callback must perform exactly
// those labels" - an inert callback performs none - it is "the callback may perform
// no label outside the set". That is a subset check on the inferred row, so it is
// checked after unification rather than by constraining the declared type.
fn callback_is_within_declaration(
  fun: ir.Node(a),
  argument_type: binding.Mono,
  bindings,
  builtins: Dict(String, Grant),
) -> Result(Nil, error.Reason) {
  case builtin_head(fun) {
    Error(Nil) -> Ok(Nil)
    Ok(name) ->
      case dict.get(builtins, name) {
        Error(Nil) -> Ok(Nil)
        Ok(grant) ->
          case grant.callbacks {
            ["*"] -> Ok(Nil)
            [] -> Ok(Nil)
            allowed ->
              case binding.resolve(argument_type, bindings) {
                t.Fun(_parameter, effect, _return) ->
                  case
                    list.filter(
                      row_labels(binding.resolve(effect, bindings)),
                      fn(label) {
                        !list.any(allowed, fn(permit) { permit == label })
                      },
                    )
                  {
                    [] -> Ok(Nil)
                    [label, ..] ->
                      Error(error.UnallowedCallback(builtin: name, label: label))
                  }
                _ -> Ok(Nil)
              }
          }
      }
  }
}

pub fn builtins() {
  [
    #("equal", pure2(q(0), q(0), t.boolean)),

    // debug is an effect because the format is not fully specified
    // #("debug", pure1(q(0), t.String)),
    // the self reference passed to the constructor is always a function,
    // so the fixed value must be a function too
    #("fix", fix()),
    // TODO do we want a never type
    #("never", pure1(t.Never, q(1))),

    // Eval is effectful and so should be an effect, does that mean that Serialize also needs to be an effect
    // #(
    //   "eval",
    //   t.Fun(q(0), t.EffectExtend("Eval", #(t.unit, t.unit), t.Empty), q(1)),
    // ),
    // #("serialize", pure1(q(0), t.String)),
    // #("capture", pure1(q(0), t.ast())),
    // An effect or something that is built in EYG itself
    // #("to_javascript", pure2(q(0), q(1), t.String)),
    // These should be in EYG or effects if needed
    // #("encode_uri", pure1(t.String, t.String)),
    // #("decode_uri_component", pure1(t.String, t.String)),
    // #("base64_encode", pure1(t.Binary, t.String)),
    #("int_compare", {
      let return = t.union([#("Lt", t.unit), #("Eq", t.unit), #("Gt", t.unit)])
      pure2(t.Integer, t.Integer, return)
    }),
    #("int_add", pure2(t.Integer, t.Integer, t.Integer)),
    #("int_subtract", pure2(t.Integer, t.Integer, t.Integer)),
    #("int_multiply", pure2(t.Integer, t.Integer, t.Integer)),
    #("int_divide", pure2(t.Integer, t.Integer, t.result(t.Integer, t.unit))),
    #("int_absolute", pure1(t.Integer, t.Integer)),

    // Removed as negate is subtract(0, x) or multiply(-1, x)
    // #("int_negate", pure1(t.Integer, t.Integer)),
    #("int_parse", pure1(t.String, t.result(t.Integer, t.unit))),
    #("int_to_string", pure1(t.Integer, t.String)),
    // string
    #("string_append", pure2(t.String, t.String, t.String)),
    #("string_split", {
      let return = t.record([#("head", t.String), #("tail", t.List(t.String))])
      pure2(t.String, t.String, return)
    }),
    #("string_split_once", {
      let return = t.record([#("pre", t.String), #("post", t.String)])
      pure2(t.String, t.String, t.result(return, t.unit))
    }),
    #("string_replace", pure3(t.String, t.String, t.String, t.String)),
    #("string_uppercase", pure1(t.String, t.String)),
    #("string_lowercase", pure1(t.String, t.String)),
    // pop prefix only works for start with. I'm not sure pop prefix is the format we want to stay with
    #("string_starts_with", pure2(t.String, t.String, t.boolean)),
    #("string_ends_with", pure2(t.String, t.String, t.boolean)),
    #("string_length", pure1(t.String, t.Integer)),
    // #("pop_grapheme", {
    //   let return = t.record([#("head", t.String), #("tail", t.String)])
    //   pure1(t.String, t.result(return, t.unit))
    // }),
    // #("pop_prefix", {
    //   let eff = q(0)
    //   let return = q(1)
    //   let yes = t.Fun(t.String, eff, return)
    //   let no = t.Fun(t.unit, eff, return)
    //   t.Fun(
    //     t.String,
    //     t.Empty,
    //     t.Fun(t.String, t.Empty, t.Fun(yes, t.Empty, t.Fun(no, eff, return))),
    //   )
    // }),
    #("string_to_binary", pure1(t.String, t.Binary)),
    #("string_from_binary", pure1(t.Binary, t.result(t.String, t.unit))),
    // This should be literals
    #("binary_from_integers", pure1(t.List(t.Integer), t.Binary)),
    #("binary_size", pure1(t.Binary, t.Integer)),
    #("binary_concat", pure2(t.Binary, t.Binary, t.Binary)),
    #("binary_compare", {
      let return = t.union([#("Lt", t.unit), #("Eq", t.unit), #("Gt", t.unit)])
      pure2(t.Binary, t.Binary, return)
    }),
    #("binary_fold", {
      let acc = q(1)
      // eff only thrown by reduce when last argument given
      let eff = q(2)
      let reducer = t.Fun(t.Integer, eff, t.Fun(acc, eff, acc))
      pure2(t.Binary, acc, t.Fun(reducer, eff, acc))
    }),
    // Don't optimise for object creation
    // #("uncons", {
    //   let el = q(0)
    //   let eff = q(1)
    //   let return = q(2)
    //   let empty = t.Fun(t.unit, eff, return)
    //   let nonempty = t.Fun(el, eff, t.Fun(t.List(el), eff, return))
    //   t.Fun(
    //     t.List(el),
    //     t.Empty,
    //     t.Fun(empty, t.Empty, t.Fun(nonempty, eff, return)),
    //   )
    // }),
    #("list_pop", {
      let return = t.record([#("head", q(0)), #("tail", t.List(q(0)))])
      pure1(t.List(q(0)), t.result(return, t.unit))
    }),
    #("list_fold", {
      let el = q(0)
      let acc = q(1)
      // eff only thrown by reduce when last argument given
      let eff = q(2)
      let reducer = t.Fun(el, eff, t.Fun(acc, eff, acc))
      pure2(t.List(el), acc, t.Fun(reducer, eff, acc))
    }),
  ]
}
