import eyg/analysis/type_/binding
import eyg/ir/tree as ir
import gleam/list

pub type Reason {
  Todo
  /// A name that is not in scope. `candidates` are the near-miss names that
  /// were in scope when the error was stamped - ranked, thresholded, and
  /// empty when nothing in scope is close enough to be worth a guess.
  MissingVariable(label: String, candidates: List(String))
  /// A `!name` the builtins do not have. `candidates` are the near-miss
  /// builtin names, ranked at the stamp site where the builtin list is in
  /// scope - the same thresholding as `MissingVariable`, rendered with the
  /// `!` prefix the reader types. Empty when nothing is close enough.
  MissingBuiltin(label: String, candidates: List(String))
  MissingReference(reference: ir.Reference)
  /// A disagreement between two types at one construct, in the order a report
  /// reads it: `supplied` is the type the reader's own expression has at the
  /// place being pointed at, `required` is the type the surrounding construct
  /// demands of that place.
  ///
  /// `unify` itself is symmetric - a failed pair has no polarity - so the order
  /// is decided where the pair is *made*. `contextual` calls it with the pair
  /// built from the argument first and the callee's type second, and every
  /// structural branch of `do_unify` keeps that lineage (a `Fun` vs `Fun` failure
  /// pushes `#(argument, parameter)`, a `List` vs `List` failure pushes the two
  /// element types in the same order). That is the right order whenever the
  /// argument is the thing to fix; when the callee is, `swap` flips it so
  /// `supplied` still names what the reader wrote.
  TypeMismatch(supplied: binding.Mono, required: binding.Mono)
  MissingRow(String)
  /// An effect the program performs and nothing in scope handles. The same
  /// clash a `MissingRow` names, in the vocabulary the reader wrote `perform`
  /// in - the runtime reports the same clash as `unhandled effect`. `candidates`
  /// are the near-miss effect labels the checker knew about when the error was
  /// stamped - ranked, thresholded, and empty when nothing is close enough to
  /// be worth a guess.
  MissingEffect(label: String, candidates: List(String))
  // A re-entrant builtin whose declaration fixes the effect row its callback may
  // resume into. The label is the one the program performed that the declaration
  // did not list.
  UnallowedCallback(builtin: String, label: String)
  Recursive
  /// Two row tails that must not be the same. Symmetric, so neither side is the
  /// offending one.
  SameTail(first: binding.Mono, second: binding.Mono)
  // The reasons below are decided by the class dictionary selection pass in
  // `eyg/analysis/class_/elaborate`: they are the ordinary `Reason` form of that
  // pass's own failures, so anything that reports type errors can report them. See
  // notes/classes-as-records.md for what the pass decides and does not decide.
  MissingDictionary(class: String, head: String)
  AmbiguousDictionary(class: String, head: String, ids: List(String))
  UndeterminedDictionary(class: String)
  DictionaryMismatch(class: String, reason: Reason)
  DictionaryNotAMember(class: String, instance: String, reason: Reason)
  // A class table entry the selection pass cannot use, and the shape invariant of
  // the pass itself. Both come from `class_/elaborate`'s own failures; see
  // notes/classes-as-records.md for what the pass decides.
  IllFormedClass(class: String, problem: String)
  AnnotatedTreeMismatch
}

/// Resolves the types embedded in a diagnostic using the retained bindings.
pub fn resolve(reason: Reason, bindings) -> Reason {
  case reason {
    TypeMismatch(supplied: supplied, required: required) ->
      TypeMismatch(
        supplied: binding.resolve(supplied, bindings),
        required: binding.resolve(required, bindings),
      )
    SameTail(first: first, second: second) ->
      SameTail(
        first: binding.resolve(first, bindings),
        second: binding.resolve(second, bindings),
      )
    DictionaryMismatch(class: class, reason: reason) ->
      DictionaryMismatch(class: class, reason: resolve(reason, bindings))
    DictionaryNotAMember(class: class, instance: instance, reason: reason) ->
      DictionaryNotAMember(
        class: class,
        instance: instance,
        reason: resolve(reason, bindings),
      )
    _ -> reason
  }
}

/// Turn a disagreement around so `supplied` is still the type of the construct
/// the reader has to change. `contextual.blame` uses it when a failed
/// application belongs to the callee rather than to the argument: the pair was
/// built from the argument, so its first side is the wrong one to call supplied.
/// `SameTail` is symmetric, so it needs no flipping.
pub fn swap(reason: Reason) -> Reason {
  case reason {
    TypeMismatch(supplied: supplied, required: required) ->
      TypeMismatch(supplied: required, required: supplied)
    _ -> reason
  }
}

// only looks through errors internal replacements are already in the cache
pub fn missing_references(errors) {
  list.filter_map(errors, fn(error) {
    let #(_path, reason) = error
    case reason {
      MissingReference(ref) -> Ok(ref)
      _ -> Error(Nil)
    }
  })
  |> list.unique()
}
