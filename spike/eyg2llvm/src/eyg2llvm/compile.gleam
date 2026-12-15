//// Lower EYG IR to LLVM IR text.
////
//// Closure conversion: every `Lambda` becomes a global function taking one
//// argument and an environment chain. Every constructor that is itself a
//// function (Cons, Extend, Select, Overwrite, Tag, Case, NoCases) and every
//// builtin becomes a global function too; a partial application is a value
//// carrying that function pointer plus the arguments captured so far, and
//// `apply` in the runtime does the currying.
////
//// The runtime is deliberately not in this file. It is runtime.ll. The split
//// is the measurement: the lowering is small, the runtime is not.

import eyg2llvm/ir
import gleam/bit_array
import gleam/int
import gleam/list
import gleam/string

pub type Ctx {
  Ctx(
    counter: Int,
    label_id: Int,
    funcs: List(String),
    globals: List(String),
    labels: List(#(String, Int)),
    partials: List(#(String, String)),
    lowered: List(String),
    rejected: List(String),
  )
}

pub type Lowered {
  Lowered(instrs: List(String), value: String, ctx: Ctx)
}

pub fn new_ctx() -> Ctx {
  Ctx(
    counter: 0,
    label_id: 0,
    funcs: [],
    globals: [],
    labels: [],
    partials: [],
    lowered: [],
    rejected: [],
  )
}

fn fresh(ctx: Ctx) -> #(String, Ctx) {
  let n = ctx.counter
  #("%t" <> int.to_string(n), Ctx(..ctx, counter: n + 1))
}

fn hex_pairs(digits: List(String)) -> List(String) {
  case digits {
    [first, second, ..rest] -> [first <> second, ..hex_pairs(rest)]
    _ -> []
  }
}

// Every byte of a literal is written as a \XX escape, so the declared array
// size is exactly the number of bytes plus the terminator. Doing this by hand
// (grapheme length, a handful of replacements) mis-counts multi-byte UTF-8 and
// is why the first run failed to compile on 21 of the 119 fixtures.
fn hex_literal(hex: String) -> String {
  let pairs = hex_pairs(string.to_graphemes(hex))
  "\"" <> string.join(list.map(pairs, fn(pair) { "\\" <> pair }), "") <> "\\00\""
}

fn ll_bytes(value: String) -> #(Int, String) {
  let hex = bit_array.base16_encode(bit_array.from_string(value))
  let n = bit_array.byte_size(bit_array.from_string(value))
  #(n + 1, hex_literal(hex))
}

fn intern(ctx: Ctx, name: String) -> #(Int, Ctx) {
  case list.find(ctx.labels, fn(pair) { pair.0 == name }) {
    Ok(pair) -> #(pair.1, ctx)
    Error(_) -> {
      let id = ctx.label_id
      let #(size, literal) = ll_bytes(name)
      let global =
        "@s" <> int.to_string(id) <> " = private global [" <> int.to_string(size)
        <> " x i8] c" <> literal
      #(
        id,
        Ctx(
          ..ctx,
          label_id: id + 1,
          globals: [global, ..ctx.globals],
          labels: [#(name, id), ..ctx.labels],
        ),
      )
    }
  }
}

fn mark(ctx: Ctx, kind: String) -> Ctx {
  case list.contains(ctx.lowered, kind) {
    True -> ctx
    False -> Ctx(..ctx, lowered: [kind, ..ctx.lowered])
  }
}

fn reject(ctx: Ctx, kind: String) -> Ctx {
  case list.contains(ctx.rejected, kind) {
    True -> ctx
    False -> Ctx(..ctx, rejected: [kind, ..ctx.rejected])
  }
}

fn emit(ctx: Ctx, text: String) -> Ctx {
  Ctx(..ctx, funcs: [text, ..ctx.funcs])
}

// The global function that implements a partial constructor, emitted once.
// The name is derived from the key, not from a counter, so two nodes that
// need the same constructor share one definition by construction. The body is
// emitted only the first time the key is seen.
fn partial_function(ctx: Ctx, key: String, body: String) -> #(String, Ctx) {
  case list.find(ctx.partials, fn(pair) { pair.0 == key }) {
    Ok(pair) -> #(pair.1, ctx)
    Error(_) -> {
      let name = "p_" <> key
      let c = emit(ctx, "define ptr @" <> name <> "(ptr %arg, ptr %cap) {\n" <> body <> "\n}\n")
      #(
        name,
        Ctx(..c, partials: [#(key, name), ..c.partials]),
      )
    }
  }
}

