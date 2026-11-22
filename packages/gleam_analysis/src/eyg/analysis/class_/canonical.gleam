//// Spike, experimental: do not depend on this from outside this package's tests.
////
//// Canonical instance selection and `via` override for class-as-record
//// dictionaries. It is the resolution algorithm of notes/classes-as-records.md
//// run against the real monotype representation in `eyg/analysis/type_`, before
//// any IR, parser or spec decision is made. It is not wired into inference and
//// it does not touch the IR.
////
//// Spike limitations, stated rather than hidden:
//// - a class parameterises exactly one type, and the entry must be well formed:
////   `parameter` has to occur in the class row and must not be a row tail (see
////   `expected_dictionary`); an index already used as a row tail would be
////   substituted with a type and turn the class' row into a value;
//// - a class row and an instance key carry an open row tail, which is what makes
////   a wider dictionary or a wider record match (see the tests);
//// - the head constructor is only an index: entries indexed `OpenHead` are
////   decided by unification, not by head equality;
//// - selection is one level deep: no resolution of constraints inside a
////   dictionary's own field types.
//// - a class row and an instance key carry an open row tail, which is what makes
////   a wider dictionary or a wider record match (see the tests);
//// - the head constructor is only an index: entries indexed `OpenHead` are
////   decided by unification, not by head equality;
//// - selection is one level deep: no resolution of constraints inside a
////   dictionary's own field types.

import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import gleam/dict
import gleam/list

pub type Bindings =
  dict.Dict(Int, binding.Binding)

/// A class is a record type. `dictionary` is the polytype of the dictionary
/// value; `parameter` is the key of the quantified variable standing for the
/// type the class is about.
pub type Class {
  Class(label: String, parameter: Int, dictionary: binding.Poly)
}

/// The constructor an instance is indexed on. `RecordHead` and `UnionHead` carry
/// their labels because the head of a structural type is its set of fields or
/// variants. `OpenHead` means "decide by unification": a blanket instance, or an
/// instance over a row of fields rather than an exact shape.
pub type Head {
  IntegerHead
  StringHead
  BinaryHead
  ListHead
  FunHead
  PromiseHead
  RecordHead(List(String))
  UnionHead(List(String))
  OpenHead
}

/// An instance is a value of the class record type plus its provenance. Only one
/// entry per class and head may be canonical; every other instance is a named
/// value that a caller passes.
pub type Instance {
  Instance(
    id: String,
    class: String,
    head: Head,
    /// The type this instance is for, as a monotype scheme with an open row tail
    /// where a row instance is intended.
    key: binding.Poly,
    canonical: Bool,
    dictionary: binding.Poly,
  )
}

pub type Reason {
  Missing(class: String, head: Head)
  Ambiguous(class: String, head: Head, ids: List(String))
  NotAMember(class: String, id: String, reason: error.Reason)
  NotForKey(class: String, id: String, reason: error.Reason)
}

pub type Selection {
  Selected(id: String, dictionary: binding.Mono, bindings: Bindings)
}

/// The constructor a type's canonical instance would be indexed on.
pub fn head_of(type_: binding.Mono, bindings: Bindings) -> Head {
  case binding.resolve(type_, bindings) {
    t.Integer -> IntegerHead
    t.String -> StringHead
    t.Binary -> BinaryHead
    t.List(_) -> ListHead
    t.Fun(_, _, _) -> FunHead
    t.Promise(_) -> PromiseHead
    t.Record(row) -> RecordHead(row_labels(row))
    t.Union(row) -> UnionHead(row_labels(row))
    _ -> OpenHead
  }
}

fn row_labels(row: binding.Mono) -> List(String) {
  case row {
    t.RowExtend(label, _, rest) -> list.append([label], row_labels(rest))
    _ -> []
  }
}

/// The class row with its parameter pinned to the type inferred for the value
/// argument at a call site. This is the type an elaborator would expect for the
/// implicit dictionary parameter.
pub fn expected_dictionary(
  class: Class,
  type_: binding.Mono,
  level: Int,
  bindings: Bindings,
) -> #(binding.Mono, Bindings) {
  class.dictionary
  |> substitute(class.parameter, to_poly(type_))
  |> binding.instantiate(level, bindings)
}

