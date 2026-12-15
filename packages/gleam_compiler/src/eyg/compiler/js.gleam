import eyg/analysis/precondition
import eyg/ir/tree as ir
import gleam/int
import gleam/list
import gleam/string

/// A function the host declared, as the CLI read it from the module's certificate.
///
/// The backend needs four things: the name the program writes, the export in the
/// module, the module itself and the arity the name is curried over. It does not
/// need the type - the checker already refused a call whose shape disagrees.
pub type Foreign {
  Foreign(name: String, export: String, module: String, arity: Int)
}

// can't wrap program in `()` because js assumes expression and breaks with let
// but also cant wrap in `{}` because in brackets is assuemd to be object
// label is the name of a function that is passed to the runner.
fn assign_to(source: ir.Node(Nil), label) {
  let #(exp, _meta) = source
  case exp {
    ir.Let(x, v, t) -> ir.let_(x, v, assign_to(t, label))
    _ ->
      ir.let_(label, source, ir.apply(ir.variable("run"), ir.variable(label)))
  }
}

/// The effects the compiled runtime performs, as Gleam text: a label and the
/// JavaScript that performs it. `eyg/compiler/capability` reports every other
/// label before a program is compiled, so a compiled program cannot reach the
/// lookup guard below - it is defence in depth for IR that skips that check.
///
/// There is no host under compiled code, so this table is short on purpose. It
/// used to carry `Ask: (_) => 10`, a stub that made a compiled program that
/// performed `Ask` report the number 10 for an effect nobody implemented
/// (corpus `E3`). A program that discharges to an effect outside the table -
/// `StandardOut` above all, which is how `handle` answers a program effect - is
/// refused before it emits, and the hint names `eyg run` as the runtime that
/// has the effect; the composition that needs `StandardOut` runs on the
/// reference runtime, not on this table.
pub const effects = [
  #("Alert", "(x) => window.alert(x)"),
  #("Log", "(x) => console.log(x)"),
]

/// The labels of `effects`, in the order they are emitted.
pub fn supported_effects() -> List(String) {
  list.map(effects, fn(effect) { effect.0 })
}

/// The `extrinsic` the compiled program calls for an effect: look the label up
/// in `effects`, and when this runtime does not perform it, throw in the same
/// vocabulary the rest of the emitted code uses.
pub fn basic() -> String {
  let table =
    effects
    |> list.map(fn(effect) { effect.0 <> ": " <> effect.1 })
    |> list.intersperse(", ")
    |> string.concat
  string.concat([
    "(label, value) => {\n", "  const effects = {", table, "};\n",
    "  if (!Object.hasOwn(effects, label)) throw {eygBreak: {UnsupportedEffect: label}};\n",
    "  return effects[label](value);\n", "}",
  ])
}

pub fn render(exp: ir.Node(Nil), handler: String) -> String {
  render_with(exp, handler, [])
}

/// Render with the host's declared foreign functions.
///
/// A foreign name is emitted as a `let` next to the builtin definitions, so the
/// program sees it as an ordinary function. The wrapper converts the compiled
/// representation (cons lists, `{$T, $V}` tags, `Uint8Array` binaries) into the
/// plain JavaScript a host function is written against, and the answer back.
/// That is the same conversion the reference interpreter's boundary makes, so the
/// host function sees the same shapes in both runtimes.
pub fn render_with(
  exp: ir.Node(Nil),
  handler: String,
  foreign: List(Foreign),
) -> String {
  // A builtin the checker discharged at every call site has no caller left: the
  // guarded definition would be emitted and never reached.
  let used =
    exp
    |> ir.list_builtins
    |> list.filter(fn(name) { precondition.needs_definition(exp, name) })
  let #(definitions, program) = case needs_effect_runtime(exp) {
    False -> #(list.map(used, render_builtin), do_render(exp))
    True -> {
      let used = [
        "bind",
        "handle",
        ..list.filter(used, fn(x) { x != "bind" && x != "handle" })
      ]
      #(
        [extrinsic(handler), ..list.map(used, render_builtin)],
        do_render(assign_to(exp, "program")),
      )
    }
  }
  list.append(foreign_definitions(foreign), list.append(definitions, [program]))
  |> list.filter(fn(x) { x != "" })
  |> list.intersperse(";\n")
  |> string.concat
}

