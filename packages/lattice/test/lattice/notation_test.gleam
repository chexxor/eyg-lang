import eyg/ir/tree as ir
import gleam/int
import gleam/io
import gleam/list
import gleeunit/should
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/coverage
import lattice/notation

// L2.1 notation registry (docs/plan/structured-editors/lattice.md): notation
// is data, not code paths. The registry resolves a node to a notation by
// first match, with the M0 structural dispatch as the deterministic default.
// These tests pin: the default renders exactly like the M0 editor over the
// whole corpus, lookup is deterministic over every node, first-match order
// decides, and the fallback chain is total.

/// Every node of a tree, pre-order (the walk `ir.children` defines).
fn all_nodes(node: ir.Node(Nil)) -> List(ir.Node(Nil)) {
  list.append(
    [node],
    list.flat_map(ir.children(node), fn(child) { all_nodes(child) }),
  )
}

/// The lens paths of a cell tree - the edit surface of a projection.
fn lens_paths(tree: cell.Cell) -> List(List(Int)) {
  list.map(cell.lenses(tree), fn(lens) { lens.path })
}

pub fn default_registry_renders_like_the_m0_editor_test() {
  // The strongest L2.1 property: with the default registry, the registry
  // renders EXACTLY the M0 structural projection - same text, same lens
  // paths - over every one of the 32 corpus programs. A notation layer that
  // changed the default rendering would fail here.
  list.each(programs, fn(entry) {
    let #(id, document) = entry
    let assert Ok(node) = coverage.decode(document)
    let via_registry = notation.render(notation.default(), [], node)
    via_registry
    |> cell.to_text
    |> should.equal(cell.editor(node) |> cell.to_text)
    lens_paths(via_registry) |> should.equal(lens_paths(cell.editor(node)))
    io.println("ok: " <> id)
  })
}

pub fn lookup_is_deterministic_over_the_corpus_test() {
  // Every node of every corpus program resolves twice to the SAME notation
  // id (purity), and always resolves at all (totality). The determinism the
  // L2.4 signal rests on, measured over the whole corpus.
  list.each(programs, fn(entry) {
    let #(_, document) = entry
    let assert Ok(node) = coverage.decode(document)
    list.each(all_nodes(node), fn(each) {
      notation.lookup(notation.default(), each).id
      |> should.equal(notation.lookup(notation.default(), each).id)
    })
  })
}

pub fn first_match_wins_test() {
  // A notation extended over the default takes priority for the nodes it
  // applies to; everything else keeps the structural default.
  let int_notation =
    notation.Notation(
      id: "int-box",
      applies_to: fn(node) {
        let #(exp, _) = node
        case exp {
          ir.Integer(_) -> True
          _ -> False
        }
      },
      cell_tree: fn(_child, _path, node) {
        let #(exp, _) = node
        case exp {
          ir.Integer(value) -> cell.Constant("[" <> int.to_string(value) <> "]")
          _ -> cell.Constant("?")
        }
      },
      default_for: False,
    )
  let registry = notation.extend(notation.default(), int_notation)

  let integer = #(ir.Integer(9), Nil)
  let string = #(ir.String("s"), Nil)
  notation.lookup(registry, integer).id |> should.equal("int-box")
  notation.lookup(registry, string).id |> should.equal("structural")

  notation.render(registry, [], integer)
  |> cell.to_text
  |> should.equal("[9]")
  notation.render(registry, [], string)
  |> cell.to_text
  |> should.equal("s")
}

pub fn extend_gives_higher_priority_to_the_last_added_test() {
  // Two notations apply to the same node: the one extended last (prepended,
  // first match) wins. The order of the registry IS the priority.
  let first =
    notation.Notation(
      id: "first",
      applies_to: fn(_) { True },
      cell_tree: fn(_child, _path, _node) { cell.Constant("first") },
      default_for: False,
    )
  let second =
    notation.Notation(
      id: "second",
      applies_to: fn(_) { True },
      cell_tree: fn(_child, _path, _node) { cell.Constant("second") },
      default_for: False,
    )
  let registry =
    notation.default()
    |> notation.extend(first)
    |> notation.extend(second)
  notation.lookup(registry, #(ir.Integer(1), Nil)).id
  |> should.equal("second")
}

pub fn default_entry_is_used_when_nothing_else_matches_test() {
  // No entry applies: the entry marked default_for wins (there is no
  // structural entry here - the fallback is the registry's own default).
  let int_notation =
    notation.Notation(
      id: "int-box",
      applies_to: fn(node) {
        let #(exp, _) = node
        case exp {
          ir.Integer(_) -> True
          _ -> False
        }
      },
      cell_tree: fn(_child, _path, node) {
        let #(exp, _) = node
        case exp {
          ir.Integer(_) -> cell.Constant("boxed")
          _ -> cell.Constant("?")
        }
      },
      default_for: True,
    )
  let registry = notation.empty() |> notation.extend(int_notation)
  notation.lookup(registry, #(ir.String("s"), Nil)).id
  |> should.equal("int-box")
}

pub fn lookup_is_total_without_any_default_test() {
  // A registry with no matching entry and no default_for entry still
  // resolves: the structural dispatch is the last-resort fallback, so lookup
  // is total even on a hand-built registry.
  let never =
    notation.Notation(
      id: "never",
      applies_to: fn(_) { False },
      cell_tree: fn(_child, _path, _node) { cell.Constant("?") },
      default_for: False,
    )
  let registry = notation.empty() |> notation.extend(never)
  notation.lookup(registry, #(ir.Integer(1), Nil)).id
  |> should.equal("structural")
}
