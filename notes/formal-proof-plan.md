---
name: formal-proof-plan
description: Plan for machine-checking the metatheory of notes/metatheory-class-dictionaries.md in Lean 4 — the candidate provers compared with facts measured on this host, the chosen tool and why, the inductive encoding of EYG types/rows/scope/terms, the sequent relations, the theorem list with the exact Lean statement for each, the faithfulness discipline (no sorry, no axiom, no native_decide, one Gleam citation per definition), and the gate to run once the user installs a toolchain. Nothing is installed and nothing is proved in this round.
date: 2026-11-22
---

# What this note is, and is not

A **plan**, committed on `modula` at HEAD `6e6baed`. It names the prover to use,
records what is actually knowable about getting that prover onto this machine, and
writes the encoding and the theorem statements down precisely enough that a later
round can type them. **No prover is installed and no theorem is checked in this
round**: the user installs the toolchain system-wide after this research is read,
and only then does the implementation round run the gate at the bottom.

Every tool fact below was produced by a command that was run on this host on
2026-11-22 and is quoted with its result. Facts that were *not* established
(glibc compatibility of a binary that was never executed) are labelled
**unverified** and are never phrased as claims. Re-run the commands in
"Re-checking this note" before quoting it; they are cheap and they are the
reason the note can go stale honestly.

This note is the second half of the pair: the *rules* are in
`notes/metatheory-class-dictionaries.md` and the *implementation* is
`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`.
The three must not drift; see "Faithfulness discipline".

# The decision

**Lean 4**, mirroring the Gleam code as executable inductive definitions, plus the
inductive sequent relations of the metatheory note, plus an equivalence theorem
between the two. Chosen over Rocq, Agda and Isabelle/HOL for the reasons in
"Candidate provers", and chosen over a model checker (Alloy, Spin, mdp, a bounded
SAT/SMT search) for the reason in "Not a model checker".

It is a **conservative** choice in one respect that matters: a Lean mirror of
`instantiate`/`unify`/`candidates`/`solve` must be written so that Lean's totality
checker accepts it, which forces a termination argument for `unify` that the Gleam
code never had to give. That is a *benefit* (the only place the "inherited" half of
the termination theorem lives) and one **obligation** (the mirror must be shown to
agree with the Gleam function on every input the Gleam function terminates on —
"Faithfulness obligations", obligation 3).

# Candidate provers: measured facts, 2026-11-22

Host fingerprint, so a reader can tell whether these results still apply:
`uname -srm` -> `Linux 7.2.15-300.fc45.x86_64 x86_64`; `cat /etc/fedora-release` ->
`Fedora release 45 (Forty Five)`; `ldd --version | head -1` -> `ldd (GNU libc) 2.44`;
`nproc` -> `16`; `df -h /home` -> `315G` free (re-measured 2026-11-23; it was `319G` when the
rest of the table was measured, on 2026-11-22). Disk and memory are not a constraint
on any candidate.

Nothing was installed by any command below: `command -v`, `curl`, `dnf -q list
available`, `dnf -q info`, `opam show`/`opam list` are all read-only queries.