pub fn lower(root: ir.Node, env: String, ctx: Ctx) -> Lowered {
  case root {
    ir.Variable(label) -> {
      let #(id, c) = intern(ctx, label)
      let #(name, c) = fresh(c)
      Lowered(
        instrs: [
          "  " <> name <> " = call ptr @lookup(ptr " <> env
          <> ", ptr @s" <> int.to_string(id) <> ")",
        ],
        value: name,
        ctx: mark(c, "Variable"),
      )
    }

    ir.Lambda(param, body) -> {
      let #(id, c) = intern(ctx, param)
      let n = c.counter
      let inner = lower(body, "%env", Ctx(..c, counter: n + 1))
      let text =
        "define ptr @lam" <> int.to_string(n) <> "(ptr %arg, ptr %env) {\n"
        <> string.join(inner.instrs, "\n")
        <> "\n  ret ptr " <> inner.value <> "\n}\n"
      let c2 = emit(inner.ctx, text)
      let #(func, c2) = fresh(c2)
      let #(value, c2) = fresh(c2)
      Lowered(
        instrs: [
          "  " <> value <> " = call ptr @mkclosure(ptr @lam" <> int.to_string(n)
          <> ", ptr " <> env <> ", ptr @s" <> int.to_string(id) <> ")",
        ],
        value: value,
        ctx: mark(c2, "Lambda"),
      )
    }

    ir.Apply(function, argument) -> {
      let left = lower(function, env, ctx)
      let right = lower(argument, env, left.ctx)
      let #(name, c) = fresh(right.ctx)
      Lowered(
        instrs: list.flatten([
          left.instrs,
          right.instrs,
          [
            "  " <> name <> " = call ptr @apply(ptr " <> left.value
            <> ", ptr " <> right.value <> ")",
          ],
        ]),
        value: name,
        ctx: mark(c, "Apply"),
      )
    }

    ir.Let(label, value, then) -> {
      let #(id, c) = intern(ctx, label)
      let bound = lower(value, env, c)
      let #(cell, c) = fresh(bound.ctx)
      let body = lower(then, cell, c)
      Lowered(
        instrs: list.flatten([
          bound.instrs,
          [
            "  " <> cell <> " = call ptr @mkentry(ptr @s" <> int.to_string(id)
            <> ", ptr " <> bound.value <> ", ptr " <> env <> ")",
          ],
          body.instrs,
        ]),
        value: body.value,
        ctx: mark(body.ctx, "Let"),
      )
    }

    ir.Integer(value) -> {
      let #(name, c) = fresh(ctx)
      Lowered(
        instrs: [
          "  " <> name <> " = call ptr @mkint(i64 " <> int.to_string(value) <> ")",
        ],
        value: name,
        ctx: mark(c, "Integer"),
      )
    }

    ir.String(value) -> {
      let #(id, c) = intern(ctx, value)
      let #(name, c) = fresh(c)
      Lowered(
        instrs: [
          "  " <> name <> " = call ptr @mkstring(ptr @s" <> int.to_string(id)
          <> ", i64 " <> int.to_string(bit_array.byte_size(bit_array.from_string(value)))
          <> ")",
        ],
        value: name,
        ctx: mark(c, "String"),
      )
    }

    ir.Binary(bits) -> {
      let n = ctx.counter
      let size = bit_array.byte_size(bits)
      let global =
        "@b" <> int.to_string(n) <> " = private global [" <> int.to_string(size + 1)
        <> " x i8] c" <> hex_literal(bit_array.base16_encode(bits))
      let c = Ctx(..ctx, counter: n + 1, globals: [global, ..ctx.globals])
      let #(name, c) = fresh(c)
      Lowered(
        instrs: [
          "  " <> name <> " = call ptr @mkbinary(ptr @b" <> int.to_string(n)
          <> ", i64 " <> int.to_string(size) <> ")",
        ],
        value: name,
        ctx: mark(c, "Binary"),
      )
    }

    ir.Tail -> {
      let #(name, c) = fresh(ctx)
      Lowered(
        instrs: ["  " <> name <> " = call ptr @mktail()"],
        value: name,
        ctx: mark(c, "Tail"),
      )
    }

    ir.Cons -> partial(ctx, "cons", 2, "Cons2", cons_body())

    ir.Vacant -> {
      let #(name, c) = fresh(ctx)
      Lowered(
        instrs: ["  " <> name <> " = call ptr @mkvacant()"],
        value: name,
        ctx: mark(c, "Vacant"),
      )
    }

    ir.Empty -> {
      let #(name, c) = fresh(ctx)
      Lowered(
        instrs: ["  " <> name <> " = call ptr @mkrecord(ptr null)"],
        value: name,
        ctx: mark(c, "Empty"),
      )
    }

    ir.Extend(label) -> labelled_partial(ctx, label, "Extend", 2)
    ir.Select(label) -> labelled_partial(ctx, label, "Select", 1)
    ir.Overwrite(label) ->
      labelled_partial(ctx, label, "Overwrite", 2)
    ir.Tag(label) -> labelled_partial(ctx, label, "Tag", 1)
    ir.Case(label) -> labelled_partial(ctx, label, "Match", 3)

    ir.NoCases -> partial(ctx, "nocases", 1, "NoCases2", nocases_body())

    ir.Perform(_label) -> refused(ctx, "Perform")
    ir.Handle(_label) -> refused(ctx, "Handle")
    ir.Reference(_target) -> refused(ctx, "Reference")

    ir.Builtin(name) -> builtin(ctx, name)
  }
}

fn refused(ctx: Ctx, kind: String) -> Lowered {
  let #(value, c) = fresh(ctx)
  Lowered(
    instrs: ["  " <> value <> " = call ptr @trap_unsupported()"],
    value: value,
    ctx: reject(c, kind),
  )
}