// The host's handler is a map of labels to answers, or a function that decides a
// label itself. The two forms meet here and nowhere else: a map answers the
// runtime's question - "does this label have an entry?" - and a label with no
// entry is the `UnhandledEffect` break the reference machine raises, carrying the
// value the program lifted; a function handler (`js.basic()`) carries its own
// table and its own refusal, so the wrapper delegates to it unchanged.
fn extrinsic(handler: String) -> String {
  "let eygHost = "
  <> handler
  <> ";\nlet extrinsic = (label, value) => {\n  if (typeof eygHost === \"function\") return eygHost(label, value);\n  const handler = eygHost[label];\n  if (handler === undefined) throw {eygBreak: {UnhandledEffect: {label, value}}};\n  return handler(value);\n}"
}

fn foreign_definitions(foreign: List(Foreign)) -> List(String) {
  case foreign {
    [] -> []
    _ -> [foreign_helper, ..list.map(foreign, render_foreign)]
  }
}

fn render_foreign(function: Foreign) -> String {
  "let "
  <> function.name
  <> " = eygForeign("
  <> json_string(function.module)
  <> ", "
  <> json_string(function.export)
  <> ", "
  <> int.to_string(function.arity)
  <> ")"
}

fn json_string(text: String) -> String {
  "\"" <> escape_js(text) <> "\""
}

// The boundary helper. Emitted once, only when a program names a foreign
// function. `eygToPlain` reads the compiled representation; `plainToEyg` writes
// it back. A value the boundary cannot carry is a break that names the builtin,
// never a silent coercion.
const foreign_helper =
  "function eygToPlain(value) {
  if (value === undefined || value === null) return undefined;
  if (typeof Eff !== 'undefined' && value instanceof Eff) {
    throw {eygBreak: {Unrepresentable: {builtin: 'foreign', args: []}}};
  }
  if (value instanceof Uint8Array) return value;
  if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') return value;
  if (Array.isArray(value)) {
    const items = [];
    let cursor = value;
    while (Array.isArray(cursor) && cursor.length === 2) {
      items.push(eygToPlain(cursor[0]));
      cursor = cursor[1];
    }
    if (Array.isArray(cursor) && cursor.length === 0) return items;
    items.push(eygToPlain(cursor));
    return items;
  }
  if (typeof value === 'object' && '$T' in value) {
    return {[value.$T]: eygToPlain(value.$V)};
  }
  const fields = {};
  for (const [key, inner] of Object.entries(value)) fields[key] = eygToPlain(inner);
  return fields;
}

function plainToEyg(value) {
  if (value === undefined || value === null) return {};
  if (typeof value === 'object' && value !== null && !Array.isArray(value)) {
    // A host that writes the boundary grammar by hand - the only way to express a
    // tagged union in JavaScript - is normalised, not passed through. This is the
    // same rule the reference runtime applies, so both sides read one host file
    // the same way.
    if ('integer' in value) return value.integer;
    if ('string' in value) return value.string;
    if ('binary' in value) return new Uint8Array(Buffer.from(value.binary['/'].bytes, 'base64'));
    if ('list' in value) return value.list.map(plainToEyg);
    if ('record' in value) {
      const fields = {};
      for (const [key, inner] of Object.entries(value.record)) fields[key] = plainToEyg(inner);
      return fields;
    }
    if ('tagged' in value) return {$T: value.tagged.label, $V: plainToEyg(value.tagged.value)};
  }
  if (typeof value === 'number') {
    if (!Number.isSafeInteger(value)) {
      throw {eygBreak: {Unrepresentable: {builtin: 'foreign', args: []}}};
    }
    return value;
  }
  if (typeof value === 'string') return value;
  if (value instanceof Uint8Array) return value;
  if (typeof value === 'boolean') return {$T: value ? 'True' : 'False', $V: {}};
  if (Array.isArray(value)) {
    return value.reduceRight((tail, item) => [plainToEyg(item), tail], []);
  }
  if (typeof value === 'object') {
    const entries = Object.entries(value);
    if (entries.length === 1 && typeof entries[0][1] === 'object' && entries[0][1] !== null) {
      return {$T: entries[0][0], $V: plainToEyg(entries[0][1])};
    }
    const fields = {};
    for (const [key, inner] of entries) fields[key] = plainToEyg(inner);
    return fields;
  }
  throw {eygBreak: {Unrepresentable: {builtin: 'foreign', args: []}}};
}

