// A host with one function per arity the reference runtime can marshal, 1 through 4.
// Its declaration lives beside it, in ladder.eygffi.json.
export function one(a) {
  return a;
}

export function two(a, b) {
  return a + b;
}

export function three(a, b, c) {
  return a + b + c;
}

export function four(a, b, c, d) {
  return a + b + c + d;
}
