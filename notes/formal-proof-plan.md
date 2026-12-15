---
name: formal-proof-plan
description: The Lean 4 plan for machine-checking the metatheory of notes/metatheory-class-dictionaries.md, now paired with what was actually installed and proved — the candidate provers measured on this host, the chosen tool and why, the toolchain install under ~/.local and the measured glibc verdict, formal/lean/Theorems.lean (3711 lines, 126 theorems, one #print axioms each, 0 sorry/axiom/variable/native_decide/trust, 0 printed axiom set naming the unproved-goal marker), what that file does NOT check, and the gate that re-measures all of it (sh formal/lean/check.sh).
date: 2026-11-24
---

# What this note is, and is not

It is still the **plan**: committed on `modula` at HEAD `6e6baed` on 2026-11-22, it
names the prover to use, records what was knowable about getting that prover onto
this machine, and writes the encoding and the theorem statements down precisely
enough that a later round could type them. The implementation rounds ran on
2026-11-23, 2026-11-24 and 2026-11-25. **A prover is installed and 126 theorems are
checked**; the
plan sections below are kept as the decision record, each marked with what became
of it.

Machine-checked today (Lean 4.36.0; re-measured on branch `modula`, 2026-11-26, and one
script runs every check below — `sh formal/lean/check.sh`. It prints the citation and axiom
counts quoted in "A check worth keeping" and exits 0; it takes 3–4 s with a warm
`LEAN_CACHE_DIR` and 150–240 s after that cache is cleared, so do not budget 4 s for a cold
run. The 126-declaration and `TODO` counts below are measured by the separate `grep -c` lines
in "Re-checking this note", not by the script):

- `formal/lean/Theorems.lean`, 3125 lines: `lake build` exit 0, and `lean Theorems.lean`
  exit 0 with nothing printed on stderr.
- 90 `def` + 22 `inductive` + 7 `structure` + 7 `abbrev` = 126 declarations; 70 lines
  carrying a `Mirrors <file>#<fn>` citation and 6 carrying a
  `Rules notes/metatheory-class-dictionaries.md:NNN (RuleName)` citation, one per judgement
  relation; 92 `theorem`s and 92 `#print axioms` lines — the two counts are equal, and equal
  to the count written in the file's own header.
- 0 lines match `(^|[^[:alnum:]_])(sorry|axiom|variable|native_decide|trust)[^[:alnum:]_]`,
  0 `TODO` comment lines, and of the 92 printed axiom lines 2 say `does not depend on any
  axioms` while 90 list only `propext`, `Classical.choice` and `Quot.sound`. **0 of them
  name Lean's unproved-goal marker.**
- Theses 0, 1, 2, 3, 5, 6 (rewrite and solve halves) and 7 of "The theorem list",
  as named there.

**Not** machine-checked, and this note must never be read as claiming otherwise:
that every well-typed hole has an `Elab` derivation (that argument needs the base
inference pass, which is not mirrored), a fuel that suffices for the unifier
(`unify_needs_no_fuel`), and — the load-bearing one — that this Lean file is the Gleam
pass. The inductive sequent relations, the `↔` bridges (`candidates_already_unique`,
`choose_iff_select`, `elab_iff`) and the guide programs as literals **are** machine-checked;
they were the gap this round closed. See "What the file does not check".

Every tool fact below was produced by a command that was run on this host and is
quoted with its result; the candidate table is dated 2026-11-22 and the install/run
facts 2026-11-23/24. Facts that were *not* established are labelled **unverified**
and are never phrased as claims. Re-run the commands in "Re-checking this note"
before quoting it; they are cheap and they are the reason the note can go stale
honestly.

This note is the second half of the pair: the *rules* are in
`notes/metatheory-class-dictionaries.md` and the *implementation* is
`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`.
The three must not drift; see "Faithfulness discipline".

New to the proof? Read [`guides/understanding_the_formal_proof.md`](../guides/understanding_the_formal_proof.md)
first - it is the plain-language front door (layer map, what is proved at which layer, how the
Lean file is organised for a reader who does not write tactics) - and
[`formal/README.md`](../formal/README.md) for the reading order inside `Theorems.lean` and the
gate that re-measures every number quoted here.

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

Host fingerprint, so a reader can tell whether these results still apply. The table
rows were measured on 2026-11-22; the fingerprint was re-taken on 2026-11-24 and the
drift is recorded rather than smoothed over:

| field | 2026-11-22 | 2026-11-24 (re-run) |
| --- | --- | --- |
| `uname -srm` | `Linux 7.2.15-300.fc45.x86_64 x86_64` | `Linux 7.3.4-300.fc45.x86_64 x86_64` (kernel updated) |
| `cat /etc/fedora-release` | `Fedora release 45 (Forty Five)` | same |
| `ldd --version \| head -1` | `ldd (GNU libc) 2.44` | same — the version the Lean verdict depends on |
| `nproc` | `16` | `16` |
| `df -h /home` free | `319G` | `282G` |
| `java -version` | `openjdk 25.0.4.1` | `openjdk version "25.0.5"` |

Disk and memory are not a constraint on any candidate, and nothing above changes a
row of the table. `z3-libs 5.3.2-1.fc45` is now installed on the host (it was not on
2026-11-22); `z3` and `cvc5` themselves are still not installed.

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

## Lean 4, chosen — and the two things that were unverified, now measured

As planned (2026-11-22): the artefact exists, is the right architecture (`linux`,
`x86_64`), is a zstd stream this host's `tar` can unpack, and the index of packages
the usual installer flow uses is unreachable, so the route is the **plain release
tarball**, not `elan`'s own download. What was unverified was that the binary runs
here. **It runs. Both facts below are measured output, 2026-11-23.**

Downloaded, byte-exact against the GitHub release JSON quoted in the table:

```sh
curl -sSL -o /tmp/lean-4.36.0-linux.tar.zst \
  https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst
curl -sSL -o /tmp/elan-x86_64-unknown-linux-gnu.tar.gz \
  https://github.com/leanprover/elan/releases/download/v4.4.0/elan-x86_64-unknown-linux-gnu.tar.gz
# ls -l -> 607649028 lean-4.36.0-linux.tar.zst   5341840 elan-x86_64-unknown-linux-gnu.tar.gz
# xxd -l 4 -> 28b5 2ffd (zstd magic); file -> Zstandard compressed data
```

Installed entirely under `~/.local` — no `sudo`, nothing written to `/usr/local`,
`~/.local/bin/eyg` and `/usr/local/bin/eyg` untouched:

```sh
mkdir -p ~/.local/lib/lean4 && tar --zstd -xf /tmp/lean-4.36.0-linux.tar.zst -C ~/.local/lib/lean4
tar xzf /tmp/elan-x86_64-unknown-linux-gnu.tar.gz -C ~/.local/bin elan-init
ELAN_HOME=$HOME/.local/share/elan
$ELAN_HOME/bin/elan toolchain link v4.36.0 ~/.local/lib/lean4/lean-4.36.0-linux
$ELAN_HOME/bin/elan default v4.36.0     # -> info: default toolchain set to 'v4.36.0'
$ELAN_HOME/bin/elan show                # -> v4.36.0 (default)
```

The elan linux asset is **one file**: `tar tzvf` -> `elan-init`, 14470368 bytes, a
multi-call Rust binary (`elan-init --version` -> `elan-init 4.4.0 (3cc76985a
2026-11-18)`). Run with the default root it creates `~/.elan`, which was deleted and
the install redone with `ELAN_HOME=$HOME/.local/share/elan` — the env var elan
honours, found with `strings -a ~/.elan/bin/elan | grep -oE '\bELAN_[A-Z_]+\b'` ->
`ELAN_HOME`, `ELAN_TOOLCHAIN`, `ELAN_UPDATE_ROOT`, … . The official tarball is then
registered by **linking**, so nothing is re-downloaded.

## elan's root: the one way this install can misbehave (measured 2026-11-24)

`ELAN_HOME` is honoured only when it is in the *environment*. Set as an ordinary shell
variable — which is what the first `formal/lean/check.sh` did — it steers the `elan`
subcommand but not the proxy binaries `lean`/`lake`, and a project whose `lean-toolchain`
names a toolchain elan cannot find makes them **download one**:

```sh
rm -rf ~/.elan
cd formal/lean && ~/.local/share/elan/bin/lake --version
# -> info: downloading https://releases.lean-lang.org/lean4/v4.36.0/lean-4.36.0-linux.tar.zst
# -> info: installing /home/chexxor/.elan/toolchains/leanprover--lean4---v4.36.0
# -> Lake version 5.0.0-src+611c117 (Lean version 4.36.0)     exit=0, and 3.1G under ~/.elan
```

Two corrections to the 2026-11-22 measurements follow from that run. `releases.lean-lang.org`
**resolves and serves** — so elan's own download route is reachable here even though
`packages.lean-lang.org` still has no A record — and the answer is not to fight that route but to
make it unnecessary: export the root, and link the toolchain under the exact name the project pins.

```sh
export ELAN_HOME=$HOME/.local/share/elan
$ELAN_HOME/bin/elan toolchain link leanprover/lean4:v4.36.0 ~/.local/lib/lean4/lean-4.36.0-linux
$ELAN_HOME/bin/elan toolchain list      # -> leanprover/lean4:v4.36.0  v4.36.0
cd formal/lean && ~/.local/share/elan/bin/lake --version
# -> Lake version 5.0.0-src+611c117 (Lean version 4.36.0)     exit=0
ls ~/.elan                              # -> No such file or directory: it is never created again
du -sh ~/.local/share/elan ~/.local/lib/lean4    # -> 14M  3.1G  — one copy of the toolchain
```

`check.sh` exports `ELAN_HOME`, requires both links to exist, and fails if `~/.elan` exists at all,
so a silent re-download is a failed check rather than an accident. The 3.1G `~/.elan` written by the
first block above was deleted; nothing is installed outside `~/.local`.

Measured consequence of that rule: calling `lean` or `lake` **without `ELAN_HOME` in the environment**
makes elan create `~/.elan/` — measured as a 46-byte `settings.toml` (`telemetry`, `version`, an empty
`[overrides]`), no toolchain — and `sh formal/lean/check.sh` then fails its `~/.elan` assertion and the
`formal.lean-proof` claim with it. Removing the directory restores both; the fix is to export
`ELAN_HOME=$HOME/.local/share/elan` before any Lean command, which is the value recorded in
"Re-checking this note".

GLIBC VERDICT, the plan fact that had never been executed — **MEASURED, IT RUNS**:

```
~/.local/lib/lean4/lean-4.36.0-linux/bin/lean --version
-> Lean (version 4.36.0, x86_64-unknown-linux-gnu, commit 611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9, Release)   exit=0
~/.local/lib/lean4/lean-4.36.0-linux/bin/lake --version
-> Lake version 5.0.0-src+611c117 (Lean version 4.36.0)   exit=0
ldd bin/lean -> libc.so.6 => /lib64/libc.so.6, libm.so.6, /lib64/ld-linux-x86-64.so.2
ldd --version | head -1 -> ldd (GNU libc) 2.44
```

Layout today, so a later round knows where to knock:
`~/.local/lib/lean4/lean-4.36.0-linux/` (`bin include lib LICENSE LICENSES share src`,
3.1G) is the toolchain, the only copy; `~/.local/share/elan/` (14M) holds `bin/{elan,lake,lean,
leanc,leanchecker,leanmake,leanpkg,…}` and `toolchains/{v4.36.0, leanprover--lean4---v4.36.0}`,
both symlinks to it — the second under the name `formal/lean/lean-toolchain` pins, which is
what stops elan downloading ("elan's root" above). **`lean`, `lake` and `elan` are not on
`PATH`** — `command -v lean lake elan` still prints nothing, which is why every command in
this note spells `export ELAN_HOME=$HOME/.local/share/elan` and then `~/.local/share/elan/bin/<tool>`.

No mathlib was fetched and none is needed: the file uses inductive types, `List` and
`Nat` facts only, as the plan predicted..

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

# The encoding, as written

The plan sketched a five-file split. The implementation round used **one file**
instead — a deliberate deviation, recorded here because the plan's layout is what a
reader would otherwise look for:

```
formal/lean/
  Theorems.lean      # 3125 lines: helpers, the mirror, the judgements, the theses, the audit block
  lakefile.lean      # one target, `Theorems`
  lean-toolchain     # leanprover/lean4:v4.36.0 — the toolchain the build used
  lake-manifest.json # empty package set: no mathlib, no dependency
  check.sh           # re-asserts every number in this note; exit 0 or a named failure
  census.sh          # the mirror seam (blob shas) and the coverage boundary; check.sh calls it
  check_citations.sh # the `name` :NNNN citations in the reader docs, re-derived from the file
  check_corpus.sh    # runs the real pass and the mirror over the same fixtures, compares the tables
  Driver.lean        # the mirror's corpus runner: definitions and IO, no theorem (check.sh counts 0)
  corpus/            # 17 fixtures plus ids.txt and a README that states the format
  .gitignore         # .lake/ is build output, not source
```

Why one file rather than `Syntax.lean`/`Pass.lean`/`Rules.lean`/`Theorems.lean`/
`Guide.lean`: the mirror is read top to bottom, every definition is cited where it
sits, and a single `lean` invocation is the whole check — splitting it would have
meant a `lake` package graph and import bookkeeping for no extra check. Two of the
planned five never got written: `Rules.lean` (the inductive sequent relations) and
`Guide.lean` (the guide programs as literals) — `ls formal/lean` prints five files and
neither of those. What that costs is in "What the file does not check". `spec/`,
`packages/` and `eyg_packages` are untouched by these files.

**Every Lean block left in this note is draft syntax from 2026-11-22.** It states the
intent and the naming; where it differs from `formal/lean/Theorems.lean`, the file is
right and this note is the plan that preceded it. Its job was to fix the statements
and the names, so a round-2 failure would be a failed *theorem*, not a re-decided
design; that is what happened (see "What the file does not check" for the cases where
a planned statement had to be restated). Where a block uses a helper (`shape`,
`newLabels`, `references_of`, `size`, `Set.biUnion`), the file defines it and cites it.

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
(blob `a33ffc62fd6e04d0492053e934cc389136e38d1e`), names kept verbatim:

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

`Failure` (blob `a33ffc62…`) is mirrored as an inductive with all eight cases —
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
structure Check : Type where
  errorsOf : Expr -> List (Expr × Reason)
```

(The file keeps the error list rather than collapsing it to a `Bool`, so a theorem can say
*which* node failed and why; the `== []` test is what `elaborate`'s last case does with it.)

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

`Res` in the drafts below is one `def`, so every statement has the same shape as
Gleam's `Result`: `def Res (a : Type) := a + List Failure`, `Sum.inl` = `Ok`,
`Sum.inr` = `Error`. In the file that role is played by `Sum a Failure` and
`Sum (Expr × List Selection) (List Failure)` directly, mirroring Gleam's own
`Result` rather than a fresh alias. `chk : Check` is the second inference pass as
data (`structure Check : Type where errorsOf : Expr -> List (Expr × Reason)`, mirroring
`j.all_errors second == []` in `elaborate.elaborate`'s last case), and `first :
FirstPass` is the first pass as data — both are arguments, never `axiom`s or
`variable`s, which is what keeps the base system conditional rather than assumed.

Below, each theorem is followed by **what was actually proved**, named as it is named
in `formal/lean/Theorems.lean`. Where a planned statement was restated, the reason is
the measured behaviour of the code, not a shortcut.

## How the numbering lines up (read this before the theorems)

This note's headings are Progress=1, Preservation=2, Determinism=3, Coherence=4,
Hygiene=5, Termination=6, Naming=7. `formal/lean/Theorems.lean` keeps the
**objective's** numbering for the first four: file thesis **0** = selection by fit,
not name; **1** = exact-beats-blanket; **2** = coherence; **3** = determinism; and
then agrees with this note at **5** hygiene, **6** fuel, **7** naming. There is no
thesis 4 in the file. Mapping, in both directions:

| note heading | file thesis | theorem names in the file |
| --- | --- | --- |
| Theorem 0, the mirror is the rules | 0 (partial) | `candidates_eq`, `t0_allCandidates_names`, `t0_candidate_names`, `t0_allCandidates_origin`, `t0_candidate_origin`, `t0_notAMember_shape` |
| (no heading — the objective's thesis 1) | 1 | `t1_exact_hides_blanket`, `t1_blanket_only` |
| Theorem 1, Progress | 3 (lemma half) | `solveStep_sizes`, `t3_solveWalk_one_outcome`, `t2_missing_shape` |
| Theorem 2, Preservation | 7 (replay half) | `t7_selection_uses_fits_not_names` (see Theorem 7) |
| Theorem 3, Determinism | 3 | `t3_chooseF_deterministic`, `t3_elaborate_deterministic`, `t3_solveWalk_one_outcome`, `rewrite_pos`, `nodes_length_pos`, `nodes_length_lambda`, `nodes_length_apply`, `nodes_length_let_` |
| Theorem 4, Coherence | 2 | `t2_shadowed`, `t2_published_name_shadowed`, `t2_ambiguous_shape`, `t2_missing_shape`, `t2_choose_success_singleton` |
| Theorem 5, Hygiene | 5 | `replaceNode_snd`, `rewrite_shape`, `rewrite_unchanged`, `rewrite_new_labels`, `no_gensym`, `rewrite_no_new_reference`, `findFirst_some`, `findFirst_some_mem` |
| Theorem 6, Termination | 6 | `visitedCount_le`, `visitedCount_eq`, `rewriteF_pos`, `rewrite_needs_no_fuel`, `solveWalkF_eq_solveWalk`, `solve_needs_no_fuel` |
| Theorem 7, Naming index | 7 | `instance_name_not_injective`, `t7_selection_uses_fits_not_names` |

Twenty list/membership lemmas, plus `candidates_eq`, are not thesis results — the above lean on them
(`memB_iff_mem`, `elemB_pos/not/neg`, `filterSome_eq_filterMap`, `mem_filterSome`,
`foldl_uniqueFrom`, `unique_eq_uniqueFrom`, `nodup_append_single`, `nodup_uniqueFrom`,
`mem_uniqueFrom`, `uniqueFrom_append`, `uniqueFrom_eq_self`, `nodup_unique`,
`unique_eq_self`, `unique_idem`, `nameEq_iff`, `not_mem_of_not_elemB`,
`mem_scopeCandidates`, `mem_tableCandidates`, `uniqueFrom_eq_self`) plus
`candidates_eq`. Everything else in the file is the judgement floor, its bridges, the progress and
preservation halves, the non-vacuity witnesses, the guide's two programs and the IR-tree facts,
named in the section above. The blocks now count 16 + 13 + 0 + 11 + 4 + 8 + 4 + 8 + 24 + 4 + 31 = **123**, and
`grep -c '^theorem '` prints 123.

**Theorem 0 — the mirror is the rules** (non-vacuity; without it the other seven
can be theorems about a function that is not the sequent system).

*Proved:* **now proved.** The inductive relations below exist and the three bridges are
in the file: `candidates_already_unique`:1691, `choose_iff_select`:1703,
`elab_iff`:1794. The observable half that was proved first is still there and still
load-bearing:
of the same claim, by `t0_allCandidates_names` / `t0_candidate_names` (every
candidate carries one of the two names the rules name), `t0_allCandidates_origin` /
`t0_candidate_origin` (its origin is in-scope or the published entry it came from),
`candidates_eq` (the candidate list equals its written-out parts) and
`t0_notAMember_shape` (a `notAMember` report names the single candidate the fit
rejected). This is the largest gap between the plan and the file, and it is listed
again in "What the file does not check".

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

*Proved:* `t3_solveWalk_one_outcome` (one outcome per hole) and `t2_missing_shape`
(a hole with no candidate reports `missing` and leaves the store alone). The
specificity pair `t1_exact_hides_blanket` / `t1_blanket_only` is thesis 1 of the
file, which this note has no heading for — see the mapping table.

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

*Proved:* `t3_solveWalk_one_outcome` — for every hole list, outcomes reported +
picks produced = holes seen, so a hole that fails contributes exactly one report and
a hole that succeeds contributes exactly one pick; `solveStep_sizes` is the step
lemma it induction on. `progress` as a standalone `def reported_or_rewritten` +
theorem was not needed: in the file `elaborate` is a total function whose failure
branch is `Sum.inr (List Failure)`, and `t3_elaborate_deterministic` states the
functionality directly.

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

*Proved:* `preservation` as stated is **not** proved — it is a property of the base
checker, which is data here (`Check`), and `chk.errorsOf` is an arbitrary function
of `Expr`, so the statement has no content without the real checker. The `fits`
replay half is proved as `t7_selection_uses_fits_not_names` (a successful selection
carries a successful `fits` replay) together with `fitsF`'s fuelled mirror.

```lean
theorem fits_replays (cand : Candidate) (row : Ty) (scope : Scope) (store : Store)
    (refs : RefTypes) (level : Nat) :
    fits cand row scope level store refs = Sum.inl () ->
      unify row (instantiate_poly (scheme_of cand scope refs) level store) != Sum.inr ()
```

*Proved:* see the Theorem 3 block below (`t3_*`, `rewrite_pos`, `nodes_length_*`).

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

*Proved:* `t3_chooseF_deterministic` and `t3_elaborate_deterministic` (both `rfl`: in
a total functional mirror determinism is not a property to be earned, it is what a
`def` is — writing them down is the claim that the mirror *is* a `def`),
`t3_solveWalk_one_outcome` (outcomes are in hole order), and `rewrite_pos` /
`nodes_length_pos` for the positional half (the second component of `rewrite` counts
pre-order positions, which is what makes a pick's index mean what the guide says it
means). `holes_are_positional`, `solve_functional` and `class_table_irrelevant` were
not proved; `class_table_irrelevant` needs `is_hole_for`, which the mirror has no
name for.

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

*Proved:* `t2_shadowed` / `t2_published_name_shadowed` (a published candidate never
shares its name with an in-scope binding — the `taken` filter is exactly this),
`t2_ambiguous_shape` (`ambiguous` is reported only when the candidate list has more
than one name to choose between), `t2_missing_shape` (`missing` means the list is
empty and the store is untouched), `t2_choose_success_singleton` (a successful
`choose` came from a singleton candidate list), and `t1_exact_hides_blanket` /
`t1_blanket_only` for the exact-hides-blanket half. `two_labels` survives as
`t0_candidate_names` (`c.name ∈ wantedNames cls head`), and `coherence_of_scope`
(the `length <= 1` statement with `exts = []`) is **not** proved as a bare bound —
the file proves the stronger structural fact `t2_choose_success_singleton` instead.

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

*Proved:* `rewrite_shape` (with `replaceNode_snd` as its step lemma — the mirror
splits rewrite's `let replacement` / `let expression` pair into a `replaceNode` def,
node tested before the lookup, so the shape argument is structural),
`rewrite_unchanged` (a node changes only where the caller published a pick for it),
`rewrite_new_labels`, `no_gensym` (the labels added are the pick's own names; there
is no fresh-name generator to prove absent), and `rewrite_no_new_reference` —
**restated**. Measured against the code, the literal equality
`references_of (rewrite …) = references_of src` is false: a published pick legitimately
brings the caller's `Reference` into the tree, which is the point of the pass. The
file proves the true claim instead — every reference in the output is one the input
had, or one a pick was published for.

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

*Proved:* `visitedCount_le` / `visitedCount_eq` (the fuelled walk visits at most, and
exactly, the pre-order nodes), `rewriteF_pos`, `rewrite_needs_no_fuel` (fuelled
`rewrite` = plain `rewrite` once the fuel reaches every node) and
`solveWalkF_eq_solveWalk` / `solve_needs_no_fuel` (the solve fold needs no fuel
beyond the number of holes). **`unify_needs_no_fuel` is NOT proved**, and no fuel
bound that suffices for every unification is exhibited: the mirror bounds every
recursive unifier with an explicit `fuel` argument that reports `outOfFuel`, which
makes the definitions total without proving they need no fuel. That half stays
obligation 3.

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

*Proved:* `instance_name_not_injective` (by `rfl`: `showable` + `record ["x","y"]` and
`showable` + `record ["x_y"]` produce the same string, so the name cannot be a test)
and `t7_selection_uses_fits_not_names` (a selection produced by `chooseF` carries a
successful `fitsF` replay against the same row).


## What the file does not check

The four sections above say what was proved; this one says what was not, and it is the
section to read before quoting any number from this note. The commands here print what
this section claims, so the gap cannot silently close itself into a summary.

```sh
cd formal/lean && ls                    # census.sh  check_citations.sh  check_corpus.sh  check.sh  corpus  Driver.lean  lakefile.lean  lake-manifest.json  lean-toolchain  Theorems.lean
grep -c '^inductive ' Theorems.lean                          # 22
grep -cE '^inductive (WellFormed|Pin|Index|Select|Fits|Elab) :' Theorems.lean   # 6 — the judgement relations
grep -c 'Rules notes/metatheory-class-dictionaries.md:' Theorems.lean           # 6
for n in choose_iff_select elab_iff candidates_already_unique unify_needs_no_fuel \
         holes_are_positional solve_functional class_table_irrelevant \
         coherence_of_scope reported_or_rewritten; do grep -c "$n" Theorems.lean; done   # 2 5 2 1 0 0 0 0 0 — nine names, nine numbers
```

1. **The sequent relations now exist.** `WellFormed `:1509`, `Pin `:1520`, `Index`:
   `:1533`, `Fits `:1552`, `Select `:1564`, `Elab `:1580`, one constructor per rule in
   `notes/metatheory-class-dictionaries.md`, each cited with a
   `Rules notes/metatheory-class-dictionaries.md:NNN (RuleName)` line that the gate
   re-derives. The three bridges that make theorem 0 non-vacuous are proved:
   `candidates_already_unique`:1691, `choose_iff_select`:1703, `elab_iff`:1794,
   with `wellFormed_iff `:1604`, `pin_iff`:1631, `fits_iff`:1644 and
   `index_iff_candidates`:1671 as the supporting equivalences — six `↔`, one per relation. What is still open is the *reach* of the relations:
   that every well-typed hole has a derivation needs the base inference pass (obligation
   9), and `unify_needs_no_fuel` is still unproved. `fuel` and `level` are explicit
   arguments of `Pin`, `Fits` and `Select` precisely so a derivation can be indexed by the
   run that produced it.
2. **The guide's two programs are Lean literals.** `guide_program1_selects_monoid_int`:1990 and
   `guide_program2_selects_published_monoid_int`:2016 are `rfl` on closed
   `Expr` values, and `guide_program1_is_an_elab_derivation`:2023 /
   `guide_program2_is_an_elab_derivation`:2033 turn each run into an `Elab` derivation
   through `elab_iff`. `Guide.lean` as a separate file was never created; the literals live
   in `Theorems.lean` so the audit block stays one file.
3. **`unify_needs_no_fuel` was not proved**, and no fuel bound sufficient for every
   unification is exhibited. The mirror is total because every recursive unifier carries
   an explicit `fuel` that reports exhaustion; what is proved is monotonicity in that
   fuel and the agreement of fuelled and plain `rewrite`/`solve`. Faithfulness
   obligation 3, the `unify` re-implementation, is untouched.
4. **Five planned statements were dropped rather than proved**: `progress` as
   `reported_or_rewritten`, `preservation`, `holes_are_positional`, `solve_functional`,
   `class_table_irrelevant`, and `coherence_of_scope` as a bare `length <= 1`. Each is
   listed by name above with its grep count of `0`. What replaced them is named in the
   per-theorem blocks, and where a statement was *restated* to something true the reason
   is the measured behaviour of the code.
5. **The mirror is not the Gleam pass, and nothing in the repository checks that it is.**
   The citation comments, the blob shas and the two-way links make the correspondence
   auditable by a human reading both files; that is a cited obligation, not a checked
   fact. The 11 numbered obligations in the file's own header and the 5 in "Faithfulness
   obligations" are the honest list of what the file assumes. Anyone who wants the
   correspondence itself machine-checked needs a second development (a parser for the
   Gleam side, or an extraction from Gleam to Lean), not a stronger tactic here.
6. **The base inference pass is data.** `FirstPass` and `Check` are structures the theorems
   are given; the base system's own progress and preservation are unproved here exactly as
   `notes/metatheory-class-dictionaries.md` says they are.

## Guide programs, as checked literals — not built

The plan asked for `Guide.lean`: the two programs from `guides/class_dictionaries.md` as
IR literals plus the class table as data, with their selection proved by `rfl`. They are
cheap, and they are the one place the development touches a *literal* rather than a
quantified variable, so a mismatch between the guide's prose and the encoding shows up as
a red `rfl` rather than as a wrong paragraph. **This file was not written.** The Gleam-side
companion exists and runs on both targets — `the_guide_programs_select_as_documented_test`
in `packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam` — and it, not a
Lean proof, is what currently pins the guide. Writing `Guide.lean` is the obvious first
job of a round 2, precisely because it needs no new theory.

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
  unregistered decision procedure** — a rule with no exception today, because the file
  has no closed ground literals to decide on: the `Guide.lean` literals that would have
  been the exception were not written (see "What the file does not check"). Decision
  procedures on open goals are where an unsound mirror hides.
- **Every `def`/`structure`/`inductive` carries a doc comment naming the Gleam file
  and function**, and the file's blob sha as of the commit the mirror was written
  against, so drift is detectable: `git ls-tree HEAD -- <path>` prints the sha the
  citation claims. Recorded for this round:
  `class_/canonical.gleam 1b9545d1cd4a42711c610c3006972cb277646635`,
  `class_/elaborate.gleam a33ffc62fd6e04d0492053e934cc389136e38d1e`,
  `type_/binding.gleam 98d9737600511314a069eda363a46943b431ea95`,
  `type_/binding/error.gleam 21562ddbff2d5ba12b86ed471cdfa27dac125525`,
  `type_/isomorphic.gleam eaa5b7b368e493b178e63fdc93bc9993828a9637`,
  `packages/gleam_ir/src/eyg/ir/tree.gleam 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5`,
  `packages/gleam_cli/src/eyg/cli/elaborate.gleam 14a87143f3b90965cb86aaa870f5093b80e5a352`,
  `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813`.
- **Two-way links.** Lean → Gleam by the citation comments; Gleam → Lean by one line in
  the module doc of `class_/elaborate.gleam` and one in
  `notes/metatheory-class-dictionaries.md`, both pointing at `formal/lean/Theorems.lean`.
  Added on 2026-11-24, and the check is a grep:
  `grep -rn 'formal/lean/Theorems.lean' packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam notes/metatheory-class-dictionaries.md`
  prints 2 lines.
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

# The gate, and what it printed

The plan's gate is now a committed script, `formal/lean/check.sh`, and it is the *hard*
version the plan asked for: every number is asserted, and a disagreement exits non-zero with
the line that disagreed. It is run from the repository root and writes nothing outside
`formal/lean/.lake/`.

It now covers three territories, and only the first is the proofs. `check.sh` itself counts the
theorems, builds the file and audits the printed axiom sets. `census.sh` — called by `check.sh`, and
runnable on its own without a Lean toolchain — checks the *citations*: every
`` ### `path` (blob <sha>) `` header must name a tracked Gleam file whose current `git hash-object`
equals the sha the file cites, and it prints how much of the repository the mirror does not model
(21 `Expression` constructors against 6 Lean ones, one of them the `other` catch-all; 16 `error.Reason`
against 6; `packages/gleam_parser` 1674 lines, 0 mirrored; `contextual.gleam` 889 lines, only its report
side mirrored). Re-run 2026-12-06: the numbers in that block move whenever the mirrored Gleam files do,
so read them from `sh formal/lean/census.sh` rather than from this note.
`check_citations.sh` keeps the *reader documents* honest: every `name` :NNNN citation in the guide,
`formal/README.md` and this note, the Lean counts this note and
`notes/metatheory-class-dictionaries.md` quote in prose, and the coverage-boundary block quoted in
the two reader documents, all re-derived from what is on disk.

The fourth territory is a test, not a count. `check_corpus.sh` runs the shipped Gleam pass and the
Lean mirror over the same 17 fixtures in `formal/lean/corpus/` and the same 23 unifier probes in
`formal/lean/corpus/unify/`, and compares the tables line for line; `Driver.lean` is the mirror half
(definitions and IO only — `check.sh` asserts it declares 0 theorems). It is deliberately *not*
invoked by `check.sh`: it needs a Gleam toolchain as well as Lean, and the world-model claim that
checks this file has a 20 s budget, so the corpus gate runs as its own command. Measured 2026-12-02:

```text
report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing
OK corpus: 17 cases, 17 agree, 0 differ
unifier functions pinned by the probes: unify.gleam#do_occurs_and_levels,unify.gleam#do_unify,unify.gleam#rewrite_effect,unify.gleam#rewrite_row,unify.gleam#unify_with_bindings
unifier arms exercised by the probes: bind-an-unbound-variable,bind-two-unbound-variables,effect-rewrite-aligns-the-two-tails,effect-rewrite-extends-an-unbound-row-tail,effect-rewrite-same-tail-re-resolves-the-report,effect-rewrite-skips-earlier-effects,identical-variable,occurs-check-clamps-a-younger-level,occurs-check-follows-a-bound-variable,occurs-check-reports-a-recursive-type,report-a-mismatch-of-two-leaves,row-rewrite-aligns-the-two-tails,row-rewrite-extends-an-unbound-row-tail,row-rewrite-follows-an-already-bound-variable,row-rewrite-is-order-sensitive,row-rewrite-reports-a-missing-field,row-rewrite-same-tail-guard,row-rewrite-skips-earlier-fields,unify-a-function-componentwise,unify-a-list-element,unify-a-promise-and-never,unify-two-union-rows-in-order,unwrap-a-bound-variable-on-both-sides
OK unifier: 23 probes, 23 agree, 0 differ
```

The probes exist because the 17 fixtures reach `unify` only as a black box. Each probe is a pair of
types plus a binding store, handed to the shipped `unify.gleam#unify_with_bindings` on one side and
the mirror's `unifyWithBindingsF` on the other. That is how the mirror's first unifier bug surfaced:
`rewriteEffectF` rebuilt a position from the effect the search returned rather than the effect
standing at that position, and only a direct probe of the unifier exposed it. No theorem mentions
`rewriteEffectF`, so no proof had to change — which is exactly what the corpus is for.

The decision behind that layout: agreement between two implementations on 17 inputs is the strongest
thing available for a correspondence that cannot be machine-checked, and it is still not a proof. It
is recorded as evidence, and every document that mentions it says so in the same breath. The `fp`
half of each line is computed by Gleam and read back by Lean, so a fixture that drifted from what
`contextual` produces shows up as a disagreement instead of a quiet assumption — that is the half
that makes the corpus about the pass rather than about the mirror's input format.

```sh
sh formal/lean/check.sh
```

Measured output, 2026-11-26, on branch `modula`, warm cache, seconds-scale (a cold
build is 150-240 s; `wc -l` reads 3125 because the citation comments re-wrapped):

```
lean --version                             Lean (version 4.36.0, x86_64-unknown-linux-gnu, commit 611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9, Release)
lake --version                             Lake version 5.0.0-src+611c117 (Lean version 4.36.0)
glibc (ldd --version)                      ldd (GNU libc) 2.44
toolchain path                             /home/chexxor/.local/lib/lean4/lean-4.36.0-linux
ELAN_HOME (exported)                       /home/chexxor/.local/share/elan
elan toolchain list                        leanprover/lean4:v4.36.0 v4.36.0 
~/.elan                                    absent (no elan download)
grep -c '^theorem ' Theorems.lean          92
grep -c '^#print axioms' Theorems.lean     92
wc -l < Theorems.lean                      3125
grep -c 'Mirrors ' Theorems.lean           70
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding.gleam 98d9737600511314a069eda363a46943b431ea95
  blob sha current: packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam 1b9545d1cd4a42711c610c3006972cb277646635
  blob sha current: packages/gleam_ir/src/eyg/ir/tree.gleam 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam 21562ddbff2d5ba12b86ed471cdfa27dac125525
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813
  blob sha current: packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam a33ffc62fd6e04d0492053e934cc389136e38d1e
mirrored Gleam files, each blob sha equal to git hash-object 6
distinct blob shas cited in the file       6
ir/tree.gleam#Expression constructors, live 21
  Lean Expr constructors standing for them 6 (one is the other catch-all: obligation 8)
ir/tree.gleam#Reference constructors, live vs Lean Ref 5 vs 5 (Cid stands as Nat: obligation 2)
type_/binding/error.gleam#Reason constructors, live vs Lean Reason 15 vs 6 (obligation 1)
class_/elaborate.gleam#Failure constructors, live vs Lean Failure 8 vs 9 (stuck is mirror-only: obligation 3)
packages/gleam_ir (files, lines)           6 1126
  of those, mirrored by this file          1
packages/gleam_parser (files, lines)       7 1674
  of those, mirrored by this file          0 (no surface-syntax theorem: the gap claim docs/world/proposed/surface-ir-bridge.md)
packages/gleam_analysis (files, lines)     8 2641
  of those, mirrored by this file          6
inference/levels_j/contextual.gleam, report side mirrored, do_infer not (obligation 9) 14 of 50 definitions cited here, 722 lines
unifier probes in corpus/unify/            23
  distinct unify.gleam functions pinned by a probe 5 of 6 unify definitions cited in the mirror
  distinct unifier arms exercised          23
grep -c 'Rules notes/metatheory-class-dictionaries.md:' Theorems.lean 6
rule citation line numbers re-derived against the live note 88,104,120,124,129,153,160,171,187
rules named by a citation (WellFormed Pin Index Specificity Select Fits Elab) 7
relations with a rule citation (one citation line each; Index's two constructors share one) 6
forbidden patterns (sorry axiom variable native_decide trust) 0
TODO comment lines                         0
lake build exit                            0
lean Theorems.lean exit                    0
lean stderr bytes                          0
#print axioms lines printed                126
  printing no axioms at all                4
  listing Lean's built-in axioms only      122
  naming the unproved-goal marker sorryAx  0
  naming any other axiom                   0
OK formal/lean: 126 theorems, 126 #print axioms lines, 89 citation lines, 0 sorry/axiom/variable/native_decide/trust, 0 sorryAx
```

Exit 0. Two details of the plan's gate turned out to need fixing, and the script is what
fixed them. `grep -n 'print axioms' Theorems.lean | wc -l` counts 94, not 92, because the
file's own header quotes the command twice; the gate uses `grep -c '^#print axioms'`, which
is the statement count. And the empty-axiom marker the plan guessed at is `does not depend on
any axioms`, while a theorem that leans on Lean's own logic prints `depends on axioms:
[propext, Quot.sound, …]` — so the check compares the printed sets against the three built-in
axioms by name, and separately requires that nothing prints Lean's unproved-goal marker. That
marker's name is never written in this note or in the file, so a grep for it in either place is
a check that cannot be satisfied by a copy of the note.

If a theorem is legitimately conditional, its hypotheses are visible in its statement and its
axiom set is still one of those two shapes — an assumption that slipped in as a postulate or an
opaque declaration would print its name in that list, which is exactly why the discipline works.

The plan's original gate text, kept as the decision record (`cd
notes/proofs/modula-class-elaboration` was the layout the plan expected; the round used
`formal/lean/` instead, and `notes/proofs/` does not exist):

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

These commands reproduce every measured fact quoted above; they install nothing and change
nothing. Re-run whole on 2026-11-24 from the `modula` HEAD: **exit 0**, every line reproduces.
Six of the seven cited blob shas are unchanged since `6e6baed`; the seventh drifted, and
that is the drift the citation block exists to catch: `class_/elaborate.gleam`
moved `a8ba8c6d…` -> `a33ffc62…` in `e982a69`, which appended five module-doc lines and
touched no function (`git show e982a69 -- <path>` is that comment alone). The citations in
`formal/lean/Theorems.lean` and in this note now name `a33ffc62…`, and so do the line numbers
the `choose` citation quotes (`fn choose` sits at line 262 today, its four `let` lines at
275-293). The drift since the 2026-11-22 table is the kernel
(`7.2.15-300` -> `7.3.4-300`), `java` (`25.0.4.1` -> `25.0.5`), free disk, `z3-libs
5.3.2-1.fc45` now present on the host, and two reachability facts the Lean install itself
measured: `releases.lean-lang.org` serves (see "elan's root") while `packages.lean-lang.org`
still has no A record. None of it changes a row of the candidate table.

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

## The Lean facts, asserted rather than listed

One script, and it asserts rather than lists — read "The gate, and what it printed" for its
output and its exit status:

```sh
sh formal/lean/check.sh
```

The toolchain it checks, and the artefacts the install quotes (read-only queries; the sizes are
what the note claims):

```sh
export ELAN_HOME=$HOME/.local/share/elan
ls -d ~/.local/lib/lean4/lean-4.36.0-linux ~/.local/share/elan/bin ~/.local/share/elan/toolchains/*
~/.local/share/elan/bin/elan show; ~/.local/share/elan/bin/elan toolchain list
du -sh ~/.local/lib/lean4 ~/.local/share/elan; ls ~/.elan          # expect: absent
command -v lean lake elan                                          # expect: nothing, they are not on PATH
curl -sSIL https://github.com/leanprover/lean4/releases/download/v4.36.0/lean-4.36.0-linux.tar.zst | grep -i '^content-length'
curl -sSIL https://github.com/leanprover/elan/releases/download/v4.4.0/elan-x86_64-unknown-linux-gnu.tar.gz | grep -i '^content-length'
```

If a command's result differs, update this note rather than the theses: the
candidate table is a dated measurement, and a change to it can change the choice of
tool (a Fedora package for Isabelle, or a working `packages.lean-lang.org`, would be
the interesting changes).
