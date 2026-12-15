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
////    `<class>_<head>`, or `<class>_any` for a blanket instance, with an exact match
////    hiding the blanket one. The canonical table is ordinary scope named by
////    convention, so nearest-binding-wins shadowing is what makes `via`, a test
////    double or a local override work with no extra mechanism;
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
//// - a canonical instance may also come from another module: an `External` names the
////   instance and carries the `Reference` to the published module whose entry value
////   is that dictionary, and `rewrite` emits that reference - an existing IR node,
////   typed by the same `references` dictionary inference resolves references with.
////   Eligibility is still decided by unifying the class row against that type, so a
////   reference the dictionary cannot answer is reported rather than guessed, and a
////   name the program has in scope wins over a published entry of the same name;
//// - the coherence rule is one scope: a name visible from a scope has one meaning
////   there, and an exact entry hides the blanket entry of that scope. Provenance -
////   which module declared the head constructor, which declared the class - is not
////   checked here; the spike in `canonical.gleam` studies that rule on its own.
////   Two published entries under one name in one table contradict each other and are
////   reported `Ambiguous`; nothing decides between two modules that each own a
////   dictionary for the same (class, head);
//// - specificity is depth-blind: the scope inference hands over is one flat list,
////   innermost first, with no depth marker, so "the entry in the nearer scope wins"
////   cannot be said over it. Two entries visible from one scope resolve to the exact
////   one, which leaves `Ambiguous` unreachable from a single program's scope - see
////   `candidates`;
//// - a class parameterises exactly one type, as in the spike;
//// - a class table entry is checked before it is used (see `well_formed`): an
////   entry whose parameter does not occur in its row, or whose parameter index is
////   already a row tail, is reported rather than silently mis-instantiated;
//// - resolution is one level deep: no selection for a constraint inside a
////   dictionary's own field types;
//// - every unsolvable hole is reported, not just the first: the pass collects one
////   failure per hole in the order it walks the tree, and rewrites only when there
////   are none, so a program with three bad call sites gets three reports and a
////   half-rewritten program is never inferred.
////
//// No label is invented by this pass: it only ever rewrites a hole into a reference to
//// a binding the program already has, so there is nothing that can capture a name.
////
//// The metatheory of these rules is in notes/metatheory-class-dictionaries.md, and a
//// Lean 4 mirror of this module - one definition per function here, each citing this
//// file and its blob sha - is proved in formal/lean/Theorems.lean; what that mirror
//// does and does not check is in notes/formal-proof-plan.md.

import eyg/analysis/class_/canonical
import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import multiformats/cid/v1

/// Why a class table entry cannot be instantiated the way `instantiate` does it.
/// The pass substitutes the parameter index with the type found at the hole, so an
/// index that is not a value in the row, or that is already a row tail, makes the
/// entry mean something else than it was written for.
pub type IllFormedProblem {
  NotARecordRow
  UnusedParameter
  ParameterIsRowTail
}

/// The metadata `contextual` attaches to every node of an annotated tree.
pub type Meta =
  #(
    Result(Nil, error.Reason),
    binding.Mono,
    binding.Mono,
    List(#(String, binding.Poly)),
  )

/// A dictionary this pass decided to insert.
///
/// `origin` says where it came from, because the rewrite is different in the two
/// cases: an in-scope binding becomes `ir.Variable`, a published one becomes
/// `ir.Reference`.
pub type Selection {
  Selection(class: String, instance: String, head: String, origin: Origin)
}

/// Where the dictionary for a hole came from.
pub type Origin {
  /// A binding the program has in scope - the name is what it says.
  InScope
  /// The entry value of another module, named by the reference the caller resolved.
  Published(ir.Reference)
}

/// A canonical instance the program does not have in scope: the name the naming
/// convention asks for, and the reference to the published module whose entry value
/// is that dictionary. Its type comes from the `references` dictionary the caller
/// gives `elaborate` - the same one inference resolves references with - so a
/// published candidate goes through the same `fits` check as a local one. Only the
/// references that dictionary can answer (`Content`, `Pinned`) have a type; the rest
/// are reported, not guessed.
pub type External {
  External(name: String, reference: ir.Reference)
}