| Candidate | Command run | Measured result |
| --- | --- | --- |
| Lean 4 (`lean`, `lake`) | `command -v lean lake elan coq coqc rocq rocqtop agda isabelle alloy mdp spin z3 cvc5` | every name **empty** (all missing on the host) |
| Lean package index | `curl -sS -o /dev/null -w '%{http_code}' -L https://packages.lean-lang.org` | `000`, and `curl` says `Could not resolve host`; `getent hosts packages.lean-lang.org` -> **no A record** (the name does not resolve at all from this host, so `lake update`/`leanpool`-style installers that use it are out) |
| Lean website | `curl -sS -o /dev/null -w '%{http_code}' -L https://lean-lang.org` | `200` |
| Lean release artefacts | `curl -sS https://api.github.com/repos/leanprover/lean4/releases/latest` | tag `v4.36.0`, asset **`lean-4.36.0-linux.tar.zst`** present; `curl -sSIL` of that URL follows to `release-assets.githubusercontent.com` with `content-length: 607649028` (≈580 MB) |
| Lean pre-release matching mathlib | `curl -sS https://api.github.com/repos/leanprover/lean4/releases?per_page=5` | tag `v4.37.0-rc1` with `prerelease: true`, asset **`lean-4.37.0-rc1-linux.tar.zst`** present; `v4.36.0` is the latest non-prerelease |
| Lean tarball payload | `curl -sS -r 0-3` of the signed release URL (64 bytes at offset 0 for the header probe) | `206`, first four bytes `28 b5 2f fd` = **zstd magic** — the artefact really is a zstd stream, and this host has `/usr/bin/zstd`, `/usr/bin/unzstd`, GNU `tar 1.35` (`--zstd` supported) |
| `elan` (toolchain manager) | `curl -sS https://api.github.com/repos/leanprover/elan/releases/latest` | tag `v4.4.0`, asset **`elan-x86_64-unknown-linux-gnu.tar.gz`**; `curl -sSIL` gives `content-length: 5341840` (≈5.1 MB); `curl -sS -o /dev/null -w '%{http_code} %{size_download}' https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh` -> `200 9823` |
| Lean via GHCR | `curl -sS -i 'https://ghcr.io/token?scope=repository:leanprover/lean4:pull'` | `HTTP/2 403`, body `{"errors":[{"code":"DENIED","message":"requested access to the resource is denied"}]}`; token length 0; `ghcr.io/v2/leanprover/lean4/tags/list` -> `401 UNAUTHORIZED`. An unauthenticated `podman pull ghcr.io/leanprover/lean4:stable` also failed with 403. **GHCR is not a route to Lean here.** (`registry-1.docker.io/v2/` -> `401`, i.e. registries are reachable in general; the Lean packages are the part that is denied.) |
| Rocq / Coq | `dnf -q list available 'coq*' rocq*` | **available in the Fedora 45 repos**: `rocq 9.3.0-2.fc45`, `rocq-core`, `rocq-stdlib 9.2.0`, `rocq-rocqide`, `coq-core-compat 9.3.0`; `dnf -q info rocq` -> `Name: rocq Version: 9.3.0 Repository: fedora`. Also `dnf -q list available 'why3*'` -> `why3 1.8.2-15.fc45` |
| Rocq via opam | `opam list -A 'rocq*'` (opam `2.6.1`, switch `ocaml-base-compiler.5.5.1`) | `rocq-core`, `rocq-devtools`, `rocq-native`, `rocq-prover` listed as not installed |
| Agda | `dnf -q list available 'ghc-agda*' 'agda*'` | **available**: `ghc-Agda 2.8.0-60.fc45`, `Agda`, `Agda-stdlib 2.3-5`. No `ghc` on the host (`command -v ghc` -> MISSING), so the standalone `.tar.bz2` route rather than ghc-based deps |
| Isabelle/HOL | `dnf -q list available 'isabelle*'` | **nothing** (no Isabelle in the Fedora repos, in any version). `command -v java` -> `/usr/bin/java` (`openjdk 25.0.4.1`), so the `Isabelle2025-2_linux-x86_64.tar.gz` route is not blocked by Java |
| Isabelle download mirror | `curl -sSIL https://isabelle.in.tum.de/dist/Isabelle2025-2_linux-x86_64.tar.gz` | `HTTP/2 301`, `location: http://dists.isabelle.cit.tum.de/dist/…?token=Isabelle`; the redirect target then **timed out twice at 30 s** (`curl: (28)`), and `https://isabelle.in.tum.de/release.html` -> `404`. Reachability of the actual artefact is **not established from this host** |
| SMT / model checkers | `dnf -q list available 'z3*' 'cvc5*'`, `command -v z3 cvc5 spin alloy mdp` | `z3 5.3.2-1.fc45`, `cvc5 1.4.2-1.fc45` installable from the repos; none installed; `spin`, `alloy`, `mdp` absent and `command -v` gives nothing for them |
| mathlib4 pin | `curl -sSL https://raw.githubusercontent.com/leanprover-community/mathlib4/master/lean-toolchain` | `leanprover/lean4:v4.37.0-rc1` (i.e. the mathlib toolchain line is ahead of the `v4.36.0` non-prerelease). **The plan does not need mathlib** — the theorem list uses inductive types, `List` and `Nat` facts only — so this pin only matters if a later round decides to import it |

## Lean 4, chosen — and the two things that remain unverified

The artefact exists, is the right architecture (`linux`, `x86_64`), is a zstd
stream this host's `tar` can unpack, and the index of packages that the usual
installer flow uses is unreachable. So the install path the implementation round
will follow is the **plain release tarball**, not `elan`/`lake update`:

```sh
# planned, NOT run in this round
curl -sSL -o /tmp/lean-4.36.0-linux.tar.zst \
  https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst
mkdir -p ~/lib/lean4 && tar --zstd -xf /tmp/lean-4.36.0-linux.tar.zst -C ~/lib/lean4
# the tarball unpacks to bin/ lib/ … ; the user exports it system-wide
```

**Unverified, and it must stay unverified until someone runs it:** that the
`v4.36.0` linux binary starts under this host's `glibc 2.44`. The binary ships
dynamically linked; nothing here was executed, so no claim of compatibility is
made. `dnf` offers no Lean package to fall back to, so if the binary does not
start, the honest outcome is a measured failure recorded in this note, not a
weaker check (see "Failure protocol").

Why Lean over the others, given the table:

- **Rocq/Coq 9.3.0 is the runner-up and is genuinely installable here** (`dnf`
  has it). It loses on ergonomics for this specific shape of proof: the pass is a
  *function on a store* (`Dict Int Binding`) with an inductive sequent relation to
  relate it to. In Lean that is one `def` per Gleam function plus `inductive` rules
  plus an `iff` theorem, with structural recursion, `deriving DecidableEq`, and
  `omega`/`simp` for the index arithmetic. In Rocq the same shape needs explicit
  `{bool}` decidability instances, `Program Fixpoint`/`Function` for the store-threading,
  and `Index.nat_arith`/`lia`. Nothing in the metatheory needs Coq features Lean lacks
  (no universe-polymorphism, no setoid rewriting, no large library).
- **Agda 2.8.0 is also installable** and is the closest second in *expressiveness*
  (indexed kinds, `Setoid`, hole-plagued development). It loses because Agda type-
  checks definitions but proves nothing about them by itself — the theorem half of
  this job would still be done in Agda's equality, without Lean's `#print axioms`
  discipline for tracking which assumptions slipped in, and without a `lake build`
  equivalent that a CI script can call for a whole directory.
