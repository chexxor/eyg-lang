# v6 assessment: what EYG's real type system can check about extern ascriptions

Date: 2026-12-13 · Companion to `../PROPOSAL.md` §4 and
`../../.ai-work/externs-effects-ffi.md`. Conventions: **[FACT]** verified
against the local CLI/repo · **[INFERENCE]** reasoning · **[OPEN]** unresolved.

## 1. What was demonstrated

**Use-site inference checks answers — no probes needed.** **[FACT]**
(dependently verified on `eyg v0.1.0`):

- A dependency's type is fixed by how the module body *uses* it:
  `!string_append(g({}), ...)` forces `g : (Unit) -> String`;
  `!int_to_string(g({}))` forces `g : (Unit) -> Integer`.
- `eyg check` on `checks_good.eyg` (well-shaped answers) → exit 0;
  `eyg run` → `ok`.
- `eyg check` on `checks_bad_result.eyg` (answer returns Integer where
  String is fixed) → **exit 1, type mismatch**.
- `eyg check` on `checks_bad_arity.eyg` (two-parameter lambda where one
  unit parameter is fixed) → **exit 1, type mismatch**.

This is the type checker doing the work that v5's runtime probes stood in
for. With real `extern` syntax, the module body's use sites exist
automatically, so link-time answer checking comes free from existing
inference — strengthening PROPOSAL §4's claim that ascription checking
needs no new IR nodes. **[INFERENCE]**

## 2. What the current type system CANNOT check (gaps, stated explicitly)

1. **No standalone ascription syntax.** **[FACT]** EYG surface syntax has
   no type annotations/ascriptions on bindings or lambda parameters
   (`guides/syntax.md` contains no annotation syntax). The expected type
   can only be fixed *implicitly* by a use site. Consequence: an answer can
   be checked only where it is passed to something whose type is fixed;
   the extern declaration table itself — runtime data — is invisible to
   the checker. A link step cannot ask "check this answer against
   `(Unit) -> String`" directly; it needs a consumer. **[FACT]** (no
   syntax) / **[INFERENCE]** (consequence).
2. **Declaration tables are values, not types.** The v3/v5 encoding stores
   externs as records/lists; the type checker does not read them. True
   link-time checking against the table requires either (a) the use-site
   mechanism above (works today, needs the module body to exist and be
   checked), or (b) an ascription-syntax feature (toolchain change).
   **[OPEN]** which the toolchain prefers.
3. **Error-message quality.** **[FACT]** The arity-mismatch message leaks
   internal representation: `expected: (16 <..18>) -> String` (source
   offsets). Also the result-mismatch message direction can read inverted
   relative to the human expectation. Fine for a spike; a real link-time
   checker must name the extern and its ascription instead. **[INFERENCE]**
4. **Effect profiles of answers are unchecked.** An answer may perform
   effects; nothing tracks that per answer (see
   `../../.ai-work/externs-effects-ffi.md` §5.5). **[OPEN]**
5. **Higher-rank / polymorphic dependencies** were not exercised; EYG's
   inference is structural, and whether answers with polymorphic types can
   be use-site checked is untested here. **[OPEN]**

## 3. Implications for the proposal

- PROPOSAL §4 upgraded: ascription checking is demonstrated with the real
  type system (use-site inference), not just probes. The claim "no new IR
  nodes" stands; the mechanism is "fix the type at the use site, check the
  answer there."
- The minimal-change story gains a candidate Change A′: **ascription
  syntax** (`extern http : (Unit) -> String` readable by the checker),
  which would close gap 1. It remains a parser/type-checker change, still
  IR-preserving if it elaborates to existing typed nodes. **[INFERENCE]**
- Until then, the practical link-time check is: check the *module* (whose
  use sites fix the types), then check each answer against the fixed types
  at its passing site. Runnable evidence: `checks_good.eyg`,
  `checks_bad_result.eyg`, `checks_bad_arity.eyg`.

## Files

- `proposed_service.eyg` — design artifact (not runnable): extern syntax +
  use-site checking annotations.
- `checks_good.eyg` — passes `eyg check` (exit 0) and `eyg run` (`ok`).
- `checks_bad_result.eyg`, `checks_bad_arity.eyg` — rejected by `eyg check`
  (exit 1), captured in this assessment.