/// Why a program could not be elaborated. `Unresolved` carries the errors of the
/// second inference pass, which is where a dictionary that does not fit is caught.
pub type Failure(annotation) {
  Missing(class: String, head: String)
  /// More than one visible canonical entry for one hole with no rule to prefer
  /// between them. An exact entry hides a blanket entry (`candidates`) and a class
  /// has one entry name per head, so a single program's scope cannot produce this;
  /// it arises when class tables from separate modules are merged and agree on no
  /// rule.
  Ambiguous(class: String, head: String, ids: List(String))
  Undetermined(class: String)
  ClassMismatch(class: String, reason: error.Reason)
  NotAMember(class: String, instance: String, reason: error.Reason)
  /// A class table entry that this pass cannot use, whichever dictionary the
  /// program supplies. Reported instead of letting a bad index mis-instantiate the
  /// row - see `well_formed`.
  ClassIllFormed(class: String, problem: IllFormedProblem)
  Unresolved(errors: List(#(annotation, error.Reason)))
  /// The annotated tree and the source tree do not have the same shape, so the pass
  /// cannot say which node a hole was. Cannot happen while `contextual` preserves
  /// shapes; reported rather than silently ignored.
  Malformed
}

/// Elaborate `source`: solve every class-name hole, rewrite it to the instance
/// chosen for it, and require the rewritten program to type-check.
///
/// `references` types the references in the program and in `externals`; `externals`
/// is the canonical table that lives in other modules. Both are handed to the second
/// inference pass unchanged, so what the pass checked is what inference re-derives.
pub fn elaborate(
  source: ir.Node(a),
  classes: List(canonical.Class),
  context: j.Context,
  references: Dict(v1.Cid, binding.Poly),
  externals: List(External),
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
      case
        solve(holes, context.level, analysis.bindings, references, externals)
      {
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
    ir.Variable(label), Error(error.MissingVariable(label: name, candidates: _))
      if name == label
    ->
      case list.find(classes, fn(class) { class.label == label }) {
        Ok(class) -> Ok(#(class, type_, scope))
        Error(Nil) -> Error(Nil)
      }
    _, _ -> Error(Nil)
  }
}

/// Choose an instance for every hole, in the order the pass walks the tree, threading
/// the bindings so each hole sees the metas the earlier ones created. Deterministic:
/// holes are solved left to right. A hole that cannot be solved does not stop the
/// others - its failure is collected and the store is left exactly as it was before
/// the attempt, the way `fits` throws away the bindings of a failed fit, so every
/// later hole is answered from the store it would have seen had the failing hole not
/// been there. The pass rewrites only when nothing failed, so a report is always
/// about the program as written, never about a half-rewritten one.
fn solve(
  holes: List(
    #(Int, #(canonical.Class, binding.Mono, List(#(String, binding.Poly)))),
  ),
  level: Int,
  bindings: Dict(Int, binding.Binding),
  references: Dict(v1.Cid, binding.Poly),
  externals: List(External),
) -> Result(List(#(Int, Selection)), List(Failure(a))) {
  let #(picked, failures) =
    list.fold(holes, #(bindings, [], []), fn(acc, at_hole) {
      let #(store, picked, failures) = acc
      let #(index, #(class, type_, scope)) = at_hole
      case choose(class, type_, scope, level, store, references, externals) {
        Error(failure) -> #(store, picked, list.append(failures, [failure]))
        Ok(#(store, selection)) -> #(
          store,
          list.append(picked, [#(index, selection)]),
          failures,
        )
      }
    })
    |> fn(acc) { #(acc.1, acc.2) }
  case failures {
    [] -> Ok(picked)
    _ -> Error(failures)
  }
}

/// One hole: check the class entry, pin the class parameter to the type the program
/// uses at this hole, and pick the in-scope binding for that head. The store is
/// threaded only on success; every failure branch discards the metas this attempt
/// created.
fn choose(
  class: canonical.Class,
  type_: binding.Mono,
  scope: List(#(String, binding.Poly)),
  level: Int,
  bindings: Dict(Int, binding.Binding),
  references: Dict(v1.Cid, binding.Poly),
  externals: List(External),
) -> Result(#(Dict(Int, binding.Binding), Selection), Failure(a)) {
  case well_formed(class) {
    Error(problem) ->
      Error(ClassIllFormed(class: class.label, problem: problem))
    Ok(Nil) -> {
      let #(parameter, bindings) = binding.mono(level, bindings)
      let #(row, bindings) =
        instantiate(
          class.dictionary,
          class.parameter,
          parameter,
          level,
          bindings,
        )
      case unify.unify_with_bindings(type_, row, level, bindings) {
        Error(#(reason, _bindings)) ->
          Error(ClassMismatch(class: class.label, reason: reason))
        Ok(bindings) -> {
          let parameter = binding.resolve(parameter, bindings)
          case parameter {
            t.Var(_) -> Error(Undetermined(class: class.label))
            _ -> {
              let head = canonical.head_of(parameter, bindings)
              let head = head_name(head)
              case candidates(class.label, head, scope, externals) {
                [] -> Error(Missing(class: class.label, head: head))
                [only] ->
                  case fits(only, row, scope, level, bindings, references) {
                    Error(reason) ->
                      Error(NotAMember(
                        class: class.label,
                        instance: only.name,
                        reason: reason,
                      ))
                    Ok(Nil) ->
                      Ok(#(
                        bindings,
                        Selection(
                          class: class.label,
                          instance: only.name,
                          head: head,
                          origin: only.origin,
                        ),
                      ))
                  }
                many ->
                  Error(Ambiguous(
                    class: class.label,
                    head: head,
                    ids: list.map(many, candidate_id),
                  ))
              }
            }
          }
        }
      }
    }
  }
}

/// The binding chosen for a hole must be a value of the class row at the type found
/// for the hole. This is what keeps out a dictionary whose fields disagree with each
/// other: the class ties every field to one value type, and unifying the binding's
/// scheme against the row is what enforces that coupling. The binding is what the
/// program wrote and the class row what the class asks for: the binding is passed
/// first so the shared mismatch contract labels it `supplied` and the row
/// `required`, and the reason reads "type mismatch: <row> required, <binding>
/// supplied". A row error names the field the binding does not have. Bindings
/// created by the attempt are discarded - the
/// second inference pass re-derives everything, so a failed attempt must not leave
/// the store half-updated.
fn fits(
  candidate: Candidate,
  row: binding.Mono,
  scope: List(#(String, binding.Poly)),
  level: Int,
  bindings: Dict(Int, binding.Binding),
  references: Dict(v1.Cid, binding.Poly),
) -> Result(Nil, error.Reason) {
  case scheme_of(candidate, scope, references) {
    Error(reason) -> Error(reason)
    Ok(scheme) -> {
      let #(dictionary, bindings) = binding.instantiate(scheme, level, bindings)
      case unify.unify_with_bindings(dictionary, row, level, bindings) {
        Ok(_) -> Ok(Nil)
        Error(#(reason, _bindings)) -> Error(reason)
      }
    }
  }
}

/// The scheme a candidate is declared with. For a binding in scope that is the
/// ordinary innermost-first lookup, the same one inference performs; for a published
/// entry it is whatever the caller put in the reference table, which is what
/// `j.check_with_references` will hand the second pass - so the pass checks the type
/// inference will use, not a guess at it. A reference that table cannot answer is a
/// report, not a silent skip: the caller named an instance it could not resolve.
fn scheme_of(
  candidate: Candidate,
  scope: List(#(String, binding.Poly)),
  references: Dict(v1.Cid, binding.Poly),
) -> Result(binding.Poly, error.Reason) {
  case candidate.origin {
    InScope ->
      case list.find(scope, fn(entry) { entry.0 == candidate.name }) {
        Error(Nil) ->
          Error(error.MissingVariable(label: candidate.name, candidates: []))
        Ok(#(_label, scheme)) -> Ok(scheme)
      }
    Published(reference) ->
      case reference {
        ir.Content(cid) ->
          case dict.get(references, cid) {
            Ok(scheme) -> Ok(scheme)
            Error(Nil) -> Error(error.MissingReference(reference))
          }
        ir.Pinned(release) ->
          case dict.get(references, release.module) {
            Ok(scheme) -> Ok(scheme)
            Error(Nil) -> Error(error.MissingReference(reference))
          }
        _ -> Error(error.MissingReference(reference))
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
    ClassIllFormed(class: class, problem: problem) -> [
      error.IllFormedClass(class: class, problem: ill_formed_message(problem)),
    ]
    // The shape invariant of `contextual` (its `strict_zip` at contextual.gleam:131
    // and :161) already panics before this pass could see a shape mismatch, so this
    // reason names the invariant rather than pretending the program is incomplete,
    // which is what `error.Todo` used to read.
    Malformed -> [error.AnnotatedTreeMismatch]
  }
}

/// How a class table entry reads in a diagnostic. The problem is kept as a value
/// so a caller can branch on it, and rendered here so `error.Reason` stays a plain
/// string field. A table read from data is rejected with this same text, so the
/// message a program author sees is the same whichever way the entry arrived.
pub fn ill_formed_message(problem: IllFormedProblem) -> String {
  case problem {
    NotARecordRow -> "its dictionary type is not a record row"
    UnusedParameter -> "its parameter does not occur in the row"
    ParameterIsRowTail -> "its parameter index is also used as a row tail"
  }
}

/// A class entry this pass can instantiate: a record row that mentions its
/// parameter, and that parameter index is not used as a row tail anywhere in the
/// entry. `instantiate` replaces that index with a monotype, so using it as a row
/// tail would splice a type into a row position and make the class ask for a value
/// where it meant a row. `solve` checks the entry a program actually mentions, not
/// the whole table, so an unused bad entry cannot break an unrelated program.
pub fn well_formed(class: canonical.Class) -> Result(Nil, IllFormedProblem) {
  case class.dictionary {
    t.Record(_row) ->
      case occurs_in(class.parameter, class.dictionary) {
        False -> Error(UnusedParameter)
        True ->
          case
            list.any(row_tail_indices(class.dictionary, []), fn(index) {
              index == class.parameter
            })
          {
            True -> Error(ParameterIsRowTail)
            False -> Ok(Nil)
          }
      }
    _ -> Error(NotARecordRow)
  }
}

/// Does the class' quantified index appear anywhere in the entry?
fn occurs_in(index: Int, poly: binding.Poly) -> Bool {
  case poly {
    t.Var(#(_, i)) -> i == index
    t.Fun(a, e, r) ->
      occurs_in(index, a) || occurs_in(index, e) || occurs_in(index, r)
    t.List(a) -> occurs_in(index, a)
    t.Promise(a) -> occurs_in(index, a)
    t.Record(r) -> occurs_in_row(index, r)
    t.Union(r) -> occurs_in_row(index, r)
    t.RowExtend(_label, field, rest) ->
      occurs_in(index, field) || occurs_in_row(index, rest)
    t.EffectExtend(_label, #(a, b), rest) ->
      occurs_in(index, a) || occurs_in(index, b) || occurs_in_row(index, rest)
    _ -> False
  }
}

fn occurs_in_row(index: Int, row: binding.Poly) -> Bool {
  case row {
    t.Var(#(_, i)) -> i == index
    t.RowExtend(_label, field, rest) ->
      occurs_in(index, field) || occurs_in_row(index, rest)
    _ -> False
  }
}

/// The quantified indices this entry uses as a row tail, in record rows, union
/// rows and effect rows alike: `instantiate` treats all three the same way, so an
/// index used as any of them is unusable as the class parameter.
fn row_tail_indices(poly: binding.Poly, acc: List(Int)) -> List(Int) {
  case poly {
    t.Fun(a, e, r) ->
      row_tail_indices(a, row_tail_indices(e, row_tail_indices(r, acc)))
    t.List(a) -> row_tail_indices(a, acc)
    t.Promise(a) -> row_tail_indices(a, acc)
    t.Record(row) -> tails_in_row(row, acc)
    t.Union(row) -> tails_in_row(row, acc)
    t.RowExtend(_label, field, rest) ->
      row_tail_indices(field, tails_in_row(rest, acc))
    t.EffectExtend(_label, #(a, b), rest) ->
      row_tail_indices(a, row_tail_indices(b, tails_in_row(rest, acc)))
    _ -> acc
  }
}

fn tails_in_row(row: binding.Poly, acc: List(Int)) -> List(Int) {
  case row {
    t.Var(#(_, i)) -> [i, ..acc]
    t.RowExtend(_label, field, rest) ->
      row_tail_indices(field, tails_in_row(rest, acc))
    _ -> acc
  }
}

/// A binding that could fill one hole, and where it lives.
pub type Candidate {
  Candidate(name: String, origin: Origin)
}

/// How a candidate is named in a report: a scope binding by its label, a published one
/// with the reference it came from, because two published entries can share a label and
/// the reader has to be able to tell them apart.
fn candidate_id(candidate: Candidate) -> String {
  case candidate.origin {
    InScope -> candidate.name
    Published(reference) ->
      candidate.name
      <> "@"
      <> case reference {
        ir.Content(cid) -> v1.to_string(cid)
        ir.Pinned(release) -> v1.to_string(release.module)
        ir.Package(package) -> package
        ir.Version(package, version) -> package <> "@" <> int.to_string(version)
        ir.Relative(location) -> location
      }
  }
}

fn candidates(
  class: String,
  head: String,
  scope: List(#(String, binding.Poly)),
  externals: List(External),
) -> List(Candidate) {
  let exact = class <> "_" <> head
  let wanted = [exact, class <> "_any"]
  let matches = fn(name) { list.any(wanted, fn(w) { w == name }) }
  let from_scope =
    scope
    |> list.filter_map(fn(entry) {
      case matches(entry.0) {
        True -> Ok(Candidate(entry.0, InScope))
        False -> Error(Nil)
      }
    })
    |> unique
  // A published entry is only in the running for a name the program does not already
  // have in scope: the local override is the program's, not the table's. Two published
  // entries under one name stay, and are the one way `Ambiguous` is reachable now - the
  // caller's table contradicts itself and no rule here can pick between modules.
  let taken = list.map(from_scope, fn(candidate) { candidate.name })
  let from_table =
    externals
    |> list.filter_map(fn(entry) {
      case matches(entry.name) {
        True -> Ok(Candidate(entry.name, Published(entry.reference)))
        False -> Error(Nil)
      }
    })
    |> list.filter(fn(candidate) {
      !list.any(taken, fn(name) { name == candidate.name })
    })
  let all = list.append(from_scope, from_table) |> unique
  // Specificity: an entry written for this exact type hides the class' blanket
  // entry, wherever the two sit in one scope. Why that stays coherent and
  // deterministic is argued in `notes/metatheory-class-dictionaries.md`.
  case list.any(all, fn(candidate) { candidate.name == exact }) {
    True -> list.filter(all, fn(candidate) { candidate.name == exact })
    False -> all
  }
}

fn unique(candidates: List(Candidate)) -> List(Candidate) {
  list.fold(candidates, [], fn(seen, candidate) {
    case list.any(seen, fn(known) { known == candidate }) {
      True -> seen
      False -> list.append(seen, [candidate])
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
    canonical.PromiseHead -> "promise"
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
    |> result.map(fn(pair) { pair.1 })
  let expression = case expression, replacement {
    // An in-scope instance is the variable the program could have written itself; a
    // published one is the reference the caller resolved, an existing IR node that
    // inference types from its own table. Neither introduces a binder, so neither can
    // capture anything.
    ir.Variable(_label), Ok(selection) ->
      case selection.origin {
        InScope -> ir.Variable(selection.instance)
        Published(reference) -> ir.Reference(reference)
      }
    _, _ -> expression
  }
  #(#(expression, meta), next)
}