- **Isabelle/HOL is out on reachability, not on design**: `dnf` has nothing, and the
  distro mirror's redirect target timed out twice from this host. Its design
  (a `fun` mirror + `value_of` equations + `auto`/`smt` automation) would be the
  *least* faithful choice here: HOL is a classical logic with total-function
  convenience that lets a definition silently become a different function than the
  Gleam one, which is the failure mode this note is written to prevent.
- `z3`/`cvc5` are installable but are not proof assistants; see "Not a model checker".

## Not a model checker

A bounded counter-example search (Alloy, Spin, mdp, `z3`/`cvc5` under a bound)
cannot establish any of the seven theorems:

- The theorems are **∀ over arbitrarily large programs, scopes, and class tables**
  (theorem 4 quantifies over every scope and head; theorem 3 over every pick list).
  A bound of *k* nodes proves nothing about *k+1*.
- The claims are about **equality of outputs** (determinism) and about **absence**
  of a bad outcome (`elaborate` never returns `Error []`, `candidates` never has
  length > 1). Model checkers are the natural tool for the *opposite* — finding a
  witness — and witness-finding is genuinely useful here only as a supplement
  (see "Supplementary, not a substitute"): a `z3`- or EYG-randomised search for a
  scope where `candidates` returns two entries is a bug detector, never a proof,
  and would be reported as such.
- There is no finite-state abstraction that keeps the argument honest: rows are
  unbounded, labels are unbounded strings, and the store grows with the program.
  Abstracting them is where the unsoundness would come from.

# The encoding

Files, once the user has installed a toolchain and the implementation round runs
(this round creates none of them):

```
notes/proofs/modula-class-elaboration/
  Syntax.lean       # inductive mirrors of the IR, types, rows, scope, class table
  Pass.lean         # the executable mirror of elaborate.gleam, one def per Gleam fn
  Rules.lean        # the inductive sequent relations (WellFormed, Pin, Index,
                    #                  Specificity, Select, Fits, Elab)
  Theorems.lean     # theorems 0-7, each with #print axioms under it
  Guide.lean        # the two guide programs as literals, proved by rfl
  lakefile.lean, lean-toolchain
```

`lean-toolchain` pins whichever toolchain was actually installed (`v4.36.0` if the
plan above is followed), so the artefact in the table is the artefact the build used.
`spec/`, `packages/`, and `eyg_packages` stay untouched by these files.

**Every Lean block in this note is draft syntax written to be type-checked in the
implementation round.** It has not been checked by anything: no prover exists on
this host (see the table above). Its job is to fix the statements and the naming,
so a round-2 failure is a failed *theorem*, not a re-decided design. Where a block
uses a helper (`shape`, `newLabels`, `references_of`, `size`, `Set.biUnion`), that
helper is a `def` in `Syntax.lean` with its own Gleam citation, not a magic function.

## Mirror conventions, applied to every definition

Two rules that decide every design choice below, so the round does not have to
re-decide them:

1. **One Lean definition per Gleam function, same name, same argument order**, with
   a doc comment naming the file and function. `case` maps to `match`; Gleam's
   `Result` maps to `Sum Bool`-style `Either`/`Option` exactly as the Gleam type
   declares it; never collapse two Gleam functions into one Lean definition, never
   inline one, because the point of the mirror is to be diffable against the code.
2. **`Int` becomes `Nat`, and the side conditions that make it a `Nat` are stated
   as hypotheses**, not assumed. `binding.Mono = t.Type Int` indexes metas by
   non-negative integers (`binding.mono(level, …)` allocates `level`,
   `level+1`, …). The Lean mirror uses `Nat` and any theorem that relies on
   non-negativity carries `hlevel : 0 ≤ level`-shaped hypotheses only where the
   Gleam code could receive a negative `Int` from its caller. If a needed
   non-negativity fact is not implied by the callers, that is recorded as an
   obligation, not papered over.

```lean
/-- Mirrors packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam#Type
    (git blob eaa5b7b368e493b178e63fdc93bc9993828a9637 at 6e6baed). -/
inductive Ty where
  | var          : Bool -> Nat -> Ty     -- t.Var: Bool = quantified (Poly) / free meta (Mono)
  | fun_         : Ty -> Ty -> Ty -> Ty  -- t.Fun(argument, effect, return)
  | binary | integer | string | empty | never : Ty
  | list         : Ty -> Ty
  | promise      : Ty -> Ty
  | record       : Ty -> Ty              -- t.Record row; Row is not a separate type in Gleam
  | union        : Ty -> Ty
  | rowExtend    : String -> Ty -> Ty -> Ty
  | effectExtend : String -> Ty -> Ty -> Ty
deriving DecidableEq, Repr
```

The `Bool` in `var` is the exact thing the Gleam code branches on:
`src/eyg/analysis/type_/binding.gleam#do_inst` sends `t.Var (True, i)` to a fresh
meta (sharing through `subs`) and `t.Var (False, i)` to `t.Var i`, and
`class_/elaborate.gleam#instantiate` ignores the flag and tests `index == parameter`.
Both branches are mirrored, unmerged.

