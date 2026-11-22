//// Experimental: class-as-record dictionary selection as an elaboration pass.
////
//// This is design option A of notes/classes-as-records.md: a pass that runs before the
//// final inference and rewrites the IR using only nodes that already exist. Nothing
//// here changes the parser, the IR or the spec, and inference is never asked to insert
//// a node, so the node-for-node invariant of `contextual` (`strict_zip` at
//// contextual.gleam:131,161) keeps holding for every analysis consumer.
////
//// The spelling of a constraint is an unbound identifier whose label is a declared
//// class name, for example `total(monoid, steps)`. Selection happens at that use site:
////
//// 1. infer the program as written. Inference tolerates an unbound variable
////    (contextual.gleam:330-333 gives it a fresh meta and records
////    `error.MissingVariable`), so the type at the hole is known after this pass;
//// 2. instantiate the class row with a fresh meta standing for its parameter and
////    unify it against the type at the hole. That pins the parameter - the type the
////    class is being used at - without any type-level syntax;
//// 3. take the head of the pinned parameter and look for an in-scope binding named
////    `<class>_<head>`, or `<class>_any` for a blanket instance. The canonical table
////    is ordinary scope named by convention, so nearest-binding-wins shadowing is
////    what makes `via`, a test double or a local override work with no extra
////    mechanism;
//// 4. rewrite the hole to that binding and infer again. That the chosen dictionary
////    actually fits is decided by ordinary unification in the second inference pass,
////    not by a parallel type system inside this module.
////
//// Limits of this pass, stated rather than hidden:
//// - a constraint is solvable only where the parameter type is determined at the use
////   site. A hole in a generic function whose caller chooses the type is reported as
////   `Undetermined` rather than deferred: lifting it into an implicit parameter of the
////   enclosing function is the next feature, and it is the one place a fresh (gensym)
////   label would be needed - see notes/macros-and-limits.md;
//// - instances are in-scope bindings, so a cross-module canonical table would need a
////   `Reference` to be emitted. Not done yet;
//// - the coherence rule is "visible in scope". Provenance - which module declared the
////   head constructor, which declared the class - is not checked here; the spike in
////   `canonical.gleam` studies that rule on its own;
//// - a class parameterises exactly one type, as in the spike;
//// - resolution is one level deep: no selection for a constraint inside a dictionary's
////   own field types;
//// - the first unsolvable hole stops the pass, so a program with several bad holes
////   reports one of them.
////
//// No label is invented by this pass: it only ever rewrites a hole into a reference to
//// a binding the program already has, so there is nothing that can capture a name.

import eyg/analysis/class_/canonical
import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/list
import gleam/result
import gleam/string
import multiformats/cid/v1

/// The metadata `contextual` attaches to every node of an annotated tree.
pub type Meta =
  #(
    Result(Nil, error.Reason),
    binding.Mono,
    binding.Mono,
    List(#(String, binding.Poly)),
  )

/// A dictionary this pass decided to insert.
pub type Selection {
  Selection(class: String, instance: String, head: String)
}

