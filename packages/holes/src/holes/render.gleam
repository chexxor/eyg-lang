//// A structural renderer, for evidence.
////
//// The document is the IR; the renderer prints it as an indented tree, one
//// constructor per line, holes marked. It is not an unparser - rendering
//// back to parseable source text is a host concern (and a full unparser is
//// more than M0 needs) - but it makes an edited state readable in a test
//// transcript, which is what "demonstrated on the corpus" means at this
//// depth.

import eyg/ir/tree as ir
import gleam/int
import gleam/string

pub fn render(doc: ir.Node(Nil)) -> String {
  node(doc, 0)
}

fn node(doc: ir.Node(Nil), indent: Int) -> String {
  let #(exp, _) = doc
  let pad = string.repeat("  ", indent)
  case exp {
    ir.Lambda(label, body) ->
      pad <> "Lambda(" <> label <> ")\n" <> node(body, indent + 1)
    ir.Apply(func, argument) ->
      pad <> "Apply\n" <> node(func, indent + 1) <> node(argument, indent + 1)
    ir.Let(label, definition, body) ->
      pad
      <> "Let("
      <> label
      <> ")\n"
      <> node(definition, indent + 1)
      <> node(body, indent + 1)
    ir.Variable(label) -> pad <> "Variable(" <> label <> ")\n"
    ir.Binary(_) -> pad <> "Binary\n"
    ir.Integer(value) -> pad <> "Integer(" <> int.to_string(value) <> ")\n"
    ir.String(value) -> pad <> "String(" <> value <> ")\n"
    ir.Tail -> pad <> "Tail\n"
    ir.Cons -> pad <> "Cons\n"
    ir.Vacant -> pad <> "VACANT (hole)\n"
    ir.Empty -> pad <> "Empty\n"
    ir.Extend(label) -> pad <> "Extend(" <> label <> ")\n"
    ir.Select(label) -> pad <> "Select(" <> label <> ")\n"
    ir.Overwrite(label) -> pad <> "Overwrite(" <> label <> ")\n"
    ir.Tag(label) -> pad <> "Tag(" <> label <> ")\n"
    ir.Case(label) -> pad <> "Case(" <> label <> ")\n"
    ir.NoCases -> pad <> "NoCases\n"
    ir.Perform(label) -> pad <> "Perform(" <> label <> ")\n"
    ir.Handle(label) -> pad <> "Handle(" <> label <> ")\n"
    ir.Builtin(identifier) -> pad <> "Builtin(" <> identifier <> ")\n"
    ir.Reference(_) -> pad <> "Reference\n"
  }
}