```lean
/-- Mirrors class_/canonical.gleam#Head (blob 1b9545d1…) -/
inductive Head where
  | integer | string | binary | list | fun_ | promise | open
  | record : List String -> Head
  | union  : List String -> Head

/-- Mirrors class_/canonical.gleam#Class: label, the class parameter's index,
    the dictionary polytype. -/
structure Class where
  label     : String
  parameter : Nat
  dictionary : Ty

/-- Mirrors elaborate.gleam#Meta: #(Result Nil error.Reason, binding.Mono,
    binding.Mono, List #(String, binding.Poly)). The base inference's
    `error.Reason` is NOT re-implemented: it enters the mirror as the
    opaque index `Reason`, whose only used property is equality (the pass
    matches on `error.MissingVariable name` in `hole`). Any theorem that
    would need to look inside a Reason is out of scope (see "Out of scope"). -/
structure Meta where
  outcome : Result Reason
  type    : Ty
  effect  : Ty
  scope   : List (String × Ty)      -- innermost first, as contextual.gleam builds it

/-- ir/tree.gleam#Node and #Expression (blob 1fb9a7ad…): the mirror lists the
    constructors the pass can meet and states which it never inspects. -/
inductive Expr where
  | variable : String -> Expr
  | lambda   : String -> Node -> Expr
  | apply    : Node -> Node -> Expr
  | let_     : String -> Node -> Node -> Expr
  | select   : String -> Expr
  | reference : Ref -> Expr
  | …
where Node := Expr × Meta
```

`Ref` mirrors `ir/tree.gleam#Reference`, because `Origin.Published` and `scheme_of`
branch on it (`ir.Content cid`, `ir.Pinned release`, and a catch-all that reports
`MissingReference`). Cid is mirrored as an opaque type with `DecidableEq` — the
pass only uses `dict.get references cid`, never the base-32 text — and
`packages/gleam_cli/src/eyg/cli/elaborate.gleam` (blob `14a87143…`) is what fixes
which `Reference` forms the CLI can actually build.

Store and scope:

```lean
/-- class_/binding.gleam#Binding + Dict Int Binding. `get`/`insert` mirror the
    gleam/dict operations the pass uses; key order in a Gleam Dict is not
    observable by any rule here, so the list mirror is faithful for those two
    operations, which is the property stated in theorem 0's hypothesis. -/
def Store := List (Nat × Binding)

/-- elaborate.gleam#Scope lookup: `list.find scope (·.0 == name)`, i.e. the
    FIRST match = innermost binding. canonical.gleam#resolve was fixed to the
    same order on 2026-11-22; both are mirrored from that state. -/
def scopeGet : Store → List (String × Ty) → String → Option Ty
```

## The pass, mirrored

One `def` per function in `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`
(blob `a8ba8c6d0e210181cd7ae28eb276af7ed10dab6f`), names kept verbatim:

