import eyg/analysis/type_/binding
import eyg/ir/tree as ir
import gleam/list

pub type Reason {
  Todo
  MissingVariable(String)
  MissingBuiltin(String)
  MissingReference(reference: ir.Reference)
  TypeMismatch(binding.Mono, binding.Mono)
  MissingRow(String)
  // A re-entrant builtin whose declaration fixes the effect row its callback may
  // resume into. The label is the one the program performed that the declaration
  // did not list.
  UnallowedCallback(builtin: String, label: String)
  Recursive
  SameTail(binding.Mono, binding.Mono)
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
    TypeMismatch(expected, given) ->
      TypeMismatch(
        binding.resolve(expected, bindings),
        binding.resolve(given, bindings),
      )
    SameTail(expected, given) ->
      SameTail(
        binding.resolve(expected, bindings),
        binding.resolve(given, bindings),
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