fn partial(ctx: Ctx, key: String, arity: Int, kind: String, body: String) -> Lowered {
  let #(name, c) = partial_function(ctx, key, body)
  let #(label, c) = intern(c, kind)
  let #(value, c) = fresh(c)
  let ctor =
    case key {
      "Tag_" <> _ -> "mktagpartial"
      _ -> "mkpartial"
    }
  Lowered(
    instrs: [
      "  " <> value <> " = call ptr @" <> ctor <> "(ptr @" <> name
      <> ", ptr null, ptr @s" <> int.to_string(label)
      <> ", i64 " <> int.to_string(arity) <> ")",
    ],
    value: value,
    ctx: mark(c, key),
  )
}

fn labelled_partial(ctx: Ctx, label: String, kind: String, arity: Int) -> Lowered {
  let #(id, c) = intern(ctx, label)
  let shown =
    case kind {
      "Tag" -> label
      _ -> kind <> "2(label: " <> "\"" <> label <> "\"" <> ")"
    }
  partial(c, kind <> "_" <> int.to_string(id), arity, shown, constructor_body(kind, id))
}

fn constructor_body(kind: String, label_id: Int) -> String {
  let id = int.to_string(label_id)
  case kind {
    "Extend" ->
      "  %value = call ptr @entry_value(ptr %cap)\n"
      <> "  %record = call ptr @extend_record(ptr @s" <> id
      <> ", ptr %value, ptr %arg)\n"
      <> "  ret ptr %record\n"
    "Select" ->
      "  %record = call ptr @select_field(ptr @s" <> id <> ", ptr %arg)\n"
      <> "  ret ptr %record\n"
    "Overwrite" ->
      "  %value = call ptr @entry_value(ptr %cap)\n"
      <> "  %record = call ptr @overwrite_record(ptr @s" <> id
      <> ", ptr %value, ptr %arg)\n"
      <> "  ret ptr %record\n"
    "Tag" ->
      "  %tagged = call ptr @mktagged(ptr @s" <> id <> ", ptr %arg)\n"
      <> "  ret ptr %tagged\n"
    "Match" ->
      "  %otherwise = call ptr @entry_value(ptr %cap)\n"
      <> "  %rest = call ptr @entry_next(ptr %cap)\n"
      <> "  %branch = call ptr @entry_value(ptr %rest)\n"
      <> "  %result = call ptr @match_case(ptr @s" <> id
      <> ", ptr %branch, ptr %otherwise, ptr %arg)\n"
      <> "  ret ptr %result\n"
    _ -> "  ret ptr null\n"
  }
}

fn cons_body() -> String {
  "  %item = call ptr @entry_value(ptr %cap)\n"
  <> "  %list = call ptr @cons_onto(ptr %item, ptr %arg)\n"
  <> "  ret ptr %list\n"
}

fn nocases_body() -> String {
  "  call void @no_match()\n"
  <> "  ret ptr null\n"
}

fn builtin_arities() -> List(#(String, Int)) {
  [
    #("int_add", 2),
    #("int_subtract", 2),
    #("int_multiply", 2),
    #("int_divide", 2),
    #("int_compare", 2),
    #("int_absolute", 1),
    #("int_to_string", 1),
    #("string_length", 1),
    #("string_append", 2),
    #("list_pop", 1),
    #("list_fold", 3),
    #("equal", 2),
  ]
}

fn ll_name(name: String) -> String {
  name
  |> string.replace(" ", "_")
  |> string.replace(".", "_")
  |> string.replace("-", "_")
}

fn builtin(ctx: Ctx, name: String) -> Lowered {
  case list.find(builtin_arities(), fn(pair) { pair.0 == name }) {
    Error(_) -> refused(ctx, "builtin " <> name)
    Ok(#(_, arity)) -> {
      let #(label, c) = intern(ctx, "Builtin2(identifier: " <> "\"" <> name <> "\"" <> ")")
      let #(value, c) = fresh(c)
      Lowered(
        instrs: [
          "  " <> value <> " = call ptr @mkpartial(ptr @b_" <> ll_name(name)
          <> ", ptr null, ptr @s" <> int.to_string(label)
          <> ", i64 " <> int.to_string(arity) <> ")",
        ],
        value: value,
        ctx: mark(c, "Builtin"),
      )
    }
  }
}

pub fn module(root: ir.Node, runtime: String) -> #(String, Ctx) {
  let result = lower(root, "null", new_ctx())
  let globals = string.join(result.ctx.globals, "\n")
  let funcs = string.join(result.ctx.funcs, "\n")
  let body = string.join(result.instrs, "\n")
  let main =
    "define i32 @main(i32 %argc, ptr %argv) {\n" <> body
    <> "\n  call void @print(ptr " <> result.value <> ")\n"
    <> "  call i32 @putchar(i32 10)\n"
    <> "  ret i32 0\n}\n"
  #(runtime <> "\n" <> globals <> "\n\n" <> funcs <> "\n" <> main, result.ctx)
}