| Lean definition | Gleam |
| --- | --- |
| `wellFormed : Class → Option IllFormedProblem` | `elaborate.well_formed` (plus `occurs_in`, `occurs_in_row`, `row_tail_indices`, `tails_in_row` — four defs, not one) |
| `instantiate : Ty → Nat → Ty → Nat → Store → Ty × Store` | `elaborate.instantiate` (the class-parameter one, **not** `binding.instantiate`; the two are different fns and both get a def) |
| `hole : Node → List Class → Option (Class × Ty × Scope)` | `elaborate.hole` |
| `choose : … → Sum Store×Selection (Failure)` | `elaborate.choose` |
| `fits`, `schemeOf` | `elaborate.fits`, `elaborate.scheme_of` (`scheme_of` keeps its three `Reference` branches and its catch-all) |
| `candidates : String → String → Scope → List External → List Candidate` | `elaborate.candidates`, with `unique`, `wanted`, the `exact`/`class_any` pair, the `taken` filter that drops a published entry whose name a program already has, and the final `Specificity` filter — each a separate line, so the coherence proof reads the code |
| `headName`, `rowSuffix`, `join`, `instanceName` | `elaborate.head_name`, `row_suffix`, `join`, `instance_name` (this is where theorem 7's non-injectivity is stated) |
| `nodes : Node → List Node`, `rewrite : Expr → List Pick → Nat → Expr × Nat` | `elaborate.nodes`, `rewrite` (positions matter: `rewrite` is indexed by pre-order position and `nodes` fixes that order) |
| `solve : List Hole → Store → (Store × List Pick × List Failure)` | `elaborate.solve` — the *store threaded only on success, restored on failure* branch is the hypothesis theorem 3 and theorem 1's "later hole sees the store it would have seen" both depend on |
| `elaborate` | `elaborate.elaborate`, taking the base pass as an explicit argument (see "Base system") |

`Failure` (blob `a8ba8c6d…`) is mirrored as an inductive with all eight cases —
`Missing`, `Ambiguous`, `Undetermined`, `ClassMismatch`, `NotAMember`,
`ClassIllFormed`, `Unresolved`, `Malformed` — even for the cases the pass can no
longer emit, because theorem 1 and theorem 4 quantify over the type, and "cannot
be emitted" is then a theorem, not a comment.

## Base system, honestly

The base inference (`eyg/analysis/inference/levels_j/contextual`, `j.check_with_references`,
`j.all_errors`) is **not** re-implemented in this development — it is not proved
anywhere in the repository either, and re-implementing it is a different, larger
project. The Lean mirror therefore takes the base pass as **data**:

```lean
/-- The first inference pass, as far as `elaborate` uses it: an annotated tree
    whose shape matches the source tree, plus the store. Not an axiom: a
    function argument. Every theorem about `elaborate` carries the hypothesis
    this argument satisfies. -/
structure FirstPass where
  annotated : List Node
  original  : List Node
  bindings  : Store
```

```lean
/-- The second inference pass, as far as `elaborate` uses it: `j.all_errors
    second == []` on the rewritten tree. Data, not an axiom: an argument. -/
structure Check where
  errorsOf : Expr -> Bool
```

so `elaborate classes src refs exts first chk` is a total Lean function, and
"the base pass produces such a pair" is a hypothesis of the theorems that need one,
which is exactly the conditional the metatheory note already states
("Everything above is conditional on them"). `strict_zip`'s failure branch is
mirrored as `Malformed` and kept, so totality does not quietly depend on the
hypothesis.

## The sequent relations

The rules in `notes/metatheory-class-dictionaries.md` become inductively generated
predicates, one per rule name, with the same names, so the two files read side by
side:

```lean
inductive WellFormed : Class -> Prop      -- (WellFormed): record row, parameter
                                          --  occurs, parameter is not a row tail
inductive Pin   : Scope -> Store -> Class -> Ty -> Store -> Ty -> Prop
                                          -- (Pin) / ClassMismatch on failure:
                                          --  instantiate + unify + resolve(parameter)
inductive Index : Scope -> String -> String -> List Candidate -> Prop
                                          -- (Index) + (Specificity): wanted =
                                          --  [c_h, c_any], de-dup, scope order,
                                          --  published entries suppressed under a
                                          --  name already in scope, exact hides blanket
inductive Select : List Class -> Scope -> Store -> String -> String -> Candidate -> Prop
                                          -- (Select): candidates = [only], fits only
inductive Fits  : Candidate -> Ty -> Scope -> Store -> Prop
                                          -- (Fits): schemeOf + instantiate + unify;
                                          --  the reporting half is the companion
                                          --  `def fits_reason : … -> Option Reason`
inductive Elab  : List Class -> Check -> Expr -> Expr -> List Selection -> Prop
                                          -- (Elab): holes in pre-order, solve,
                                          --  rewrite, and the SECOND pass has no errors
```

Deliberately **not** inductivized: `(Var)`, `(Hole)`, `(Let)` — the base rules. They
appear only as hypotheses. That keeps the development from accidentally becoming a
second, unverified definition of the base language.

# The theorem list, with the exact Lean statement of each

`Res` below is one `def`, so every statement has the same shape as Gleam's
`Result`: `def Res (a : Type) := a + List Failure`, `Sum.inl` = `Ok`,
`Sum.inr` = `Error`. `chk : Check` is the second inference pass as data
(`structure Check where errorsOf : Expr -> Bool`, mirroring
`j.all_errors second == []` in `elaborate.elaborate`'s last case), and `first :
FirstPass` is the first pass as data — both are arguments, never `axiom`s or
`variable`s, which is what keeps the base system conditional rather than assumed.

**Theorem 0 — the mirror is the rules** (non-vacuity; without it the other seven
can be theorems about a function that is not the sequent system).

```lean
theorem candidates_already_unique (c h : String) (scope : Scope) (exts : List External) :
    unique (candidates c h scope exts) = candidates c h scope exts

theorem choose_iff_select (classes : List Class) (c : Class) (ty : Ty) (scope : Scope)
    (level : Nat) (store : Store) (refs : RefTypes) (exts : List External)
    (store' : Store) (sel : Selection) :
    choose c ty scope level store refs exts = Sum.inl (store', sel) ↔
      ∃ h, Select classes scope store' c.label h sel.instance

theorem elab_iff (classes : List Class) (src : Expr) (refs : RefTypes) (exts : List External)
    (first : FirstPass) (chk : Check) (src' : Expr) (picks : List Selection) :
    elaborate classes src refs exts first chk = Sum.inl (src', picks) ↔
      Elab classes chk src src' picks
```

**Theorem 1 — Progress (the pass is total, it never gets stuck).**

```lean
def reported_or_rewritten : Res a -> Bool := fun
  | Sum.inl _    => true
  | Sum.inr f    => f != []

theorem progress (classes : List Class) (src : Expr) (refs : RefTypes) (exts : List External)
    (first : FirstPass) (chk : Check) :
    reported_or_rewritten (elaborate classes src refs exts first chk) = true
```

The point of the statement is the `Sum.inr []` clause: the pass never reports
nothing. The per-hole strengthening is separate, and mirrors `solve`'s store
restoration:

```lean
theorem one_report_per_hole (holes : List Hole) (store : Store) :
    (solve holes store).sndreports.length =
      (List.filter (fun hole => (choose_one hole).isError) holes).length
theorem failing_hole_leaves_the_store_alone (holes : List Hole) (store : Store) :
    -- a hole that fails contributes no bindings beyond `store`
    store_of (solve holes store) = store_of (solve (successful holes) store)
```

**Theorem 2 — Preservation (elaboration does not break the type).**

```lean
theorem preservation (classes : List Class) (chk : Check) (src src' : Expr)
    (picks : List Selection) :
    Elab classes chk src src' picks -> chk.errorsOf src' = false
```

That is the honest restatement of `(Elab)`'s last premise — the metatheory note
says so ("the rule is defined as elaborate-then-check"). The non-vacuous half is
the `fits` replay, and it is a real theorem about the model:

```lean
theorem fits_replays (cand : Candidate) (row : Ty) (scope : Scope) (store : Store)
    (refs : RefTypes) (level : Nat) :
    fits cand row scope level store refs = Sum.inl () ->
      unify row (instantiate_poly (scheme_of cand scope refs) level store) != Sum.inr ()
```

**Theorem 3 — Determinism (selection is a function).**

The functional version is `rfl` and is written anyway, because the mirror being a
`def` is itself part of the claim:

```lean
theorem elaborate_deterministic (classes : List Class) (src : Expr) (refs : RefTypes)
    (exts : List External) (first : FirstPass) (chk : Check)
    (r r' : Res (Expr × List Selection)) :
    elaborate classes src refs exts first chk = r ->
    elaborate classes src refs exts first chk = r' -> r = r'

theorem elaborate_rel_deterministic (classes : List Class) (chk : Check) (src : Expr)
    (src₁ src₂ : Expr) (picks₁ picks₂ : List Selection) :
    Elab classes chk src src₁ picks₁ ->
    Elab classes chk src src₂ picks₂ -> src₁ = src₂ ∧ picks₁ = picks₂
```

and its two ingredients — the hole list is a function of `(src, classes)`, and
`solve` is a fold that threads the store only on success:

```lean
theorem holes_are_positional (classes : List Class) (src : Expr) :
    holes src classes = List.Psorted.preorder_positions src classes   -- def'd from `nodes`
theorem solve_functional (holes : List Hole) (store : Store) (store' : Store) :
    solve holes store = Sum.inl (store', picks) ->
    solve holes store = Sum.inl (store', picks') -> picks = picks'
```

and the class-table monotonicity corollary:

```lean
theorem class_table_irrelevant (classes classes' : List Class) (src : Expr) :
    (∀ c ∈ classes \ classes', ¬ is_hole_for src c) ->
    elaborate classes src = elaborate classes' src
```

**Theorem 4 — Coherence (at most one dictionary per (class, head) in a scope).**

```lean
theorem two_labels (c h : String) (scope : Scope) (exts : List External)
    (m : Candidate) :
    m ∈ candidates c h scope exts ->
      m.name = instance_name_str c h || m.name = c ++ "_any"

theorem coherence_of_scope (c h : String) (scope : Scope) :
    (candidates c h scope []).length <= 1

theorem ambiguity_needs_two_published (c h : String) (scope : Scope) (exts : List External)
    (n : Nat) :
    (candidates c h scope exts).length = n ->
      n <= 1 ||
      ∃ e₁ e₂, e₁ ∈ exts && e₂ ∈ exts && e₁.name = e₂.name && e₁.reference != e₂.reference
```

`ambiguity_needs_two_published` is the honest form of "the only reachable
`Ambiguous` path is a published table that contradicts itself": the third disjunct
names two entries under one name in the caller's table, and no selection rule here
picks between them. It also states why `Ambiguous` stays in `Failure` and in
`error.AmbiguousDictionary`.

**Theorem 5 — Hygiene (no capture, no invented names).**

```lean
theorem rewrite_shape (src : Expr) (picks : List Pick) :
    shape (rewrite src picks 0).1 = shape src

theorem rewrite_new_labels (src : Expr) (classes : List Class) (picks : List Pick) :
    Set.subset (newLabels (rewrite src picks 0).1 src)
      (Set.biUnion (List.map (fun (_, (_, _, scope)) => labels_of_scope scope) (holes src classes)))

theorem rewrite_no_new_reference (src : Expr) (picks : List Pick) :
    references_of (rewrite src picks 0).1 = references_of src

theorem no_gensym (src : Expr) (picks : List Pick) :
    fresh_labels (rewrite src picks 0) = []
```

`rewrite_new_labels` is the statement that keeps the extension out of hygiene
machinery: every name the pass introduces is a label the program already wrote at
that node's scope, and `rewrite_no_new_reference` is the task-6 half — the
`Reference` in the rewritten tree is the one the caller was given, so no name from
the published module becomes free.

**Theorem 6 — Termination**, stated with fuel so totality is a theorem and not
only a compiler verdict:

```lean
theorem solve_needs_no_fuel (holes : List Hole) (store : Store) :
    solve holes store = solve_fuel holes.length holes store

theorem unify_needs_no_fuel (t u : Ty) (store : Store) (fuel : Nat) :
    unify t u store = unify_fuel (size t + size u + 1) t u store

theorem rewrite_needs_no_fuel (src : Expr) (picks : List Pick) (fuel : Nat) :
    fuel >= (nodes src).length -> rewrite_fuel fuel src picks 0 = rewrite src picks 0
```

`unify_needs_no_fuel` is the one theorem here whose Gleam counterpart the code does
**not** already guarantee (`unify` is structurally recursive on *shapes*, and the
store grows); in Lean it is proved on the measure `size : Ty -> Nat`, and it is
faithfulness obligation 3 — see "Faithfulness obligations".

**Theorem 7 — The naming convention is an index, not a test.**

```lean
theorem instance_name_not_injective :
    instance_name_str "showable" (Head.record ["x", "y"]) =
      instance_name_str "showable" (Head.record ["x_y"])

theorem selection_uses_fits_not_names (classes : List Class) (c h : String)
    (cand : Candidate) (scope : Scope) (store : Store) :
    Select classes scope store c h cand ->
      fits cand (row_at c classes) scope store = Sum.inl ()
```

The general statement in the metatheory note ("selection either names a binding
whose instantiation is a value of the class row at the type in use, or reports") is
`selection_uses_fits_not_names` read against `choose`'s `Error (NotAMember …)`
branch.


## Guide programs, as checked literals

`Guide.lean` holds the two programs from `guides/class-dictionaries.md` as IR literals
plus the
class table as data (the same shape the CLI's JSON table decodes into), and proves
their selection by `rfl`. These are cheap, and they are the one place the
development touches a *literal* rather than a quantified variable, so a mismatch
between the guide's prose and the encoding shows up as a red `rfl` rather than as a
wrong paragraph. The Gleam-side companion already exists —
`the_guide_programs_select_as_documented_test` — and the two must agree.

# Faithfulness discipline

The user set this verbatim, and it is the whole contract for the implementation round:

> "No `sorry`, no `axiom`, no `native_decide`; every Lean definition carries a
> source citation to the Gleam file/function it mirrors, and the note links the two
> ways; if the toolchain cannot be installed, stop and report rather than substitute
> a weaker check."

Concretely:

- **No `sorry`**, including inside a `have` or a `let`, including commented-out ones
  that a reviewer would call "temporarily". A blocked sub-proof is a `theorem …`
  that fails to build, not a placeholder.
- **No `axiom`, no `variable`.** Everything the theorems depend on is either a
  definition or an explicit hypothesis in the statement. The base system's
  progress/preservation, `error.Reason`'s internals and Cid equality all come in as
  **arguments**, which is why `FirstPass` and `Reason` are structures/indices rather
  than opaque constants. `#print axioms` under every theorem must print `No axioms`
  (or an explicitly listed, explicitly justified axiom set, which the plan does not
  currently need).
- **No `native_decide`, no `decide` on non-closed literals, no `simp` with an
  unregistered decision procedure** for anything except the `Guide.lean` literals
  (`rfl`/`decide` on closed ground terms). Decision procedures on open goals are
  where an unsound mirror hides.
- **Every `def`/`structure`/`inductive` carries a doc comment naming the Gleam file
  and function**, and the file's blob sha as of the commit the mirror was written
  against, so drift is detectable: `git ls-tree HEAD -- <path>` prints the sha the
  citation claims. Recorded for this round:
  `class_/canonical.gleam 1b9545d1cd4a42711c610c3006972cb277646635`,
  `class_/elaborate.gleam a8ba8c6d0e210181cd7ae28eb276af7ed10dab6f`,
  `type_/binding.gleam 98d9737600511314a069eda363a46943b431ea95`,
  `type_/isomorphic.gleam eaa5b7b368e493b178e63fdc93bc9993828a9637`,
  `packages/gleam_ir/src/eyg/ir/tree.gleam 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5`,
  `packages/gleam_cli/src/eyg/cli/elaborate.gleam 14a87143f3b90965cb86aaa870f5093b80e5a352`,
  `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813`.
- **Two-way links.** Lean → Gleam by the citation comments; Gleam → Lean by adding,
  in the implementation round, one line to the module doc of
  `class_/elaborate.gleam` and to `notes/metatheory-class-dictionaries.md` pointing at
  `notes/proofs/modula-class-elaboration/`. Not added in this round, because this round
  does not touch the module.
- **Naming drift is a bug.** Where a Lean name differs from the Gleam name
  (`fun` → `fun_`, `let` → `let_`, `select` → `select_`, `instantiate` vs `binding.instantiate`),
  the comment says so in the same line; a name that matches a Gleam fn means the
  mirror is that fn and nothing else.

## Faithfulness obligations, i.e. what the encoding still owes

Stated up front so a later round cannot forget them, and so this note cannot be
read as claiming the mirror is faithful. The rules and the pass itself are described
in `notes/metatheory-class-dictionaries.md`.

1. **`Reason` and the base reasons are opaque.** `hole` pattern-matches
   `error.MissingVariable name`; the mirror matches an opaque `Reason` case. Any
   theorem that would need the structure of a `ClassMismatch` reason is out of
   scope until the base `error` module is mirrored.
2. **Cid is opaque with decidable equality.** The CLI names published instances by
   content id (`v1.to_string`, base-32 with a `b` prefix); the mirror never relies on
   that text, only on `dict.get references cid`. A theorem about the *printed* table
   is a CLI theorem, in `packages/gleam_cli`, not here.
3. **`unify` is a re-implementation.** The Lean `unify` must be proven to agree with
   `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam#unify` (blob
   `3c7ad97b8a98471e4c0af23e80fb9b15f34dc813`) on every input where the Gleam one
   terminates; nothing here proves that yet, so theorem 6 is a theorem about the
   model, and saying more than that would be false. This is the one obligation the
   base-system assumption hides.
4. **`Store` as a list mirrors `gleam/dict` only through `get`/`insert`.** Theorem 0's
   hypothesis is that property; if a future pass reads dict ordering, the mirror breaks
   silently. (Today it does not: nothing here iterates a store.)
5. **`level`/`Int` → `Nat`.** See "Mirror conventions" rule 2.

# The gate the implementation round runs

Once the user has installed the toolchain system-wide, the gate is a *hard* one: it
fails loudly rather than falling back. Nothing in this round runs it.

```sh
cd notes/proofs/modula-class-elaboration
lake build                                   # exit 0 required, warnings are errors
# every theorem's axiom set must be empty
grep -n 'print axioms' Theorems.lean | wc -l   # must equal the number of `theorem`s
# no placeholders, no opaque declarations, no kernel-trusting decision procs
grep -nE '(^|[^[:alnum:]_])(sorry|axiom|variable|native_decide|trust)[^[:alnum:]_]' \
  *.lean                                     # must print NOTHING
grep -nE '^[[:space:]]*--[^-].*TODO' Theorems.lean   # must print NOTHING
lean --version                               # recorded next to the artefact facts above
```

`#print axioms` output is checked from the build log by counting the empty-axiom
marker Lean prints for each theorem (the wording of that marker is confirmed the
once the toolchain runs; the count is what the gate compares against the
`theorem` count, which is written in `Theorems.lean`'s header comment so a dropped
theorem cannot make the numbers agree again). If a theorem is legitimately
conditional, its hypotheses are visible in its statement and its axiom set is still
empty — an assumption that slipped in as an `axiom` or `variable` would show up in
that count, which is exactly why the discipline works.

Failure protocol, verbatim from the user's rule ("stop and report rather than
substitute a weaker check"): if `lake build` cannot run, the round appends the exact
command and the exact failure to this note, adds the "Unverified" marker to every
theorem above, and **does not** restate any theorem as machine-checked. In
particular the test counts in `packages/gleam_analysis` stay the honest measure of
"what is checked today" — a green test suite is not evidence for any of the seven
theorems, and the note above says so wherever it quotes them.

Supplementary, not a substitute: a bounded search for a counterexample to theorem 4
(a scope where `candidates` returns two entries) is worth running as a bug detector,
in EYG or `z3`, and must be reported as "no counterexample found below bound *k*",
never as a theorem.

# Re-checking this note

These commands reproduce every measured fact quoted above; they install nothing. Re-run
from the `modula` HEAD on 2026-11-23: every one reproduces, the blob shas are unchanged since
`6e6baed`, and the only drift was free disk (`319G` -> `315G`), which is not decision-relevant.

```sh
# host fingerprint
uname -srm; cat /etc/fedora-release; ldd --version | head -1; nproc
command -v lean lake elan coq coqc rocq rocqtop agda isabelle z3 cvc5 spin alloy mdp ghc java zstd
getent hosts packages.lean-lang.org            # expect no output (unresolvable)
for u in https://lean-lang.org https://coq.inria.fr https://rocq-prover.org https://wiki.portal.chalmers.se/agda https://isabelle.in.tum.de https://api.github.com https://ghcr.io; do
  printf '%s %s\n' "$u" "$(curl -sS -m 25 -o /dev/null -w '%{http_code}' -L "$u")"
done
curl -sS https://api.github.com/repos/leanprover/lean4/releases/latest | grep -oE '"(tag_name|name)": *"[^"]*"'
curl -sS https://api.github.com/repos/leanprover/elan/releases/latest | grep -oE '"(tag_name|name)": *"[^"]*"'
curl -sS -i 'https://ghcr.io/token?scope=repository:leanprover/lean4:pull' | head -12
dnf -q list available 'rocq*' 'coq*' 'ghc-agda*' 'agda*' 'isabelle*' 'lean*' 'z3*' 'cvc5*' 2>&1 | head -40
curl -sSL https://raw.githubusercontent.com/leanprover-community/mathlib4/master/lean-toolchain
# the facts the table quotes that the block above does not cover
java -version 2>&1 | head -1; tar --version | head -1; ls -l /usr/bin/unzstd
dnf -q info rocq 2>&1 | head -8; dnf -q list available 'why3*' | head -3
opam list -A 'rocq*' | head -12
command -v opam; opam --version
curl -sS 'https://api.github.com/repos/leanprover/lean4/releases?per_page=5' | grep -oE '"(tag_name|prerelease)": [^,]*'
curl -sS https://api.github.com/repos/leanprover/lean4/releases/tags/v4.37.0-rc1 | grep -oE '"name": *"[^"]*linux[^"]*"'
curl -sSIL https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst | grep -iE '^(HTTP|location|content-length)' | tail -4
curl -sSL -r 0-3 https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst | xxd
curl -sSIL https://github.com/leanprover/elan/releases/download/v4.4.0/elan-x86_64-unknown-linux-gnu.tar.gz | grep -iE '^content-length' | tail -1
curl -sS -o /dev/null -w '%{http_code} %{size_download}\n' https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh
curl -sS -o /dev/null -w '%{http_code}\n' 'https://ghcr.io/v2/leanprover/lean4/tags/list'
curl -sS -o /dev/null -w '%{http_code}\n' https://registry-1.docker.io/v2/
curl -sSIL -o /dev/null -m 40 -w '%{http_code}\n' https://isabelle.in.tum.de/dist/Isabelle2025-2_linux-x86_64.tar.gz
curl -sSIL -m 40 https://isabelle.in.tum.de/dist/Isabelle2025-2_linux-x86_64.tar.gz 2>/dev/null | grep -iE '^(HTTP|location)' | head -4
curl -sS -o /dev/null -m 25 -w '%{http_code}\n' -L https://isabelle.in.tum.de/release.html
# blob shas the citations claim
git ls-tree -r HEAD | grep -E 'class_/(canonical|elaborate)\.gleam|type_/(isomorphic|binding)(/unify)?\.gleam|ir/tree\.gleam|cli/elaborate\.gleam'
```

If a command's result differs, update this note rather than the theses: the
candidate table is a dated measurement, and a change to it can change the choice of
tool (a Fedora package for Isabelle, or a working `packages.lean-lang.org`, would be
the interesting changes).
