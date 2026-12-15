//// Classification by reuse: the holes prototype adds no pass of its own.
////
//// Every document state - hole-bearing or complete - is handed to the
//// checker the language already has (`eyg_analysis`'s levels-J inference,
//// the same module `eyg check` and the LSP drive). The checker stamps a
//// `Vacant` with a fresh type and the reason `error.Todo`, so a hole is
//// not a special case the editor has to understand: it is an error report
//// like any other, and `classify` merely splits the reports into the ones
//// that say "code incomplete" (`Todo`) and the ones that say something else
//// went wrong (a filled hole can still be ill-typed).
////
//// The pure context is enough for the pure corpus (builtins resolve inside
//// inference). A document that imports is a `Lookup` - the same boundary
//// `eyg check` and the LSP carry - and the caller decides what to do with
//// it; effectful documents would need their effects registered in the
//// context, as the LSP does with the computer's effect surface. That is a
//// host concern, outside the M0 bet.

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding/error
import eyg/ir/tree as ir
import gleam/list

/// What the checker says about a document state: the reports that say a hole
/// is still open, and the reports that say something else is wrong.
pub type Summary {
  Summary(holes: List(infer.Report(Nil)), errors: List(infer.Report(Nil)))
}

/// Run the checker over `doc`. `Ok` carries the split reports; `Error`
/// carries the reference a `Lookup` stopped on (an import the pure context
/// cannot resolve - the analysis stops there, exactly as `eyg check` does).
pub fn classify(doc: ir.Node(Nil)) -> Result(Summary, ir.Reference) {
  case infer.check(infer.pure(), doc) {
    infer.Done(analysis) -> {
      let reports = infer.all_reports(analysis)
      Ok(Summary(
        holes: list.filter(reports, is_todo),
        errors: list.filter(reports, is_not_todo),
      ))
    }
    infer.Lookup(reference: reference, resume: _) -> Error(reference)
  }
}

fn is_todo(report: infer.Report(Nil)) -> Bool {
  case report.reason {
    error.Todo -> True
    _ -> False
  }
}

fn is_not_todo(report: infer.Report(Nil)) -> Bool {
  case report.reason {
    error.Todo -> False
    _ -> True
  }
}