/// Why a program could not be elaborated. `Unresolved` carries the errors of the
/// second inference pass, which is where a dictionary that does not fit is caught.
pub type Failure(annotation) {
  Missing(class: String, head: String)
  Ambiguous(class: String, head: String, ids: List(String))
  Undetermined(class: String)
  ClassMismatch(class: String, reason: error.Reason)
  NotAMember(class: String, instance: String, reason: error.Reason)
  Unresolved(errors: List(#(annotation, error.Reason)))
  /// The annotated tree and the source tree do not have the same shape, so the pass
  /// cannot say which node a hole was. Cannot happen while `contextual` preserves
  /// shapes; reported rather than silently ignored.
  Malformed
}

/// Elaborate `source`: solve every class-name hole, rewrite it to the instance
/// binding chosen for it, and require the rewritten program to type-check.
pub fn elaborate(
  source: ir.Node(a),
  classes: List(canonical.Class),
  context: j.Context,
  references: Dict(v1.Cid, binding.Poly),
) -> Result(#(ir.Node(a), List(Selection)), List(Failure(a))) {
  let analysis = j.check_with_references(context, references, source)
  let annotated = nodes(analysis.tree)
  case list.strict_zip(annotated, nodes(analysis.original)) {
    Error(Nil) -> Error([Malformed])
    Ok(pairs) -> {
      let holes =
        pairs
        |> list.fold(#(0, []), fn(acc, pair) {
          let #(at, found) = acc
          case hole(pair.0, classes) {
            Ok(entry) -> #(at + 1, list.append(found, [#(at, entry)]))
            Error(Nil) -> #(at + 1, found)
          }
        })
        |> fn(acc) { acc.1 }
      case solve(holes, context.level, analysis.bindings) {
        Error(failures) -> Error(failures)
        Ok(picked) -> {
          let #(rewritten, _) = rewrite(source, picked, 0)
          let second = j.check_with_references(context, references, rewritten)
          case j.all_errors(second) {
            [] -> Ok(#(rewritten, list.map(picked, fn(pair) { pair.1 })))
            errors -> Error([Unresolved(errors: errors)])
          }
        }
      }
    }
  }
}

/// A hole is a use of an unbound identifier whose label names a declared class.
/// Returns the class, the type inference pinned at that node, and the scope there.
fn hole(
  node: ir.Node(Meta),
  classes: List(canonical.Class),
) -> Result(
  #(canonical.Class, binding.Mono, List(#(String, binding.Poly))),
  Nil,
) {
  let #(expression, #(outcome, type_, _effect, scope)) = node
  case expression, outcome {
    ir.Variable(label), Error(error.MissingVariable(name)) if name == label ->
      case list.find(classes, fn(class) { class.label == label }) {
        Ok(class) -> Ok(#(class, type_, scope))
        Error(Nil) -> Error(Nil)
      }
    _, _ -> Error(Nil)
  }
}

/// Choose an instance for every hole, in position order, threading the bindings so
/// each hole sees the metas the earlier ones created. Deterministic: holes are solved
/// left to right and the first unsolvable one stops the pass.
fn solve(
  holes: List(
    #(Int, #(canonical.Class, binding.Mono, List(#(String, binding.Poly)))),
  ),
  level: Int,
  bindings: Dict(Int, binding.Binding),
) -> Result(List(#(Int, Selection)), List(Failure(a))) {
  list.try_fold(holes, #(bindings, []), fn(acc, at_hole) {
    let #(bindings, picked) = acc
    let #(index, #(class, type_, scope)) = at_hole
    let #(parameter, bindings) = binding.mono(level, bindings)
    let #(row, bindings) =
      instantiate(class.dictionary, class.parameter, parameter, level, bindings)
    case unify.unify_with_bindings(row, type_, level, bindings) {
      Error(#(reason, _bindings)) ->
        Error([ClassMismatch(class: class.label, reason: reason)])
      Ok(bindings) -> {
        let parameter = binding.resolve(parameter, bindings)
        case parameter {
          t.Var(_) -> Error([Undetermined(class: class.label)])
          _ -> {
            let head = canonical.head_of(parameter, bindings)
            let head = head_name(head)
            case candidates(class.label, head, scope) {
              [] -> Error([Missing(class: class.label, head: head)])
              [only] ->
                case fits(only, row, scope, level, bindings) {
                  Error(reason) ->
                    Error([
                      NotAMember(
                        class: class.label,
                        instance: only,
                        reason: reason,
                      ),
                    ])
                  Ok(Nil) ->
                    Ok(#(
                      bindings,
                      list.append(picked, [
                        #(
                          index,
                          Selection(
                            class: class.label,
                            instance: only,
                            head: head,
                          ),
                        ),
                      ]),
                    ))
                }
              many ->
                Error([
                  Ambiguous(class: class.label, head: head, ids: many),
                ])
            }
          }
        }
      }
    }
  })
  |> result.map(fn(acc) { acc.1 })
}

/// The binding chosen for a hole must be a value of the class row at the type found
/// for the hole. This is what keeps out a dictionary whose fields disagree with each
/// other: the class ties every field to one value type, and unifying the binding's
/// scheme against the row is what enforces that coupling. The class row is the
/// expected type and the binding the given one, so the reason reads "given: what the
/// program wrote, expected: what the class asks for", and a row error names the field
/// the binding does not have. Bindings created by the attempt are discarded - the
/// second inference pass re-derives everything, so a failed attempt must not leave
/// the store half-updated.
fn fits(
  instance: String,
  row: binding.Mono,
  scope: List(#(String, binding.Poly)),
  level: Int,
  bindings: Dict(Int, binding.Binding),
) -> Result(Nil, error.Reason) {
  case list.find(scope, fn(entry) { entry.0 == instance }) {
    Error(Nil) -> Error(error.MissingVariable(instance))
    Ok(#(_label, scheme)) -> {
      let #(dictionary, bindings) = binding.instantiate(scheme, level, bindings)
      case unify.unify_with_bindings(row, dictionary, level, bindings) {
        Ok(_) -> Ok(Nil)
        Error(#(reason, _bindings)) -> Error(reason)
      }
    }
  }
}

/// A pass failure as an ordinary analysis `Reason`, so a caller that reports type
/// errors reports these the same way. Types inside `ClassMismatch`, `NotAMember` and
/// `Unresolved` are left as inference wrote them: a caller that still holds the
/// inference store can resolve them with `error.resolve`, which this pass cannot do
/// because its own binding store need not survive the failure. The tree paths in
/// `Unresolved` are dropped - `Reason` cannot carry them and this pass cannot re
/// point them at a node of the rewritten tree.
pub fn to_reason(failure: Failure(a)) -> List(error.Reason) {
  case failure {
    Missing(class: class, head: head) -> [
      error.MissingDictionary(class: class, head: head),
    ]
    Ambiguous(class: class, head: head, ids: ids) -> [
      error.AmbiguousDictionary(class: class, head: head, ids: ids),
    ]
    Undetermined(class: class) -> [error.UndeterminedDictionary(class: class)]
    ClassMismatch(class: class, reason: reason) -> [
      error.DictionaryMismatch(class: class, reason: reason),
    ]
    NotAMember(class: class, instance: instance, reason: reason) -> [
      error.DictionaryNotAMember(
        class: class,
        instance: instance,
        reason: reason,
      ),
    ]
    Unresolved(errors: errors) -> list.map(errors, fn(entry) { entry.1 })
    Malformed -> [error.Todo]
  }
}

fn candidates(
  class: String,
  head: String,
  scope: List(#(String, binding.Poly)),
) -> List(String) {
  let wanted = [class <> "_" <> head, class <> "_any"]
  scope
  |> list.filter_map(fn(entry) {
    case list.any(wanted, fn(w) { w == entry.0 }) {
      True -> Ok(entry.0)
      False -> Error(Nil)
    }
  })
  |> unique
}

fn unique(labels: List(String)) -> List(String) {
  list.fold(labels, [], fn(seen, label) {
    case list.any(seen, fn(known) { known == label }) {
      True -> seen
      False -> list.append(seen, [label])
    }
  })
}

/// The name an instance binding must have to be the canonical dictionary for this
/// class used at this type.
pub fn instance_name(class: String, head: canonical.Head) -> String {
  class <> "_" <> head_name(head)
}

fn head_name(head: canonical.Head) -> String {
  case head {
    canonical.IntegerHead -> "int"
    canonical.StringHead -> "string"
    canonical.BinaryHead -> "binary"
    canonical.ListHead -> "list"
    canonical.FunHead -> "fun"
    canonical.OpenHead -> "any"
    canonical.RecordHead(labels) -> row_suffix("record", labels)
    canonical.UnionHead(labels) -> row_suffix("union", labels)
  }
}

fn row_suffix(kind: String, labels: List(String)) -> String {
  case labels {
    [] -> kind
    _ -> kind <> "_" <> join(list.sort(labels, string.compare), "_")
  }
}

fn join(parts: List(String), separator: String) -> String {
  case parts {
    [] -> ""
    [only] -> only
    [first, ..rest] -> first <> separator <> join(rest, separator)
  }
}

/// Instantiate a class row as a monotype, with the class parameter standing for one
/// known meta instead of a fresh one. Written here rather than reusing
/// `binding.instantiate` so the meta representing the parameter is known by index -
/// that is what lets the parameter be read back after unification. Any other
/// quantified variable gets a fresh meta.
fn instantiate(
  poly: binding.Poly,
  parameter: Int,
  replacement: binding.Mono,
  level: Int,
  bindings: Dict(Int, binding.Binding),
) -> #(binding.Mono, Dict(Int, binding.Binding)) {
  case poly {
    t.Var(#(_, index)) if index == parameter -> #(replacement, bindings)
    t.Var(#(_, _)) -> binding.mono(level, bindings)
    t.Fun(argument, effect, return) -> {
      let #(argument, bindings) =
        instantiate(argument, parameter, replacement, level, bindings)
      let #(effect, bindings) =
        instantiate(effect, parameter, replacement, level, bindings)
      let #(return, bindings) =
        instantiate(return, parameter, replacement, level, bindings)
      #(t.Fun(argument, effect, return), bindings)
    }
    t.List(inner) -> {
      let #(inner, bindings) =
        instantiate(inner, parameter, replacement, level, bindings)
      #(t.List(inner), bindings)
    }
    t.Record(row) -> {
      let #(row, bindings) =
        instantiate(row, parameter, replacement, level, bindings)
      #(t.Record(row), bindings)
    }
    t.Union(row) -> {
      let #(row, bindings) =
        instantiate(row, parameter, replacement, level, bindings)
      #(t.Union(row), bindings)
    }
    t.Promise(inner) -> {
      let #(inner, bindings) =
        instantiate(inner, parameter, replacement, level, bindings)
      #(t.Promise(inner), bindings)
    }
    t.RowExtend(label, field, rest) -> {
      let #(field, bindings) =
        instantiate(field, parameter, replacement, level, bindings)
      let #(rest, bindings) =
        instantiate(rest, parameter, replacement, level, bindings)
      #(t.RowExtend(label, field, rest), bindings)
    }
    t.EffectExtend(label, #(lift, lower), rest) -> {
      let #(lift, bindings) =
        instantiate(lift, parameter, replacement, level, bindings)
      let #(lower, bindings) =
        instantiate(lower, parameter, replacement, level, bindings)
      let #(rest, bindings) =
        instantiate(rest, parameter, replacement, level, bindings)
      #(t.EffectExtend(label, #(lift, lower), rest), bindings)
    }
    t.Integer -> #(t.Integer, bindings)
    t.Binary -> #(t.Binary, bindings)
    t.String -> #(t.String, bindings)
    t.Empty -> #(t.Empty, bindings)
    t.Never -> #(t.Never, bindings)
  }
}

/// Every node of a tree, root first, in the order inference flattens them.
pub fn nodes(node: ir.Node(m)) -> List(ir.Node(m)) {
  let #(expression, _meta) = node
  let children = case expression {
    ir.Lambda(_, body) -> [body]
    ir.Apply(function, argument) -> [function, argument]
    ir.Let(_, definition, body) -> [definition, body]
    _ -> []
  }
  [node, ..list.flat_map(children, nodes)]
}

/// Replace the holed `Variable` nodes at the given pre-order positions. Nothing else
/// changes, so the rewritten tree has the same shape and the same annotations as the
/// original: every analysis consumer that zips meta to the original still works.
pub fn rewrite(
  node: ir.Node(a),
  picks: List(#(Int, Selection)),
  at: Int,
) -> #(ir.Node(a), Int) {
  let #(expression, meta) = node
  let next = at + 1
  let #(expression, next) = case expression {
    ir.Lambda(label, body) -> {
      let #(body, next) = rewrite(body, picks, next)
      #(ir.Lambda(label, body), next)
    }
    ir.Apply(function, argument) -> {
      let #(function, next) = rewrite(function, picks, next)
      let #(argument, next) = rewrite(argument, picks, next)
      #(ir.Apply(function, argument), next)
    }
    ir.Let(label, definition, body) -> {
      let #(definition, next) = rewrite(definition, picks, next)
      let #(body, next) = rewrite(body, picks, next)
      #(ir.Let(label, definition, body), next)
    }
    _ -> #(expression, next)
  }
  let replacement =
    list.find(picks, fn(pair) { pair.0 == at })
    |> result.map(fn(pair) { pair.1.instance })
  let expression = case expression, replacement {
    ir.Variable(_label), Ok(instance) -> ir.Variable(instance)
    _, _ -> expression
  }
  #(#(expression, meta), next)
}
