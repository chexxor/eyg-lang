//// Constant lens: patch the IR literal a value's provenance points at
//// (lever.md L1.2).
////
//// `provenance.trace_program` returns, for every traced leaf, the IR path
//// that produced it (`Origin.At`). This module walks that path back down the
//// IR and swaps the node at the end for a replacement, producing a new tree.
//// It is pure: no interpreter, no effects, no source text. The app shell
//// (`lever/app.gleam`) re-evaluates the returned tree and shows the diff
//// before applying it (pitfall 5: inferred edits are never silent).
////
//// The path steps are exactly the ones `provenance` pushes while tracing:
//// `LetDef`/`LetBody` under a `let`, `ApplyFunc`/`ApplyArg` under an
//// application, `LambdaBody` under a lambda. The tracer never descends into
//// a lambda body (that value's origin is `Computed`), so `LambdaBody` is
//// handled here defensively for later milestones but is not produced today.

import eyg/ir/tree as ir
import gleam/result
import lever/provenance.{
  type IrPath, type IrStep, ApplyArg, ApplyFunc, LambdaBody, LetBody, LetDef,
}

/// Why a patch could not be applied.
pub type PatchError {
  /// The path reached a node that has no child for the next step - the
  /// provenance and the tree disagree. The message names the step and the
  /// node it ran into, so the UI can say exactly why editing is refused.
  PathMismatch(what: String)
}

/// The node type lever patches: an IR tree annotated with source spans.
pub type Tree =
  ir.Node(#(Int, Int))

/// Replace the node at `path` with `replacement`, returning the new tree.
/// An empty path replaces the node itself. Each step descends one child:
/// the steps must match the constructor the node actually is.
pub fn replace_at(
  node: Tree,
  path: IrPath,
  replacement: Tree,
) -> Result(Tree, PatchError) {
  case path {
    [] -> Ok(replacement)
    [step, ..rest] -> descend(node, step, rest, replacement)
  }
}

fn descend(
  node: Tree,
  step: IrStep,
  rest: IrPath,
  replacement: Tree,
) -> Result(Tree, PatchError) {
  let #(exp, meta) = node
  case exp {
    ir.Let(label:, definition:, body:) ->
      case step {
        LetDef ->
          result.map(replace_at(definition, rest, replacement), fn(new_def) {
            #(ir.Let(label:, definition: new_def, body:), meta)
          })
        LetBody ->
          result.map(replace_at(body, rest, replacement), fn(new_body) {
            #(ir.Let(label:, definition:, body: new_body), meta)
          })
        other -> Error(path_mismatch(other, "let"))
      }
    ir.Apply(func:, argument:) ->
      case step {
        ApplyFunc ->
          result.map(replace_at(func, rest, replacement), fn(new_func) {
            #(ir.Apply(func: new_func, argument:), meta)
          })
        ApplyArg ->
          result.map(replace_at(argument, rest, replacement), fn(new_arg) {
            #(ir.Apply(func:, argument: new_arg), meta)
          })
        other -> Error(path_mismatch(other, "apply"))
      }
    ir.Lambda(label:, body:) ->
      case step {
        LambdaBody ->
          result.map(replace_at(body, rest, replacement), fn(new_body) {
            #(ir.Lambda(label:, body: new_body), meta)
          })
        other -> Error(path_mismatch(other, "lambda"))
      }
    _ ->
      // A leaf or a constructor with no traceable child: the path ran off the
      // tree.
      Error(PathMismatch("the path reached a node with no child for it"))
  }
}

fn path_mismatch(step: IrStep, node: String) -> PatchError {
  PathMismatch(
    "step " <> describe_step(step) <> " does not descend into a " <> node,
  )
}

/// The name of a path step, for error messages.
pub fn describe_step(step: IrStep) -> String {
  case step {
    LetDef -> "LetDef"
    LetBody -> "LetBody"
    ApplyFunc -> "ApplyFunc"
    ApplyArg -> "ApplyArg"
    LambdaBody -> "LambdaBody"
  }
}

/// An inferred edit awaiting confirmation (lever.md L1.2, pitfall 5): the
/// tree before and after the patch, so the preview can show the diff and the
/// undo stack can restore `before`. Source text is left to the app: the IR
/// carries spans, not text, and re-rendering source from a patched tree is
/// out of scope at prototype depth.
pub type Edit {
  Edit(before: Tree, after: Tree)
}

/// Patch the literal at `path` and wrap the result as an `Edit`. Returns the
/// error unchanged when the path does not line up with the tree.
pub fn edit(
  node: Tree,
  path: IrPath,
  replacement: Tree,
) -> Result(Edit, PatchError) {
  result.map(replace_at(node, path, replacement), fn(after) {
    Edit(before: node, after: after)
  })
}