function eygForeign(module, exported, arity) {
  // The host is found in the registry the embedding installs, and only then by
  // requiring the file. A compiled program run as CommonJS has `require`; one
  // evaluated inside another process does not, so the registry is the portable
  // half and require is the convenience.
  const hosts = globalThis.__eygFfiHosts || {};
  const source = hosts[module] || (typeof require === 'undefined' ? undefined : require(module));
  const host = source ? source[exported] : undefined;
  if (typeof host !== 'function') {
    throw {eygBreak: {UndefinedBuiltin: exported}};
  }
  const gather = (taken, args) => {
    if (taken === arity) return plainToEyg(host(...args));
    return (argument) => gather(taken + 1, [...args, eygToPlain(argument)]);
  };
  return arity === 0 ? plainToEyg(host()) : gather(0, []);
}"

fn needs_effect_runtime(node: ir.Node(Nil)) {
  case node.0 {
    ir.Perform(_)
    | ir.Handle(_)
    | ir.Builtin("bind")
    | ir.Builtin("fix")
    | ir.Builtin("list_fold")
    | ir.Builtin("binary_fold") -> True
    _ -> list.any(ir.children(node), needs_effect_runtime)
  }
}

fn do_render(source) {
  let #(exp, _meta) = source
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Cons, _), value), _), tail) -> {
      let #(items, tail) = gather_items(tail, [value])
      render_list(list.reverse(items), do_render(tail))
    }
    ir.Tail -> "[]"
    ir.Apply(#(ir.Apply(#(ir.Extend(label), _), value), _), rest) -> {
      // Do string in render_fields
      let #(fields, tail) = gather_extends(rest, [#(label, value)])
      let fields =
        list.map(fields, fn(field) {
          string.concat([field.0, ": ", do_render(field.1)])
        })
        |> list.intersperse(", ")
        |> string.concat
      case tail.0 {
        // Wrap in brackets because sometimes the thing is treated as a block
        ir.Empty -> string.concat(["({", fields, "})"])
        // `capability.unsupported` reports this as `ImproperRecord` before a
        // program is compiled; the break is what IR that skipped the check gets
        // instead of the panic it used to raise here.
        _ ->
          render_break("ImproperRecord", "extended onto " <> shape_name(tail.0))
      }
    }
    ir.Apply(#(ir.Apply(#(ir.Overwrite(label), _), value), _), rest) -> {
      // Do string in render_fields
      let #(fields, tail) = gather_overwrites(rest, [#(label, value)])
      let fields =
        list.map(fields, fn(field) {
          string.concat([field.0, ": ", do_render(field.1)])
        })
        |> list.intersperse(", ")
        |> string.concat
      // Wrap in brackets because sometimes the thing is treated as a block
      string.concat(["({...", do_render(tail), ", ", fields, "})"])
    }
    ir.Empty -> "({})"
    ir.Apply(#(ir.Select(label), _), from) ->
      string.concat([do_render(from), ".", label])
    ir.Apply(#(ir.Tag(label), _), value) ->
      string.concat(["{$T: \"", label, "\", $V: ", do_render(value), "}"])
    // Not needed call works fine
    // e.Apply(e.Apply(e.Apply(e.Case(label), branch), otherwise), value) -> {
    //   let branches = render_branches(label, branch, otherwise, "")
    //   ["(function($) { switch ($.$T) {\n", branches, "}})(", do_render(value), ")"]
    //   |> string.concat()
    // }
    ir.Apply(#(ir.Apply(#(ir.Case(label), _), branch), _), otherwise) -> {
      let branches = render_branches(label, branch, otherwise, "")
      ["(function($) { switch ($.$T) {\n", branches, "}})"]
      |> string.concat()
    }
    ir.Apply(#(ir.Apply(#(ir.Builtin("bind"), _), value), _), then) ->
      string.concat(["bind(", do_render(value), ", ", do_render(then), ")"])
    // A builtin call whose guard the checker discharged. The arguments are integer
    // literals and the operator's result is provably inside the range the target
    // represents exactly, so the run-time check could never fire and the call site
    // is emitted as the operator itself.
    ir.Apply(#(ir.Apply(#(ir.Builtin(name), _), left), _), right) ->
      case precondition.discharged_call(exp) {
        Ok(discharge) ->
          string.concat([
            "(",
            do_render(left),
            " ",
            discharge.operator,
            " ",
            do_render(right),
            ")",
          ])
        Error(_) ->
          string.concat([
            do_render(ir.builtin(name)),
            "(",
            do_render(left),
            ")",
            "(",
            do_render(right),
            ")",
          ])
      }
    ir.Apply(f, a) -> string.concat([do_render(f), "(", do_render(a), ")"])
    ir.Variable(x) -> x
    ir.Lambda(x, body) -> {
      string.concat(["((", x, ") => {\n", render_body(body), ";\n})"])
    }
    ir.Let(x, value, then) -> {
      string.concat(["let ", x, " = ", do_render(value), ";\n", do_render(then)])
    }
    ir.Integer(value) -> int.to_string(value)
    ir.Binary(bytes) -> "new Uint8Array([" <> render_bytes(bytes) <> "])"
    ir.String(content) -> string.concat(["\"", escape_js(content), "\""])
    ir.Perform(label) -> string.concat(["perform (\"", label, "\")"])
    ir.Handle(label) -> string.concat(["handle (\"", label, "\")"])
    ir.Builtin(identifier) ->
      case render_builtin(identifier) {
        "" -> render_break("UndefinedBuiltin", identifier)
        _ -> identifier
      }
    ir.Vacant -> render_break("NotImplemented", "")
    // A shape this backend has no clause for. `capability.unsupported` names the
    // user construct for the shapes it knows (a `match` with no branch is an
    // `Apply` over `NoCases`); this break is what the rest get, and it says which
    // shape it tripped on instead of dying in the compiler's own code (corpus
    // `E1`).
    _ -> render_break("UnsupportedExpression", shape_name(exp))
  }
}

/// The name of an IR shape. Exhaustive on purpose: a new shape in `ir.Expression`
/// has to be thought about here too.
fn shape_name(exp: ir.Expression(Nil)) -> String {
  case exp {
    ir.Variable(_) -> "Variable"
    ir.Lambda(_, _) -> "Lambda"
    ir.Apply(_, _) -> "Apply"
    ir.Let(_, _, _) -> "Let"
    ir.Binary(_) -> "Binary"
    ir.Integer(_) -> "Integer"
    ir.String(_) -> "String"
    ir.Tail -> "Tail"
    ir.Cons -> "Cons"
    ir.Vacant -> "Vacant"
    ir.Empty -> "Empty"
    ir.Extend(_) -> "Extend"
    ir.Select(_) -> "Select"
    ir.Overwrite(_) -> "Overwrite"
    ir.Tag(_) -> "Tag"
    ir.Case(_) -> "Case"
    ir.NoCases -> "NoCases"
    ir.Perform(_) -> "Perform"
    ir.Handle(_) -> "Handle"
    ir.Builtin(_) -> "Builtin"
    ir.Reference(_) -> "Reference"
  }
}

fn render_break(kind, label) {
  "(() => { throw {eygBreak: {"
  <> kind
  <> ": \""
  <> escape_js(label)
  <> "\"}}; })()"
}

fn render_bytes(bytes) {
  case bytes {
    <<byte:8, rest:bits>> -> int.to_string(byte) <> "," <> render_bytes(rest)
    _ -> ""
  }
}

fn escape_js(content) {
  content
  |> string.replace("\\", "\\\\")
  |> string.replace("\"", "\\\"")
  |> string.replace("\n", "\\n")
  |> string.replace("\r", "\\r")
  |> string.replace("\u{2028}", "\\u2028")
  |> string.replace("\u{2029}", "\\u2029")
}

fn render_body(source) {
  let #(body, _) = source
  case body {
    ir.Let(x, v, t) ->
      string.concat(["  let ", x, " = ", do_render(v), ";\n", render_body(t)])
    _other -> string.concat(["  return ", do_render(source)])
  }
}

fn render_list(items, acc) {
  case items {
    [] -> acc
    [i, ..rest] ->
      render_list(rest, string.concat(["[", do_render(i), ", ", acc, "]"]))
  }
}

fn gather_items(source, acc) {
  let #(tail, _) = source
  case tail {
    ir.Apply(#(ir.Apply(#(ir.Cons, _), value), _), tail) ->
      gather_items(tail, [value, ..acc])
    _ -> #(list.reverse(acc), source)
  }
}

fn gather_extends(source, acc) {
  let #(tail, _) = source
  case tail {
    ir.Apply(#(ir.Apply(#(ir.Extend(label), _), value), _), tail) ->
      gather_extends(tail, [#(label, value), ..acc])
    _ -> #(list.reverse(acc), source)
  }
}

fn gather_overwrites(source, acc) {
  let #(tail, _) = source

  case tail {
    ir.Apply(#(ir.Apply(#(ir.Overwrite(label), _), value), _), tail) ->
      gather_overwrites(tail, [#(label, value), ..acc])
    _ -> #(list.reverse(acc), source)
  }
}

fn render_branches(label, branch, otherwise, acc: String) {
  let acc =
    string.concat([acc, "case '", label, "': ", render_body(branch), "($.$V)\n"])
  let #(exp, _meta) = otherwise
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Case(label), _), branch), _), otherwise) ->
      render_branches(label, branch, otherwise, acc)
    ir.NoCases -> acc
    _ -> string.concat([acc, "default: ", render_body(otherwise), "($)"])
  }
}

fn render_builtin(identifier) {
  case identifier {
    "bind" ->
      "function Eff(label, value, k) {
  this.label = label;
  this.value = value;
  this.k = k;
}

let bind = (m, then) => {
  if (!(m instanceof Eff)) return then(m);
  let k = (x) => bind(m.k(x), then);
  return new Eff(m.label, m.value, k);
};

let perform = (label) => (value) => new Eff(label, value, (x) => x);

let run = (exec) => {
  let m = exec
  while (m instanceof Eff) {
    m = m.k(extrinsic(m.label, m.value));
  }
  return m;
}"
    "handle" ->
      "let handle = (label) => (handler) => (exec) => {
  return do_handle(label, handler, exec({}));
};

let do_handle = (label, handler, m) => {
  if (!(m instanceof Eff)) return m;
  let k = (x) => do_handle(label, handler, m.k(x));
  if (m.label == label) return handler(m.value)(k);
  return new Eff(m.label, m.value, k);
}"
    "int_add" ->
      "let int_add = (x) => (y) => {\n  const result = x + y;\n  if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: \"int_add\", args: [x, y]}}};\n  return result;\n}"
    "int_absolute" -> "let int_absolute = (x) => Math.abs(x)"
    "equal" ->
      "let equal = (x) => (y) => {
  const same = (a, b) => {
    if (a === b) return true;
    // EYG values do not use null, but host callbacks can return it. Since typeof null is 'object', guard it before Object.keys.
    if (a === null || b === null || typeof a !== 'object' || typeof b !== 'object') return false;
    if (Array.isArray(a) !== Array.isArray(b) || ArrayBuffer.isView(a) !== ArrayBuffer.isView(b)) return false;
    const keys = Object.keys(a);
    return keys.length === Object.keys(b).length && keys.every(k => Object.hasOwn(b, k) && same(a[k], b[k]));
  };
  return {$T: same(x, y) ? 'True' : 'False', $V: {}};
}"
    "$undefined_variable" ->
      "let $undefined_variable = (name) => { throw {eygBreak: {UndefinedVariable: name}}; }"
    "fix" ->
      "let fix = (f) => {
  const self = (x) => bind(f(self), (g) => g(x));
  return f(self);
}"
    "never" ->
      "let never = (value) => {
  throw {eygBreak: {IncorrectTerm: {expected: \"Never\", got: value}}};
}"
    "int_subtract" ->
      "let int_subtract = (x) => (y) => {\n  const result = x - y;\n  if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: \"int_subtract\", args: [x, y]}}};\n  return result;\n}"
    "int_multiply" ->
      "let int_multiply = (x) => (y) => {\n  const result = x * y;\n  if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: \"int_multiply\", args: [x, y]}}};\n  return result;\n}"
    "int_divide" ->
      "let int_divide = (x) => (y) => y === 0 ? {$T: \"Error\", $V: {}} : {$T: \"Ok\", $V: Math.trunc(x / y)}"
    "int_parse" ->
      "let int_parse = (x) => {
  if (!/^[-+]?(\\d+)$/.test(x)) return {$T: \"Error\", $V: {}};
  const parsed = Number.parseInt(x, 10);
  if (Number.isNaN(parsed)) {
    return {$T: \"Error\", $V: {}};
  }
  return {$T: \"Ok\", $V: parsed}
}"
    "int_to_string" -> "let int_to_string = (x) => x.toString()"
    "int_compare" ->
      "let int_compare = (x) => (y) => {
  if (x < y) return {$T: \"Lt\", $V: {}}
  if (x > y) return {$T: \"Gt\", $V: {}}
  return {$T: \"Eq\", $V: {}}
}"
    "string_append" -> "let string_append = (x) => (y) => x + y"
    "string_split" ->
      "let string_split = (x) => (separator) => {
  const parts = separator === '' ? Array.from(new Intl.Segmenter().segment(x), s => s.segment) : x.split(separator);
  return {head: parts[0] ?? '', tail: parts.slice(1).reduceRight((tail, head) => [head, tail], [])};
}"
    "string_uppercase" -> "let string_uppercase = (x) => x.toUpperCase()"
    "string_split_once" ->
      "let string_split_once = (x) => (separator) => {
  const i = x.indexOf(separator);
  return i < 0 ? {$T: 'Error', $V: {}} : {$T: 'Ok', $V: {pre: x.slice(0, i), post: x.slice(i + separator.length)}};
}"
    "string_lowercase" -> "let string_lowercase = (x) => x.toLowerCase()"
    "string_replace" ->
      "let string_replace = (x) => (pattern) => (replacement) => x.replaceAll(pattern, () => replacement)"
    "string_starts_with" ->
      "let string_starts_with = (x) => (y) => ({$T: x.startsWith(y) ? \"True\" : \"False\", $V: {}})"
    "string_ends_with" ->
      "let string_ends_with = (x) => (y) => ({$T: x.endsWith(y) ? \"True\" : \"False\", $V: {}})"
    "string_length" ->
      "let string_length = (x) => Array.from(new Intl.Segmenter().segment(x)).length"
    "list_pop" ->
      "let list_pop = (items) =>
  items.length == 0
  ? {$T: \"Error\", $V: {}}
  : {$T: \"Ok\", $V: {head: items[0], tail: items[1]}}"
    "string_to_binary" ->
      "let string_to_binary = (x) => new TextEncoder().encode(x)"
    "string_from_binary" ->
      "let string_from_binary = (x) => {
  try { return {$T: 'Ok', $V: new TextDecoder('utf-8', {fatal: true, ignoreBOM: true}).decode(x)}; }
  catch (_) { return {$T: 'Error', $V: {}}; }
}"
    "binary_from_integers" ->
      "let binary_from_integers = (items) => {
  const bytes = [];
  while (items.length) { bytes.push(items[0]); items = items[1]; }
  return new Uint8Array(bytes);
}"
    "binary_size" -> "let binary_size = (x) => x.length"
    "binary_fold" ->
      "let binary_fold = (bytes) => (acc) => (f) => {
  const loop = (start, acc) => {
    for (let i = start; i < bytes.length; i++) {
      const previous = acc;
      acc = bind(f(bytes[i]), (g) => g(previous));
      if (acc instanceof Eff) return bind(acc, (value) => loop(i + 1, value));
    }
    return acc;
  };
  return loop(0, acc);
}"
    "binary_concat" ->
      "let binary_concat = (x) => (y) => {
  const result = new Uint8Array(x.length + y.length);
  result.set(x); result.set(y, x.length);
  return result;
}"
    "binary_compare" ->
      "let binary_compare = (x) => (y) => {
  let order = x.length - y.length;
  for (let i = 0; i < Math.min(x.length, y.length); i++) {
    if (x[i] !== y[i]) { order = x[i] - y[i]; break; }
  }
  return {$T: order < 0 ? 'Lt' : order > 0 ? 'Gt' : 'Eq', $V: {}};
}"
    "list_fold" ->
      "let list_fold = (items) => (acc) => (f) => {
  while (items.length != 0) {
    const item = items[0];
    items = items[1];
    const previous = acc;
    acc = bind(f(item), (g) => g(previous));
    if (acc instanceof Eff) {
      const rest = items;
      return bind(acc, (value) => list_fold(rest)(value)(f));
    }
  }
  return acc
}"
    _ -> ""
  }
}