/// Choose the dictionary for `class` at a call site whose indexed type is
/// `type_`.
///
/// A dictionary in `scope` - an explicit `via`, a parameter, a test double -
/// outranks the table, nearest binding first. Otherwise exactly one canonical
/// entry for the head is allowed; more than one is an error rather than a
/// preference, and that is the whole coherence rule.
///
/// The class label selects nothing: because a class is a record type, an entry is
/// eligible when its dictionary is a value of that row, whatever class it was
/// written for. That is what makes a wider dictionary usable where a narrower
/// class is expected. The label is provenance, used in the diagnostics.
pub fn resolve(
  class: Class,
  type_: binding.Mono,
  scope: List(Instance),
  table: List(Instance),
  level: Int,
  bindings: Bindings,
) -> Result(Selection, Reason) {
  let head = head_of(type_, bindings)
  // `scope` is innermost first, the same order inference keeps its environment in
  // (`Lambda` prepends the parameter at contextual.gleam:371 and `key_find` at
  // contextual.gleam:323 takes the head), so the nearest binding is the head of the
  // list and needs no reversal. `class_/elaborate` resolves with that order too; the
  // two modules must not disagree about which end of a scope list is near.
  let locals = scope
  let canonicals =
    list.filter(table, fn(instance) {
      instance.canonical
      && { instance.head == head || instance.head == OpenHead }
    })
  case locals, canonicals {
    [local, ..], _ -> consider(class, local, type_, level, bindings)
    [], [] -> Error(Missing(class: class.label, head: head))
    [], [only] -> consider(class, only, type_, level, bindings)
    [], many ->
      Error(Ambiguous(
        class: class.label,
        head: head,
        ids: list.map(many, fn(instance) { instance.id }),
      ))
  }
}

/// Try one entry. An entry is usable only if it is for this type and its
/// dictionary is a value of the class row pinned to this type; both checks are
/// ordinary unification.
///
/// A local that is named but does not fit is fatal: `resolve` reports the failure
/// rather than trying the table behind it. Falling back would make the diagnostic
/// name a dictionary the program never asked for.
fn consider(
  class: Class,
  instance: Instance,
  type_: binding.Mono,
  level: Int,
  bindings: Bindings,
) -> Result(Selection, Reason) {
  let key = binding.instantiate(instance.key, level, bindings)
  case unify.unify_with_bindings(key.0, type_, level, key.1) {
    Error(#(reason, _)) ->
      Error(NotForKey(class: class.label, id: instance.id, reason: reason))
    Ok(bindings) -> {
      let #(class_row, bindings) =
        expected_dictionary(class, type_, level, bindings)
      let #(dictionary, bindings) =
        binding.instantiate(instance.dictionary, level, bindings)
      case unify.unify_with_bindings(class_row, dictionary, level, bindings) {
        Error(#(reason, _)) ->
          Error(NotAMember(class: class.label, id: instance.id, reason: reason))
        Ok(bindings) ->
          Ok(Selected(
            id: instance.id,
            dictionary: dictionary,
            bindings: bindings,
          ))
      }
    }
  }
}

/// Replace the class parameter with a concrete type. A spike that parameterises
/// one type substitutes rather than elaborates a class header.
fn substitute(
  type_: binding.Poly,
  parameter: Int,
  replacement: binding.Poly,
) -> binding.Poly {
  case type_ {
    t.Var(#(True, i)) if i == parameter -> replacement
    t.Fun(a, e, r) ->
      t.Fun(
        substitute(a, parameter, replacement),
        substitute(e, parameter, replacement),
        substitute(r, parameter, replacement),
      )
    t.List(a) -> t.List(substitute(a, parameter, replacement))
    t.Record(r) -> t.Record(substitute(r, parameter, replacement))
    t.Union(r) -> t.Union(substitute(r, parameter, replacement))
    t.Promise(a) -> t.Promise(substitute(a, parameter, replacement))
    t.RowExtend(l, f, r) ->
      t.RowExtend(
        l,
        substitute(f, parameter, replacement),
        substitute(r, parameter, replacement),
      )
    t.EffectExtend(l, #(a, b), r) ->
      t.EffectExtend(
        l,
        #(
          substitute(a, parameter, replacement),
          substitute(b, parameter, replacement),
        ),
        substitute(r, parameter, replacement),
      )
    _ -> type_
  }
}

/// A monotype seen as a scheme with nothing generalised.
fn to_poly(type_: binding.Mono) -> binding.Poly {
  case type_ {
    t.Var(i) -> t.Var(#(False, i))
    t.Fun(a, e, r) -> t.Fun(to_poly(a), to_poly(e), to_poly(r))
    t.List(a) -> t.List(to_poly(a))
    t.Record(r) -> t.Record(to_poly(r))
    t.Union(r) -> t.Union(to_poly(r))
    t.Promise(a) -> t.Promise(to_poly(a))
    t.RowExtend(l, f, r) -> t.RowExtend(l, to_poly(f), to_poly(r))
    t.EffectExtend(l, #(a, b), r) ->
      t.EffectExtend(l, #(to_poly(a), to_poly(b)), to_poly(r))
    t.Integer -> t.Integer
    t.Binary -> t.Binary
    t.String -> t.String
    t.Empty -> t.Empty
    t.Never -> t.Never
  }
}

/// A row of fields with a variable tail, so a dictionary carrying more fields
/// than the class asks for still matches.
pub fn open_rows(
  fields: List(#(String, binding.Poly)),
  tail: Int,
) -> binding.Poly {
  list.fold_right(fields, t.Var(#(True, tail)), fn(tail, pair) {
    let #(label, field) = pair
    t.RowExtend(label, field, tail)
  })
}
