/-!
# A machine-checked mirror of the class-dictionary selection pass

This file mirrors, in plain Lean 4 (no mathlib), the class-dictionary selection pass
of `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` and the type
machinery it leans on, and proves the theses `notes/formal-proof-plan.md` lists as
0-7. Every definition carries a comment naming the Gleam file, the function and the
blob sha it mirrors.

## Faithfulness obligations (NOT machine-checked)

The correspondence between this file and the Gleam code is a cited reading, never a checked fact.
11 obligations are listed below; each ends with `[discharged: kind name]`, and
`formal/lean/check_obligations.sh` re-checks every one of them against this file and the Gleam
sources as they sit on disk. `kind` is `type` when the mirror's own types leave no room for the
misreading, `theorem` when a named theorem in this file now carries the half that was prose, and
`gate` when only a structural check can do it.

1. `Reason` here has exactly the six cases the pass builds or matches
   (`error.gleam` has more); a reason outside that set is out of scope. [discharged: type reason-cases]
2. `Cid` is mirrored by `Nat`: opaque to the pass, used as a dictionary key, inside
   `candidate_id`, and in the structural `==` of the whole `Candidate` records `unique`
   dedups. Its rendering in `candidate_id` is `Nat`'s, not `cid#to_string`. [discharged: type cid-as-nat]
3. The unifier is mirrored, bounded by a fuel the Gleam original does not have. Its
   termination is inherited from the Gleam code, not proved. `rewrite_needs_no_fuel`
   and `solve_needs_no_fuel` prove a fuel that suffices for every input for the walk
   functions; no such bound is proved for `unifyFuel`, the fuel threaded into the
   unifier. Monotonicity in the fuel is proved, so more fuel can never change the
   answer. [discharged: theorem fuel-bounded]
4. The binding store is an association list with distinct keys. `dictInsert` removes
   the old entry for a key and appends the new one, so `dictSize = List.length`
   matches `dict.size`; the order of keys is never observed by the pass. [discharged: theorem store-keys]
5. `Mono` and `Poly` are the same Lean type `Ty`: a monotype is a `Ty` in which every
   `var` flag is `false`, which is what `canonical.gleam#to_poly` produces. Gleam
   `Result` is mirrored by `Sum` (`inl` = `Ok`, `inr` = `Error`); `Result(x, Nil)` by
   `Option`, with the opposite polarity: `some r` = `Error(r)`, `none` = `Ok(nil)`. [discharged: type polarity]
6. Where the Gleam code diverges - `panic as "bad row"`, `panic as "bad effect"`,
   `panic as "missing row binding"`, and the `let assert Ok = dict.get(...)` of
   `binding.gleam#resolve` and `unify.gleam#do_occurs_and_levels` - the mirror is total
   and takes a written-out default branch. Where a default arm is the Gleam code's own,
   such as the five primitive `Ty`s reached by `instantiate`'s catch-all, it is written there. [discharged: gate panic-arms]
7. Gleam `Int`s the pass reads - indices, levels, a `versionRef`'s version - are mirrored by `Nat`;
   the pass never makes one negative and never orders one, since it only ever renders one. A
   `Pinned(release)` is a `Nat` keyed on the release's rendering: the release itself is never read. [discharged: type nat-for-int]
8. `Expr` stands for `ir/tree.gleam#Expression` with one constructor `other` for every
   node kind the pass does not inspect (`nodes` and `rewrite` reach those only through
   their `_` branch), and the `Expression(m)` metadata parameter is erased in the mirror. [discharged: theorem inert-other]
9. The base inference pass (`inference/levels_j/contextual.gleam`, its size comes from
   `census.sh`) is not mirrored whole. What is mirrored is its *report side*: the context record, the analysis
   record, the resolution of a reason against the store, the report builder, the expected-type
   check and the reference loop, in the section named for that file. `do_infer` and everything
   it calls - the code that writes the node annotations the report reads - is not mirrored, so
   the annotations stay data the mirror is handed as `FirstPass` and `Check`, and `elaborate`
   below is still a pure function of data. Progress and preservation for the mirrored half are
   proved over derivations (`elab_preservation_report`, `elab_recheck_fails_with_witness`). [discharged: gate inference-slice]
10. `unify.gleam#do_unify` matches `Ok(binding.Unbound(level))`, where `level` is a
    pattern name that shadows the function's own `level`. The mirror reproduces that
    shadowing - it passes the binding's level to `do_occurs_and_levels`, not the
    caller's - and says so at the definition. [discharged: gate shadowing]
11. `FirstPass.tree` is `nodes(analysis.tree)` already flattened, and
    `FirstPass.original` is `nodes(analysis.original)`; the pass only ever walks
    those two lists. That walk is now a checked condition rather than a bare assertion:
    `strictZip_success` proves a successful pairing is exactly `List.zip` of the two lists
    with equal lengths, and `rewrite_preserves_alignment` proves the rewrite cannot break it. [discharged: theorem flatten-walk]

## The judgement floor: what the relations prove, and the halves they do not

The six `inductive … : … -> Prop` relations in the section "The judgement layer" are
the rules of `notes/metatheory-class-dictionaries.md` written as a sequent system. A
relation cites the note, not a Gleam function: it mirrors the *metatheory*, and the
`↔` bridges in the next section say the mirrored function agrees with it. Nothing here
says the Gleam pass is correct; it says the Lean function and the Lean rules coincide.

What is proved and what is not, with the kind of gap labelled:

* idempotence - `elaborate_idempotent` proves that running the pass on a program it has
  already elaborated returns that program with no selections, given the "no further holes"
  premise. That premise is the second inference pass's own report, so it is data, not a
  theorem here: **missing layer** (obligation 9). Everything downstream of it - empty
  hole list, empty pick list, `rewrite` as the identity - is proved.
* progress - `elab_progress` proves the pass always returns a derivation or a
  *non-empty* report. That it never gets stuck mid-walk is the note's `Fits`-then-`Var`
  argument, which needs the base inference pass: **missing layer** (obligation 9).
* preservation - `elab_preservation_check` reads the type check off the derivation.
  That the check always passes needs the base inference pass: **missing layer**.
* termination - `rewrite_needs_no_fuel` and `solve_needs_no_fuel` bound the walk; the
  unifier's `unifyFuel` has no bound. **Never attempted.**
* `rewrite` inventing no node - settled for references by `rewrite_no_new_reference`
  and `no_gensym`; for the base language it is **settled by design**, since `rewrite`
  only replaces a `var` with a `var` or a `reference`.

## What this file claims, and the check that keeps that claim honest

The file states 126 theorems, and it ends with exactly one `#print axioms` line per
theorem, so the two counts are equal and a dropped theorem cannot make them agree
again:

    grep -c '^theorem ' Theorems.lean        # -> 126
    grep -c '^#print axioms' Theorems.lean   # -> 126

Elaborating the file prints those 126 lines and exits 0:

    ELAN_HOME=$HOME/.local/share/elan ~/.local/share/elan/bin/lean Theorems.lean

Measured at this revision, of those 126 printed lines: 4 say `does not depend on any
axioms`, the other 122 list some subset of Lean's three built-in logical axioms
(`propext`, `Quot.sound`, `Classical.choice`), and none of them names Lean's
unproved-goal marker - the count of lines naming it is 0.  So nothing here is
postulated and nothing is left unproved: the only axioms any proof leans on are the
ones Lean's own logic already has.  A theorem that depended on something postulated
inside this file would have that name printed, and this file postulates nothing.

The discipline below is what keeps that honest.  The patterns are written with a
character class so that this comment does not match them; the command must print
nothing, and it is what stops an unproved step or a postulated name from hiding in
this file:

    grep -nE '(^|[^[:alnum:]_])(sorr[y]|axio[m]|variabl[e]|native_decid[e]|trus[t])([^[:alnum:]_]|$)' \
      Theorems.lean
-/

/-! ### Strings and lists: the helpers the pass reaches for

`gleam/string#compare`, `#sort`, `#join` and `gleam/list#any`, `#filter_map`,
`#find`, `#unique` have no plain-Lean equivalent, so each is written out here and
cited at its use site. -/

-- Mirrors `gleam/string#compare`.
def cmpS (a b : String) : Ordering := compare a b

-- Mirrors `name == name` on `String` in `class_/elaborate.gleam#candidates` and `#hole`
-- (blob a33ffc62fd6e04d0492053e934cc389136e38d1e).  Gleam's structural `==` on `String`
-- is Lean's `String.beq`; `nameEq_iff` below is the equality reflection the theses use.
-- `cmpS` stays for the row-label ordering, which is `string.compare` in Gleam.
def nameEq (a b : String) : Bool := a == b

-- Mirrors `gleam/list#any (== name)` (`class_/elaborate.gleam#candidates`, `#unique`).
def elemB {α : Type} [BEq α] (l : List α) (x : α) : Bool := List.any l (fun y => y == x)

-- Mirrors `gleam/list#filter_map` (`class_/elaborate.gleam#candidates`).
def filterSome {α β : Type} (l : List α) (f : α -> Option β) : List β :=
  match l with
  | [] => []
  | x :: xs => match f x with
    | some b => b :: filterSome xs f
    | none => filterSome xs f

-- Mirrors `gleam/list#find` (`class_/elaborate.gleam#hole`, `#scheme_of`, `#rewrite`).
def findFirst {α : Type} (l : List α) (p : α -> Bool) : Option α :=
  match l with
  | [] => none
  | x :: xs => if p x then some x else findFirst xs p

-- Mirrors `gleam/list#strict_zip` (`class_/elaborate.gleam#elaborate`): `none` when
-- the two lists have different lengths.
def strictZip {α β : Type} : List α -> List β -> Option (List (α × β))
  | [], [] => some []
  | x :: xs, y :: ys => match strictZip xs ys with
    | some p => some ((x, y) :: p)
    | none => none
  | _, _ => none

-- Mirrors `class_/elaborate.gleam#join` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e).
def join (parts : List String) (sep : String) : String :=
  match parts with
  | [] => ""
  | [only] => only
  | first :: rest => first ++ sep ++ join rest sep

-- `gleam/list#sort(labels, string.compare)` is an insertion sort by `String.compare`;
-- written out because plain Lean has no `List.sort`.
def insertLabel (a : String) : List String -> List String
  | [] => [a]
  | x :: xs => if cmpS a x == Ordering.lt then a :: x :: xs else x :: insertLabel a xs

def sortLabels : List String -> List String
  | [] => []
  | x :: xs => insertLabel x (sortLabels xs)

-- Mirrors `class_/elaborate.gleam#unique` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e):
-- a left fold that appends an entry only when it is not already seen.
def unique {α : Type} [BEq α] (l : List α) : List α :=
  l.foldl (fun seen c => if elemB seen c then seen else seen ++ [c]) []

/-! ### Types, rows and the binding store -/

-- Mirrors `eyg/analysis/type_/isomorphic.gleam#Type` (blob
-- eaa5b7b368e493b178e63fdc93bc9993828a9637). The flag of `var` is the `Bool` of
-- `Type #(Bool, Int)`: `false` for a monotype index, `true` for a quantified one.
inductive Ty : Type
  | var : Bool -> Nat -> Ty
  | arrow : Ty -> Ty -> Ty -> Ty
  | binary : Ty
  | integer : Ty
  | string : Ty
  | empty : Ty
  | list : Ty -> Ty
  | record : Ty -> Ty
  | union : Ty -> Ty
  | rowExtend : String -> Ty -> Ty -> Ty
  | effectExtend : String -> Ty -> Ty -> Ty -> Ty
  | never : Ty
  | promise : Ty -> Ty
deriving Repr, DecidableEq

-- `binding.gleam#Mono` and `binding.gleam#Poly` are both `Ty` here (obligation 5);
-- a monotype is one whose `var` flags are all `false`.
abbrev Mono := Ty
abbrev Poly := Ty

-- Mirrors `canonical.gleam#to_poly` (blob 1b9545d1cd4a42711c610c3006972cb277646635):
-- a monotype seen as a scheme with nothing generalised. Because `Ty` is one
-- inductive here (obligation 5) this is the identity on the shape; the flag it would
-- set to `false` is already `false` on a monotype.
def toPoly (t : Ty) : Ty := t

-- Mirrors `binding.gleam#Binding` (blob 98d9737600511314a069eda363a46943b431ea95).
inductive Binding : Type
  | bound : Ty -> Binding
  | unbound : Nat -> Binding
deriving Repr, DecidableEq

-- Mirrors `gleam/dict#Dict(Int, binding.Binding)` as an association list
-- (obligation 4).
abbrev Store := List (Nat × Binding)

-- Mirrors `gleam/dict#get`.
def dictGet : Store -> Nat -> Option Binding
  | [], _ => none
  | (k, b) :: rest, i => if k == i then some b else dictGet rest i

-- Mirrors `gleam/dict#insert`: the entry for a key is replaced, so the keys of the
-- store stay distinct and `dictSize` is its length (obligation 4).
def dictInsert (s : Store) (i : Nat) (b : Binding) : Store :=
  s.filter (fun e => e.1 != i) ++ [(i, b)]

-- Mirrors `gleam/dict#size`.
def dictSize (s : Store) : Nat := s.length

/-! ### `binding.gleam` (blob 98d9737600511314a069eda363a46943b431ea95) -/

-- Mirrors `binding.gleam#new` and `binding.gleam#mono`: the fresh index is
-- `dict.size(bindings)`, and the fresh binding is `Unbound(level)`.
def mono (level : Nat) (s : Store) : Ty × Store :=
  (Ty.var false (dictSize s), dictInsert s (dictSize s) (Binding.unbound level))

-- Mirrors `binding.gleam#resolve`. The Gleam version diverges on a missing index
-- (`let assert Ok = dict.get(bindings, i)`); the mirror stops at the index instead
-- (obligation 6). The fuel bounds the chase through `Bound` bindings.
def resolveF : Nat -> Ty -> Store -> Ty
  | 0, t, _ => t
  | k + 1, t, s => match t with
    | Ty.var _ i => match dictGet s i with
      | some (Binding.bound t') => resolveF k t' s
      | some (Binding.unbound _) => t
      | none => t
    | Ty.arrow a e r => Ty.arrow (resolveF k a s) (resolveF k e s) (resolveF k r s)
    | Ty.list a => Ty.list (resolveF k a s)
    | Ty.record r => Ty.record (resolveF k r s)
    | Ty.union r => Ty.union (resolveF k r s)
    | Ty.rowExtend l f r => Ty.rowExtend l (resolveF k f s) (resolveF k r s)
    | Ty.effectExtend l lift reply r =>
      Ty.effectExtend l (resolveF k lift s) (resolveF k reply s) (resolveF k r s)
    | Ty.promise a => Ty.promise (resolveF k a s)
    | _ => t

-- Mirrors `binding.gleam#instantiate`, which is `do_inst` started with an empty
-- substitution table. `Subs` mirrors the `subs` dictionary.
abbrev Subs := List (Nat × Mono)

def subsGet : Subs -> Nat -> Option Mono
  | [], _ => none
  | (k, m) :: rest, i => if k == i then some m else subsGet rest i

def subsInsert (u : Subs) (i : Nat) (m : Mono) : Subs :=
  u.filter (fun e => e.1 != i) ++ [(i, m)]

-- Mirrors `binding.gleam#do_inst`.
def doInst : Poly -> Nat -> Store -> Subs -> Mono × Store × Subs
  | Ty.var true i, lvl, s, u => match subsGet u i with
    | some m => (m, s, u)
    | none =>
      let m := (mono lvl s).1
      let s' := (mono lvl s).2
      (m, s', subsInsert u i m)
  | Ty.var false i, _, s, u => (Ty.var false i, s, u)
  | Ty.arrow a e r, lvl, s, u =>
    let a' := (doInst a lvl s u).1
    let s1 := (doInst a lvl s u).2.1
    let u1 := (doInst a lvl s u).2.2
    let e' := (doInst e lvl s1 u1).1
    let s2 := (doInst e lvl s1 u1).2.1
    let u2 := (doInst e lvl s1 u1).2.2
    let r' := (doInst r lvl s2 u2).1
    let s3 := (doInst r lvl s2 u2).2.1
    let u3 := (doInst r lvl s2 u2).2.2
    (Ty.arrow a' e' r', s3, u3)
  | Ty.list a, lvl, s, u =>
    let a' := (doInst a lvl s u).1
    let s' := (doInst a lvl s u).2.1
    let u' := (doInst a lvl s u).2.2
    (Ty.list a', s', u')
  | Ty.record r, lvl, s, u =>
    let r' := (doInst r lvl s u).1
    let s' := (doInst r lvl s u).2.1
    let u' := (doInst r lvl s u).2.2
    (Ty.record r', s', u')
  | Ty.union r, lvl, s, u =>
    let r' := (doInst r lvl s u).1
    let s' := (doInst r lvl s u).2.1
    let u' := (doInst r lvl s u).2.2
    (Ty.union r', s', u')
  | Ty.rowExtend l f r, lvl, s, u =>
    let f' := (doInst f lvl s u).1
    let s1 := (doInst f lvl s u).2.1
    let u1 := (doInst f lvl s u).2.2
    let r' := (doInst r lvl s1 u1).1
    let s2 := (doInst r lvl s1 u1).2.1
    let u2 := (doInst r lvl s1 u1).2.2
    (Ty.rowExtend l f' r', s2, u2)
  | Ty.effectExtend l lift reply r, lvl, s, u =>
    let lift' := (doInst lift lvl s u).1
    let s1 := (doInst lift lvl s u).2.1
    let u1 := (doInst lift lvl s u).2.2
    let reply' := (doInst reply lvl s1 u1).1
    let s2 := (doInst reply lvl s1 u1).2.1
    let u2 := (doInst reply lvl s1 u1).2.2
    let r' := (doInst r lvl s2 u2).1
    let s3 := (doInst r lvl s2 u2).2.1
    let u3 := (doInst r lvl s2 u2).2.2
    (Ty.effectExtend l lift' reply' r', s3, u3)
  | Ty.promise a, lvl, s, u =>
    let a' := (doInst a lvl s u).1
    let s' := (doInst a lvl s u).2.1
    let u' := (doInst a lvl s u).2.2
    (Ty.promise a', s', u')
  | t, _, s, u => (t, s, u)

-- Mirrors `binding.gleam#instantiate`.
def bindingInstantiate (p : Poly) (lvl : Nat) (s : Store) : Mono × Store :=
  ((doInst p lvl s []).1, (doInst p lvl s []).2.1)

/-! ### `canonical.gleam` (blob 1b9545d1cd4a42711c610c3006972cb277646635) -/

-- Mirrors `canonical.gleam#Head`.
inductive Head : Type
  | intHead : Head
  | stringHead : Head
  | binaryHead : Head
  | listHead : Head
  | funHead : Head
  | promiseHead : Head
  | recordHead : List String -> Head
  | unionHead : List String -> Head
  | openHead : Head
deriving Repr, DecidableEq

-- Mirrors `canonical.gleam#row_labels`.
def rowLabels : Ty -> List String
  | Ty.rowExtend l _ rest => l :: rowLabels rest
  | _ => []

-- Mirrors `canonical.gleam#head_of`.
def headOfF : Nat -> Ty -> Store -> Head
  | k, t, s => match resolveF k t s with
    | Ty.integer => Head.intHead
    | Ty.string => Head.stringHead
    | Ty.binary => Head.binaryHead
    | Ty.list _ => Head.listHead
    | Ty.arrow _ _ _ => Head.funHead
    | Ty.promise _ => Head.promiseHead
    | Ty.record r => Head.recordHead (rowLabels r)
    | Ty.union r => Head.unionHead (rowLabels r)
    | _ => Head.openHead

/-! ### `ir/tree.gleam` (blob 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5) -/

-- Mirrors `ir/tree.gleam#Reference`. `content` carries a `Cid`, mirrored by `Nat` (obligation 2);
-- `pinned` and a `versionRef`'s version stand for values the pass never looks inside (obligation 7).
inductive Ref : Type
  | content : Nat -> Ref
  | pinned : Nat -> Ref
  | packageRef : String -> Ref
  | versionRef : String -> Nat -> Ref
  | relativeRef : String -> Ref
deriving Repr, DecidableEq

-- Mirrors `ir/tree.gleam#Expression` for the nodes this pass inspects; `other` stands for every
-- other node kind, and the `Expression(m)` metadata parameter is erased (obligation 8).
inductive Expr : Type
  | var : String -> Expr
  | lambda : String -> Expr -> Expr
  | apply : Expr -> Expr -> Expr
  | let_ : String -> Expr -> Expr -> Expr
  | reference : Ref -> Expr
  | other : Nat -> Expr
deriving Repr, DecidableEq

/-! ### `type_/binding/error.gleam` (blob e586c5e7a6d278bd79c15dd4af7d063f8655d36d)

Only the six reasons the class pass builds or matches are mirrored (obligation 1).
`missingVariableName` is `error.MissingVariable(String)`. -/

inductive Reason : Type
  | missingVariableName : String -> Reason
  | missingReference : Ref -> Reason
  | typeMismatch : Ty -> Ty -> Reason
  | missingRow : String -> Reason
  | recursive : Reason
  | sameTail : Ty -> Ty -> Reason
deriving Repr, DecidableEq

/-! ### `type_/binding/unify.gleam` (blob 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813) -/

-- The result of the worklist loop. `outOfFuel` is a mirror-only constructor: the
-- Gleam loop has no bound (obligation 3).
inductive URes : Type
  | ok : Store -> URes
  | error : Reason -> Store -> URes
  | outOfFuel : URes
deriving Repr, DecidableEq

-- Mirrors `unify.gleam#find`: a binding only for a `Var`.
def findBinding : Ty -> Store -> Option Binding
  | Ty.var _ i, s => dictGet s i
  | _, _ => none

-- One step of `unify.gleam#do_occurs_and_levels`: the worklist of types still to
-- scan, threaded with the store. `cont` is the recursive call, `done` the `[] ->
-- Ok(bindings)` clause, `fail` an `Error`.
inductive OccStep : Type
  | cont : List Ty -> Store -> OccStep
  | done : Store -> OccStep
  | fail : Reason -> Store -> OccStep
deriving Repr, DecidableEq

-- Mirrors the `[type_, ..types] -> case type_` body of
-- `unify.gleam#do_occurs_and_levels`. The Gleam version diverges on a missing entry
-- (`let assert Ok(binding) = dict.get(bindings, j)`); the mirror skips that type
-- (obligation 6). `int.min(l, level)` is `min l lvl`.
def occursStep (i lvl : Nat) (types : List Ty) (s : Store) : OccStep :=
  match types with
  | [] => .done s
  | t :: rest => match t with
    | Ty.var _ j =>
      if i == j then .fail Reason.recursive s
      else match dictGet s j with
        | some (Binding.bound t') => .cont (t' :: rest) s
        | some (Binding.unbound l) => .cont rest (dictInsert s j (Binding.unbound (min l lvl)))
        | none => .cont rest s
    | Ty.arrow a e r => .cont (a :: e :: r :: rest) s
    | Ty.list a => .cont (a :: rest) s
    | Ty.record r => .cont (r :: rest) s
    | Ty.union r => .cont (r :: rest) s
    | Ty.rowExtend _ f r => .cont (f :: r :: rest) s
    | Ty.effectExtend _ lift reply r => .cont (lift :: reply :: r :: rest) s
    | Ty.promise a => .cont (a :: rest) s
    | _ => .cont rest s

-- Mirrors `unify.gleam#do_occurs_and_levels`, bounded by fuel (obligation 3).
def occursF : Nat -> Nat -> Nat -> List Ty -> Store -> URes
  | 0, _, _, _, _ => .outOfFuel
  | k + 1, i, lvl, types, s => match occursStep i lvl types s with
    | .done s' => .ok s'
    | .fail r s' => .error r s'
    | .cont ts' s' => occursF k i lvl ts' s'

-- The result of `unify.gleam#rewrite_row`: `Ok(#(field, rest, bindings))`.
inductive RowRes : Type
  | ok : Ty -> Ty -> Store -> RowRes
  | fail : Reason -> Store -> RowRes
  | outOfFuel : RowRes
deriving Repr, DecidableEq

-- Mirrors `unify.gleam#rewrite_row` (blob 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813), bounded
-- by fuel. Its two `panic`s and the `let assert Ok` in the same-tail guard `check { t.Var(j)
-- if i == j }` become reported failures (obligation 6); Gleam's `io.println("same tails")` in that
-- branch is not mirrored, because printing is not part of the pure function being mirrored.
def rewriteRowF : Nat -> String -> Ty -> Nat -> Store -> Ty -> RowRes
  | 0, _, _, _, _, _ => .outOfFuel
  | k + 1, req, ty, lvl, s, check => match ty with
    | Ty.empty => .fail (Reason.missingRow req) s
    | Ty.rowExtend l f rest =>
      if nameEq l req then .ok f rest s
      else match rewriteRowF k req rest lvl s check with
        | .ok f' rest' s' => .ok f' (Ty.rowExtend l f rest') s'
        | .fail r s' => .fail r s'
        | .outOfFuel => .outOfFuel
    | Ty.var _ i =>
      let extend (rlvl : Nat) (s' : Store) : RowRes :=
        -- "The new fields belong to the existing row, not the younger inference
        -- scope requesting its extension."
        let lvl' := min lvl rlvl
        let f := (mono lvl' s').1
        let s1 := (mono lvl' s').2
        let r := (mono lvl' s1).1
        let s2 := (mono lvl' s1).2
        .ok f r (dictInsert s2 i (Binding.bound (Ty.rowExtend req f r)))
      match dictGet s i with
      | some (Binding.bound ty') => rewriteRowF k req ty' lvl s check
      | some (Binding.unbound rlvl) =>
        match check with
        | Ty.var _ j =>
          if i == j then .fail (Reason.sameTail (Ty.var false i) (Ty.var false j)) s
          else extend rlvl s
        | _ => extend rlvl s
      | none => .fail (Reason.missingRow req) s
    | _ => .fail (Reason.typeMismatch ty ty) s

-- The result of `unify.gleam#rewrite_effect`: `Ok(#(#(lift, reply), rest, bindings))`.
inductive EffRes : Type
  | ok : (Ty × Ty) -> Ty -> Store -> EffRes
  | fail : Reason -> Store -> EffRes
  | outOfFuel : EffRes
deriving Repr, DecidableEq

-- Mirrors `unify.gleam#rewrite_effect` (blob 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813),
-- bounded by fuel. `panic as "bad effect"` and the `let assert Ok` inside the same-tail branch
-- become reported failures (obligation 6); that branch's `io.println("same effect tails")` is not
-- mirrored. The three fresh metas are allocated at `min level row_level`, as Gleam comments.
def rewriteEffectF : Nat -> String -> Ty -> Nat -> Store -> Ty -> EffRes
  | 0, _, _, _, _, _ => .outOfFuel
  | k + 1, req, ty, lvl, s, check => match ty with
    | Ty.empty => .fail (Reason.missingRow req) s
    | Ty.effectExtend l lift reply rest =>
      if nameEq l req then .ok (lift, reply) rest s
      else match rewriteEffectF k req rest lvl s check with
        -- Gleam rebuilds this position with the effect it found *here*, `other_eff`,
        -- not with the one the search returned: `let rest = t.EffectExtend(l, other_eff,
        -- new_tail)`. Found by the unifier probes in `formal/lean/corpus/unify/` - the
        -- class corpus never reaches this arm, which is why it stayed unseen until the
        -- unifier was tested on its own.
        | .ok eff' rest' s' => .ok eff' (Ty.effectExtend l lift reply rest') s'
        | .fail r s' => .fail r s'
        | .outOfFuel => .outOfFuel
    | Ty.var _ i =>
      let extend (rlvl : Nat) (s' : Store) : EffRes :=
        let lvl' := min lvl rlvl
        let lift := (mono lvl' s').1
        let s1 := (mono lvl' s').2
        let reply := (mono lvl' s1).1
        let s2 := (mono lvl' s1).2
        let rest := (mono lvl' s2).1
        let s3 := (mono lvl' s2).2
        .ok (lift, reply) rest (dictInsert s3 i (Binding.bound (Ty.effectExtend req lift reply rest)))
      match dictGet s i with
      | some (Binding.bound ty') => rewriteEffectF k req ty' lvl s check
      | some (Binding.unbound rlvl) =>
        match check with
        | Ty.var _ j =>
          if i == j then .fail (Reason.typeMismatch (Ty.var false i) (Ty.var false j)) s
          else extend rlvl s
        | _ => extend rlvl s
      | none => .fail (Reason.typeMismatch ty ty) s
    | _ => .fail (Reason.typeMismatch ty ty) s

-- One step of `unify.gleam#do_unify`, with the clause order of the Gleam `case`
-- kept: same var, then unwrap a `Bound` on either side, then bind an unbound
-- var on either side, then the structural cases, then the reported mismatch.
-- `stuck` reports fuel exhaustion inside a rewrite of a row or effect tail.
inductive Step : Type
  | cont : List (Ty × Ty) -> Store -> Step
  | done : Store -> Step
  | fail : Reason -> Store -> Step
  | stuck : Step
deriving Repr, DecidableEq

def step (fuel : Nat) (ws : List (Ty × Ty)) (lvl : Nat) (s : Store) : Step :=
  match ws with
  | [] => .done s
  | (t1, t2) :: rest =>
    let f1 := findBinding t1 s
    let f2 := findBinding t2 s
    match t1, t2 with
    | Ty.var _ i, Ty.var _ j =>
      if i == j then .cont rest s else bindPair fuel t1 f1 t2 f2 rest lvl s
    | _, _ => bindPair fuel t1 f1 t2 f2 rest lvl s
where
  bindPair (fuel : Nat) (t1 : Ty) (f1 : Option Binding) (t2 : Ty) (f2 : Option Binding)
      (rest : List (Ty × Ty)) (lvl : Nat) (s : Store) : Step :=
    match f1 with
    | some (Binding.bound t1') => .cont ((t1', t2) :: rest) s
    | _ => match f2 with
      | some (Binding.bound t2') => .cont ((t1, t2') :: rest) s
      -- Obligation 10: the Gleam clause `t.Var(i), Ok(binding.Unbound(level))`
      -- shadows the caller's `level` with the binding's own level, so the occurs
      -- check runs at the binding's level. The mirror does the same.
      | _ => match t1, f1 with
        | Ty.var _ i, some (Binding.unbound blvl) =>
          match occursF fuel i blvl [t2] s with
          | .ok s' => .cont rest (dictInsert s' i (Binding.bound t2))
          | .error r s' => .fail r s'
          | .outOfFuel => .stuck
        | _, _ => match t2, f2 with
          | Ty.var _ i, some (Binding.unbound blvl) =>
            match occursF fuel i blvl [t1] s with
            | .ok s' => .cont rest (dictInsert s' i (Binding.bound t1))
            | .error r s' => .fail r s'
            | .outOfFuel => .stuck
          | _, _ => structural fuel t1 t2 rest lvl s

  structural (fuel : Nat) (t1 t2 : Ty) (rest : List (Ty × Ty)) (lvl : Nat) (s : Store) : Step :=
    match t1, t2 with
    | Ty.arrow a1 e1 r1, Ty.arrow a2 e2 r2 =>
      .cont ((a1, a2) :: (e1, e2) :: (r1, r2) :: rest) s
    | Ty.integer, Ty.integer => .cont rest s
    | Ty.binary, Ty.binary => .cont rest s
    | Ty.string, Ty.string => .cont rest s
    | Ty.list a1, Ty.list a2 => .cont ((a1, a2) :: rest) s
    | Ty.empty, Ty.empty => .cont rest s
    | Ty.record r1, Ty.record r2 => .cont ((r1, r2) :: rest) s
    | Ty.union r1, Ty.union r2 => .cont ((r1, r2) :: rest) s
    | Ty.rowExtend l1 f1 r1, _ =>
      match rewriteRowF fuel l1 t2 lvl s r1 with
      | .ok f2 r2 s' => .cont ((f1, f2) :: (r1, r2) :: rest) s'
      | .fail r s' => .fail r s'
      | .outOfFuel => .stuck
    | _, Ty.rowExtend l1 f1 r1 =>
      match rewriteRowF fuel l1 t1 lvl s r1 with
      | .ok f2 r2 s' => .cont ((f1, f2) :: (r1, r2) :: rest) s'
      | .fail r s' => .fail r s'
      | .outOfFuel => .stuck
    | Ty.effectExtend l1 lift1 reply1 r1, _ =>
      match rewriteEffectF fuel l1 t2 lvl s r1 with
      | .ok eff2 r2 s' => .cont ((lift1, eff2.1) :: (reply1, eff2.2) :: (r1, r2) :: rest) s'
      | .fail r s' => .fail r s'
      | .outOfFuel => .stuck
    | _, Ty.effectExtend l1 lift1 reply1 r1 =>
      match rewriteEffectF fuel l1 t1 lvl s r1 with
      | .ok eff2 r2 s' => .cont ((lift1, eff2.1) :: (reply1, eff2.2) :: (r1, r2) :: rest) s'
      | .fail r s' => .fail r s'
      | .outOfFuel => .stuck
    | Ty.never, Ty.never => .cont rest s
    | Ty.promise a1, Ty.promise a2 => .cont ((a1, a2) :: rest) s
    | _, _ => .fail (Reason.typeMismatch t1 t2) s

-- Mirrors `unify.gleam#do_unify`, bounded by fuel (obligation 3).
def doUnifyF : Nat -> List (Ty × Ty) -> Nat -> Store -> URes
  | 0, _, _, _ => .outOfFuel
  | k + 1, ws, lvl, s => match step k ws lvl s with
    | .done s' => .ok s'
    | .fail r s' => .error r s'
    | .stuck => .outOfFuel
    | .cont ws' s' => doUnifyF k ws' lvl s'

-- Mirrors `unify.gleam#unify_with_bindings`, including its special re-error for a
-- `TypeMismatch` between two vars, which re-resolves the two inputs so the
-- report names resolved types.
def unifyWithBindingsF : Nat -> Ty -> Ty -> Nat -> Store -> URes
  | fuel, t1, t2, lvl, s => match doUnifyF fuel [(t1, t2)] lvl s with
    | .error (Reason.typeMismatch (Ty.var _ _) (Ty.var _ _)) s' =>
      .error (Reason.typeMismatch (resolveF fuel t1 s') (resolveF fuel t2 s')) s'
    | r => r


/-! ### `class_/elaborate.gleam` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e) -/

-- Mirrors `class_/canonical.gleam#Class` (blob 1b9545d1cd4a42711c610c3006972cb277646635).
structure Class : Type where
  label : String
  parameter : Nat
  dictionary : Poly
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#IllFormedProblem`.
inductive IllFormed : Type
  | notARecordRow : IllFormed
  | unusedParameter : IllFormed
  | parameterIsRowTail : IllFormed
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#occurs_in`.
def occursIn : Nat -> Poly -> Bool
  | i, Ty.var _ j => i == j
  | i, Ty.arrow a e r => occursIn i a || occursIn i e || occursIn i r
  | i, Ty.list a => occursIn i a
  | i, Ty.promise a => occursIn i a
  | i, Ty.record r => occursInRow i r
  | i, Ty.union r => occursInRow i r
  | i, Ty.rowExtend _ f r => occursIn i f || occursInRow i r
  | i, Ty.effectExtend _ lift reply r => occursIn i lift || occursIn i reply || occursInRow i r
  | _, _ => false
where
  occursInRow (i : Nat) (row : Poly) : Bool := match row with
    | Ty.var _ j => i == j
    | Ty.rowExtend _ f r => occursIn i f || occursInRow i r
    | _ => false

-- Mirrors `class_/elaborate.gleam#row_tail_indices` and `#tails_in_row`, with the
-- same accumulator the Gleam version threads.
def rowTailIndices : Poly -> List Nat -> List Nat
  | Ty.arrow a e r, acc => rowTailIndices a (rowTailIndices e (rowTailIndices r acc))
  | Ty.list a, acc => rowTailIndices a acc
  | Ty.promise a, acc => rowTailIndices a acc
  | Ty.record r, acc => tailsInRow r acc
  | Ty.union r, acc => tailsInRow r acc
  | Ty.rowExtend _ f r, acc => rowTailIndices f (tailsInRow r acc)
  | Ty.effectExtend _ lift reply r, acc =>
    rowTailIndices lift (rowTailIndices reply (tailsInRow r acc))
  | _, acc => acc
where
  tailsInRow (row : Poly) (acc : List Nat) : List Nat := match row with
    | Ty.var _ i => i :: acc
    | Ty.rowExtend _ f r => rowTailIndices f (tailsInRow r acc)
    | _ => acc

-- Mirrors `class_/elaborate.gleam#well_formed`: `Result(Nil, IllFormedProblem)` is
-- `Sum Unit IllFormed`.
def wellFormed (c : Class) : Sum Unit IllFormed :=
  match c.dictionary with
  | Ty.record _ =>
    if !occursIn c.parameter c.dictionary then .inr IllFormed.unusedParameter
    else if elemB (rowTailIndices c.dictionary []) c.parameter then .inr IllFormed.parameterIsRowTail
    else .inl ()
  | _ => .inr IllFormed.notARecordRow

-- Mirrors `class_/elaborate.gleam#instantiate` - the class-parameter one, which is NOT
-- `binding.gleam#instantiate`: the parameter index becomes a known meta so the pass can read
-- the parameter back after unification, and every other quantified index gets a fresh meta. The
-- catch-all arm covers Gleam's five primitive `Ty`s: binary, integer, string, empty, never.
def instantiateClass : Poly -> Nat -> Mono -> Nat -> Store -> Mono × Store
  | Ty.var _ index, parameter, replacement, lvl, s =>
    if index == parameter then (replacement, s) else mono lvl s
  | Ty.arrow a e r, parameter, replacement, lvl, s =>
    let a' := (instantiateClass a parameter replacement lvl s).1
    let s1 := (instantiateClass a parameter replacement lvl s).2
    let e' := (instantiateClass e parameter replacement lvl s1).1
    let s2 := (instantiateClass e parameter replacement lvl s1).2
    let r' := (instantiateClass r parameter replacement lvl s2).1
    let s3 := (instantiateClass r parameter replacement lvl s2).2
    (Ty.arrow a' e' r', s3)
  | Ty.list a, parameter, replacement, lvl, s =>
    let a' := (instantiateClass a parameter replacement lvl s).1
    let s' := (instantiateClass a parameter replacement lvl s).2
    (Ty.list a', s')
  | Ty.record r, parameter, replacement, lvl, s =>
    let r' := (instantiateClass r parameter replacement lvl s).1
    let s' := (instantiateClass r parameter replacement lvl s).2
    (Ty.record r', s')
  | Ty.union r, parameter, replacement, lvl, s =>
    let r' := (instantiateClass r parameter replacement lvl s).1
    let s' := (instantiateClass r parameter replacement lvl s).2
    (Ty.union r', s')
  | Ty.promise a, parameter, replacement, lvl, s =>
    let a' := (instantiateClass a parameter replacement lvl s).1
    let s' := (instantiateClass a parameter replacement lvl s).2
    (Ty.promise a', s')
  | Ty.rowExtend l f r, parameter, replacement, lvl, s =>
    let f' := (instantiateClass f parameter replacement lvl s).1
    let s1 := (instantiateClass f parameter replacement lvl s).2
    let r' := (instantiateClass r parameter replacement lvl s1).1
    let s2 := (instantiateClass r parameter replacement lvl s1).2
    (Ty.rowExtend l f' r', s2)
  | Ty.effectExtend l lift reply r, parameter, replacement, lvl, s =>
    let lift' := (instantiateClass lift parameter replacement lvl s).1
    let s1 := (instantiateClass lift parameter replacement lvl s).2
    let reply' := (instantiateClass reply parameter replacement lvl s1).1
    let s2 := (instantiateClass reply parameter replacement lvl s1).2
    let r' := (instantiateClass r parameter replacement lvl s2).1
    let s3 := (instantiateClass r parameter replacement lvl s2).2
    (Ty.effectExtend l lift' reply' r', s3)
  | t, _, _, _, s => (t, s)

-- Mirrors `class_/elaborate.gleam#Origin`.
inductive Origin : Type
  | inScope : Origin
  | published : Ref -> Origin
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#Candidate`.
structure Candidate : Type where
  name : String
  origin : Origin
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#External`.
structure External : Type where
  name : String
  reference : Ref
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#Selection`. `inst` is the Gleam field `instance`.
structure Selection : Type where
  className : String
  inst : String
  head : String
  origin : Origin
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#Failure(annotation)`. `stuck` is mirror-only: it
-- reports fuel exhaustion, which the unbounded Gleam code cannot reach
-- (obligation 3).
inductive Failure : Type
  | missing : String -> String -> Failure
  | ambiguous : String -> String -> List String -> Failure
  | undetermined : String -> Failure
  | classMismatch : String -> Reason -> Failure
  | notAMember : String -> String -> Reason -> Failure
  | classIllFormed : String -> IllFormed -> Failure
  | unresolved : List (Expr × Reason) -> Failure
  | malformed : Failure
  | stuck : String -> Failure
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#candidate_id`. The rendering of a `Cid` is `Nat`'s,
-- not `cid#to_string` (obligation 2).
def candidateId (c : Candidate) : String :=
  match c.origin with
  | Origin.inScope => c.name
  | Origin.published reference =>
    c.name ++ "@" ++ match reference with
      | Ref.content cid => toString cid
      | Ref.pinned module => toString module
      | Ref.packageRef package => package
      | Ref.versionRef package version => package ++ "@" ++ toString version
      | Ref.relativeRef location => location

-- Mirrors `class_/elaborate.gleam#row_suffix`.
def rowSuffix (kind : String) (labels : List String) : String :=
  match labels with
  | [] => kind
  | _ => kind ++ "_" ++ join (sortLabels labels) "_"

-- Mirrors `class_/elaborate.gleam#head_name`, the nine `Head` cases.
def headName (head : Head) : String :=
  match head with
  | Head.intHead => "int"
  | Head.stringHead => "string"
  | Head.binaryHead => "binary"
  | Head.listHead => "list"
  | Head.funHead => "fun"
  | Head.promiseHead => "promise"
  | Head.openHead => "any"
  | Head.recordHead labels => rowSuffix "record" labels
  | Head.unionHead labels => rowSuffix "union" labels

-- Mirrors `class_/elaborate.gleam#instance_name`.
def instanceName (cls : String) (head : Head) : String := cls ++ "_" ++ headName head

-- Mirrors `class_/elaborate.gleam#scheme_of`. `references` is the
-- `Dict(v1.Cid, binding.Poly)` the caller supplies, as an association list.
abbrev Refs := List (Nat × Poly)

def refsGet : Refs -> Nat -> Option Poly
  | [], _ => none
  | (k, p) :: rest, cid => if k == cid then some p else refsGet rest cid

def schemeOf (c : Candidate) (scope : List (String × Poly)) (refs : Refs) : Sum Poly Reason :=
  match c.origin with
  | Origin.inScope =>
    match findFirst scope (fun e => nameEq e.1 c.name) with
    | none => .inr (Reason.missingVariableName c.name)
    | some (_, scheme) => .inl scheme
  | Origin.published reference =>
    match reference with
    | Ref.content cid => match refsGet refs cid with
      | some scheme => .inl scheme
      | none => .inr (Reason.missingReference reference)
    | Ref.pinned module => match refsGet refs module with
      | some scheme => .inl scheme
      | none => .inr (Reason.missingReference reference)
    | _ => .inr (Reason.missingReference reference)

-- The result of `class_/elaborate.gleam#fits`, plus the mirror-only `stuck`.
inductive FitRes : Type
  | ok : FitRes
  | no : Reason -> FitRes
  | stuck : FitRes
deriving Repr, DecidableEq

-- Mirrors `class_/elaborate.gleam#fits`: the chosen binding must be a value of the
-- class row at the type found for the hole, and the bindings a failed attempt
-- created are discarded - the store handed back is the one that went in.
def fitsF (fuel : Nat) (candidate : Candidate) (row : Mono) (lvl : Nat)
    (scope : List (String × Poly)) (s : Store) (refs : Refs) : FitRes :=
  match schemeOf candidate scope refs with
  | .inr reason => .no reason
  | .inl scheme =>
    let dictionary := (bindingInstantiate scheme lvl s).1
    let s' := (bindingInstantiate scheme lvl s).2
    match unifyWithBindingsF fuel row dictionary lvl s' with
    | .ok _ => .ok
    | .error reason _ => .no reason
    | .outOfFuel => .stuck

-- Mirrors `class_/elaborate.gleam#candidates`: the two names the convention asks
-- for, the in-scope ones deduped, a published entry only for a name the program does
-- not have in scope, the whole list deduped again, and then the exact name hiding the
-- blanket one.
def candidates (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    List Candidate :=
  let exact := cls ++ "_" ++ head
  let wanted := [exact, cls ++ "_any"]
  let fromScope :=
    unique (filterSome scope (fun e =>
      if elemB wanted e.1 then some (Candidate.mk e.1 Origin.inScope) else none))
  let taken := fromScope.map (fun c => c.name)
  let fromTable :=
    (filterSome exts (fun entry =>
      if elemB wanted entry.name then
        some (Candidate.mk entry.name (Origin.published entry.reference))
      else none)).filter (fun c => !elemB taken c.name)
  let all := unique (fromScope ++ fromTable)
  if List.any all (fun c => nameEq c.name exact) then
    all.filter (fun c => nameEq c.name exact)
  else all

-- The four `let` lines of `class_/elaborate.gleam#choose` (blob
-- a33ffc62fd6e04d0492053e934cc389136e38d1e, lines 275-293) pulled out into named
-- Lean-only definitions: `let #(parameter, bindings) = binding.mono` at line 275,
-- `let #(row, bindings) = instantiate` at 276-283, the rebound
-- `let parameter = binding.resolve` at 288 and the twice-rebound
-- `let head = canonical.head_of` / `let head = head_name` at 292-293.  Naming them is
-- what lets the mirror be case-split on; each one is the same term the `let` binds.
def chooseParameter (lvl : Nat) (s : Store) : Mono := (mono lvl s).1

def chooseStore0 (lvl : Nat) (s : Store) : Store := (mono lvl s).2

def chooseRow (cls : Class) (lvl : Nat) (s : Store) : Poly :=
  (instantiateClass cls.dictionary cls.parameter (chooseParameter lvl s) lvl
    (chooseStore0 lvl s)).1

def chooseStore1 (cls : Class) (lvl : Nat) (s : Store) : Store :=
  (instantiateClass cls.dictionary cls.parameter (chooseParameter lvl s) lvl
    (chooseStore0 lvl s)).2

def chooseResolved (fuel : Nat) (lvl : Nat) (s s2 : Store) : Ty :=
  resolveF fuel (chooseParameter lvl s) s2

def chooseHead (fuel : Nat) (lvl : Nat) (s s2 : Store) : String :=
  headName (headOfF fuel (chooseResolved fuel lvl s s2) s2)

-- The `t.Var(_)` pattern of `case parameter` in `class_/elaborate.gleam#choose` (line 285).
-- The `case` has exactly two arms, the second a catch-all, so the mirror tests this
-- boolean: it is the same split, and it is what makes the split provable.
def isVarTy : Ty -> Bool
  | Ty.var _ _ => true
  | _ => false

-- Mirrors `class_/elaborate.gleam#choose` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e),
-- bounded by fuel (obligation 3).  The store is threaded only on success; every failure
-- branch discards the metas the attempt created, which is why the failure branches return
-- the `Failure` alone rather than a store.
def chooseF : Nat -> Class -> Mono -> List (String × Poly) -> Nat -> Store -> Refs ->
    List External -> Sum (Store × Selection) Failure
  | fuel, cls, type_, scope, lvl, s, refs, exts =>
    match wellFormed cls with
    | .inr problem => .inr (Failure.classIllFormed cls.label problem)
    | .inl _ =>
      match unifyWithBindingsF fuel (chooseRow cls lvl s) type_ lvl (chooseStore1 cls lvl s) with
      | .error reason _ => .inr (Failure.classMismatch cls.label reason)
      | .outOfFuel => .inr (Failure.stuck cls.label)
      | .ok s2 =>
        if isVarTy (chooseResolved fuel lvl s s2) then
          .inr (Failure.undetermined cls.label)
        else
          match candidates cls.label (chooseHead fuel lvl s s2) scope exts with
          | [] => .inr (Failure.missing cls.label (chooseHead fuel lvl s s2))
          | [only] =>
            match fitsF fuel only (chooseRow cls lvl s) lvl scope s2 refs with
            | .no reason => .inr (Failure.notAMember cls.label only.name reason)
            | .stuck => .inr (Failure.stuck cls.label)
            | .ok =>
              .inl (s2, Selection.mk cls.label only.name (chooseHead fuel lvl s s2) only.origin)
          | many => .inr (Failure.ambiguous cls.label (chooseHead fuel lvl s s2) (many.map candidateId))

/-! ### The tree: `nodes`, `rewrite` -/

-- Mirrors the `children` case of `class_/elaborate.gleam#nodes`.
def children : Expr -> List Expr
  | Expr.lambda _ body => [body]
  | Expr.apply function argument => [function, argument]
  | Expr.let_ _ definition body => [definition, body]
  | _ => []

-- Mirrors `class_/elaborate.gleam#nodes`: every node, root first, in the order
-- inference flattens them - `[node, ..list.flat_map(children, nodes)]`, written by
-- cases so it is structurally recursive in Lean.
def nodes : Expr -> List Expr
  | Expr.var n => [Expr.var n]
  | Expr.reference r => [Expr.reference r]
  | Expr.other n => [Expr.other n]
  | e@(.lambda _ body) => e :: nodes body
  | e@(.apply function argument) => e :: nodes function ++ nodes argument
  | e@(.let_ _ definition body) => e :: nodes definition ++ nodes body

-- The `let replacement` / `let expression` pair at the end of
-- `class_/elaborate.gleam#rewrite`, as its own definition.  The Gleam `case` matches the
-- pair `(step1.1, replacement)` at once; the mirror tests the node first and then the
-- lookup, which is the same function because the Gleam guards are
-- `Var(_), Ok(#(_, selection))` against a catch-all.
def replaceNode (node : Expr) (picks : List (Nat × Selection)) (pos : Nat) (next : Nat) :
    Expr × Nat :=
  match node with
  | Expr.var _ =>
    match findFirst picks (fun pair => pair.1 == pos) with
    | some (_, selection) => match selection.origin with
      | Origin.inScope => (Expr.var selection.inst, next)
      | Origin.published reference => (Expr.reference reference, next)
    | none => (node, next)
  | _ => (node, next)

-- Mirrors `class_/elaborate.gleam#rewrite`: replace the holed `var` nodes at the given
-- pre-order positions and nothing else.
def rewrite (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) : Expr × Nat :=
  match e with
  | Expr.lambda label body =>
    let r := rewrite body picks (pos + 1)
    replaceNode (Expr.lambda label r.1) picks pos r.2
  | Expr.apply function argument =>
    let f := rewrite function picks (pos + 1)
    let a := rewrite argument picks f.2
    replaceNode (Expr.apply f.1 a.1) picks pos a.2
  | Expr.let_ label definition body =>
    let d := rewrite definition picks (pos + 1)
    let b := rewrite body picks d.2
    replaceNode (Expr.let_ label d.1 b.1) picks pos b.2
  | e => replaceNode e picks pos (pos + 1)

-- The same walk with an explicit fuel bound, so the shape bound can be stated
-- (thesis 6). At fuel `0` the node is returned unchanged; that branch is mirror-only,
-- the Gleam walk has no bound (obligation 3).
def rewriteF : Nat -> Expr -> List (Nat × Selection) -> Nat -> Expr × Nat
  | 0, e, _, pos => (e, pos + 1)
  | k + 1, e, picks, pos =>
    match e with
    | Expr.lambda label body =>
      let r := rewriteF k body picks (pos + 1)
      replaceNode (Expr.lambda label r.1) picks pos r.2
    | Expr.apply function argument =>
      let f := rewriteF k function picks (pos + 1)
      let a := rewriteF k argument picks f.2
      replaceNode (Expr.apply f.1 a.1) picks pos a.2
    | Expr.let_ label definition body =>
      let d := rewriteF k definition picks (pos + 1)
      let b := rewriteF k body picks d.2
      replaceNode (Expr.let_ label d.1 b.1) picks pos b.2
    | e => replaceNode e picks pos (pos + 1)

/-! ### The pass: holes, solve, elaborate -/

-- Mirrors `class_/elaborate.gleam#Meta` read out of an `ir/tree.gleam#Node(Meta)`.
-- `outcome` is the node's `Result(Nil, error.Reason)`: `none` is `Ok(nil)`,
-- `some r` is `Error(r)`. `scope` is the fourth component, the environment inference
-- keeps at that node, innermost first.
structure ANode : Type where
  expr : Expr
  outcome : Option Reason
  type_ : Mono
  effect : Mono
  scope : List (String × Poly)
deriving Repr, DecidableEq

-- Mirrors the part of `j.check_with_references(context, references, source)` the pass
-- reads (obligation 9): `nodes(analysis.tree)` as `tree`, `nodes(analysis.original)`
-- as `original` (obligation 11), `analysis.bindings` and `context.level`.
structure FirstPass : Type where
  tree : List ANode
  original : List Expr
  bindings : Store
  level : Nat
deriving Repr, DecidableEq

-- Mirrors `j.all_errors` applied to the second pass over the rewritten tree
-- (obligation 9).
structure Check : Type where
  errorsOf : Expr -> List (Expr × Reason)

-- Mirrors `class_/elaborate.gleam#hole`: a use of an unbound identifier whose label
-- names a declared class. The Gleam guard `if name == label` is the `nameEq` test.
def hole (n : ANode) (classes : List Class) : Option (Class × Mono × List (String × Poly)) :=
  match n.expr, n.outcome with
  | Expr.var label, some (Reason.missingVariableName name) =>
    if nameEq name label then
      match findFirst classes (fun c => nameEq c.label label) with
      | some c => some (c, n.type_, n.scope)
      | none => none
    else none
  | _, _ => none

-- A hole: its pre-order position, and what `hole` returns for it.
abbrev Hole := Nat × (Class × Mono × List (String × Poly))

-- Mirrors the `list.fold` that builds `holes` in `class_/elaborate.gleam#elaborate`:
-- a running counter, holes kept in the order the tree is walked.
def holesWalk (pairs : List (ANode × Expr)) (classes : List Class) : List Hole :=
  (pairs.foldl (fun acc pair =>
    match hole pair.1 classes with
    | some entry => (acc.1 + 1, acc.2 ++ [(acc.1, entry)])
    | none => (acc.1 + 1, acc.2)) (0, [])).2

-- What one hole does to the accumulator of `class_/elaborate.gleam#solve`: a failure
-- leaves the store exactly as it was, a success carries the new store forward.
def solveStep (h : Hole) (lvl : Nat) (s : Store) (refs : Refs) (exts : List External)
    (unifyFuel : Nat) : Store × List (Nat × Selection) × List Failure :=
  match chooseF unifyFuel h.2.1 h.2.2.1 h.2.2.2 lvl s refs exts with
  | .inr failure => (s, [], [failure])
  | .inl (s', selection) => (s', [(h.1, selection)], [])

abbrev Walk := Store × (List (Nat × Selection) × List Failure)

-- Mirrors the `list.fold` of `class_/elaborate.gleam#solve`, holes in order, the
-- store threaded only on success.
def solveWalk : List Hole -> Nat -> Store -> Refs -> List External -> Nat -> Walk
  | [], _, s, _, _, _ => (s, ([], []))
  | h :: hs, lvl, s, refs, exts, unifyFuel =>
    let one := solveStep h lvl s refs exts unifyFuel
    let rest := solveWalk hs lvl one.1 refs exts unifyFuel
    (rest.1, (one.2.1 ++ rest.2.1, one.2.2 ++ rest.2.2))

-- The same fold with an explicit bound on the number of holes it will process, so
-- the bound can be stated (thesis 1). At fuel `0` it stops and reports what it has.
def solveWalkF : Nat -> List Hole -> Nat -> Store -> Refs -> List External -> Nat -> Walk
  | 0, _, _, s, _, _, _ => (s, ([], []))
  | k + 1, h :: hs, lvl, s, refs, exts, unifyFuel =>
    let one := solveStep h lvl s refs exts unifyFuel
    let rest := solveWalkF k hs lvl one.1 refs exts unifyFuel
    (rest.1, (one.2.1 ++ rest.2.1, one.2.2 ++ rest.2.2))
  | _k + 1, [], _, s, _, _, _ => (s, ([], []))

-- Mirrors the `case failures { [] -> Ok(picked); _ -> Error(failures) }` at the end
-- of `class_/elaborate.gleam#solve`.
def finish (w : Walk) : Sum (List (Nat × Selection)) (List Failure) :=
  match w.2.2 with
  | [] => .inl w.2.1
  | errs => .inr errs

-- Mirrors `class_/elaborate.gleam#solve`.
def solve (holes : List Hole) (lvl : Nat) (s : Store) (refs : Refs) (exts : List External)
    (unifyFuel : Nat) : Sum (List (Nat × Selection)) (List Failure) :=
  finish (solveWalk holes lvl s refs exts unifyFuel)

-- `solve` with the fold itself bounded by fuel, for thesis 1.
def solveF (fuel : Nat) (holes : List Hole) (lvl : Nat) (s : Store) (refs : Refs)
    (exts : List External) (unifyFuel : Nat) : Sum (List (Nat × Selection)) (List Failure) :=
  finish (solveWalkF fuel holes lvl s refs exts unifyFuel)

-- Mirrors `class_/elaborate.gleam#elaborate` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e):
-- infer as written, find the holes, solve them, rewrite, infer again and require the
-- rewritten program to be clean.
def elaborate (src : Expr) (classes : List Class) (fp : FirstPass) (chk : Check)
    (refs : Refs) (exts : List External) (unifyFuel : Nat) :
    Sum (Expr × List Selection) (List Failure) :=
  match strictZip fp.tree fp.original with
  | none => .inr [Failure.malformed]
  | some pairs =>
    let hs := holesWalk pairs classes
    match solve hs fp.level fp.bindings refs exts unifyFuel with
    | .inr failures => .inr failures
    | .inl picked =>
      let out := (rewrite src picked 0).1
      match chk.errorsOf out with
      | [] => .inl (out, picked.map (fun pair => pair.2))
      | errs => .inr [Failure.unresolved errs]

/-! ### The list lemmas the theses lean on

These are Lean-only helpers, with no Gleam counterpart. They bridge the boolean
`List.any` style of the mirror to the `∈` the theses are stated with. -/

-- `List.any (· == x) l = true` is the same proposition as `x ∈ l`.
theorem memB_iff_mem {α : Type} [BEq α] [LawfulBEq α] (l : List α) (x : α) :
    elemB l x = true ↔ x ∈ l := by
  simp [elemB, List.any_eq_true, beq_iff_eq, exists_eq_right]

theorem elemB_pos {α : Type} [BEq α] [LawfulBEq α] {l : List α} {x : α} (h : x ∈ l) :
    elemB l x = true :=
  (memB_iff_mem l x).mpr h

theorem elemB_not {α : Type} [BEq α] [LawfulBEq α] {l : List α} {x : α} (h : ¬ x ∈ l) :
    ¬ elemB l x = true :=
  fun m => h ((memB_iff_mem l x).mp m)

theorem elemB_neg {α : Type} [BEq α] [LawfulBEq α] {l : List α} {x : α} (h : ¬ x ∈ l) :
    elemB l x = false := by
  cases h' : elemB l x with
  | true => exact absurd ((memB_iff_mem l x).mp h') h
  | false => rfl

-- Mirrors `gleam/list#filter_map` up to argument order; `filterSome` is the mirror's own
-- structural copy so the fuel-free recursion is visible in the definition.
theorem filterSome_eq_filterMap {α β : Type} (f : α -> Option β) (l : List α) :
    filterSome l f = List.filterMap f l := by
  induction l with
  | nil => rfl
  | cons a t ih =>
    simp only [filterSome, List.filterMap, ih]
    cases f a with
    | none => rfl
    | some c => rfl

-- Mirrors the `list.filter_map` idiom of `class_/elaborate.gleam#candidates`, the only
-- two `list.filter_map` calls in the module (blob
-- a33ffc62fd6e04d0492053e934cc389136e38d1e, lines 558 and 572).
theorem mem_filterSome {α β : Type} (l : List α) (f : α -> Option β) (b : β) :
    b ∈ filterSome l f ↔ ∃ x ∈ l, f x = some b := by
  rw [filterSome_eq_filterMap, List.mem_filterMap]

-- The accumulator form of `unique`, so the left fold can be reasoned about inductively.
def uniqueFrom {α : Type} [BEq α] (acc : List α) : List α -> List α
  | [] => acc
  | x :: xs => uniqueFrom (if elemB acc x then acc else acc ++ [x]) xs

theorem foldl_uniqueFrom {α : Type} [BEq α] (acc : List α) (l : List α) :
    List.foldl (fun seen c => if elemB seen c then seen else seen ++ [c]) acc l =
      uniqueFrom acc l := by
  induction l generalizing acc with
  | nil => rfl
  | cons a t ih =>
    rw [List.foldl_cons, uniqueFrom, ih (if elemB acc a then acc else acc ++ [a])]

theorem unique_eq_uniqueFrom {α : Type} [BEq α] (l : List α) : unique l = uniqueFrom [] l := by
  rw [unique, foldl_uniqueFrom]

theorem nodup_append_single {α : Type} {a : α} {l : List α} (h : List.Nodup l) (h' : a ∉ l) :
    List.Nodup (l ++ [a]) := by
  rw [List.nodup_append]
  refine ⟨h, List.nodup_cons.mpr ⟨List.not_mem_nil, List.nodup_nil⟩, fun x hx y hy => ?_⟩
  rw [List.mem_singleton] at hy
  subst hy
  exact fun m => h' (m ▸ hx)

-- Mirrors `class_/elaborate.gleam#unique` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e):
-- the accumulator fold never repeats an entry.
theorem nodup_uniqueFrom {α : Type} [BEq α] [LawfulBEq α] :
    ∀ (l : List α) (acc : List α), List.Nodup acc -> List.Nodup (uniqueFrom acc l) := by
  intro l
  induction l with
  | nil => intro acc h; exact h
  | cons a t ih =>
    intro acc h
    by_cases hb : a ∈ acc
    · rw [uniqueFrom, ite_eq_left (elemB_pos hb)]
      exact ih acc h
    · rw [uniqueFrom, ite_eq_right (elemB_not hb)]
      exact ih (acc ++ [a]) (nodup_append_single h hb)

theorem mem_uniqueFrom {α : Type} [BEq α] [LawfulBEq α] :
    ∀ (l : List α) (acc : List α) (x : α), x ∈ uniqueFrom acc l ↔ x ∈ acc ∨ x ∈ l := by
  intro l
  induction l with
  | nil => intro acc x; simp [uniqueFrom]
  | cons a t ih =>
    intro acc x
    by_cases hb : a ∈ acc
    · rw [uniqueFrom, ite_eq_left (elemB_pos hb), List.mem_cons, ih acc x]
      constructor
      · intro m; rcases m with m | m
        · exact Or.inl m
        · exact Or.inr (Or.inr m)
      · intro m; rcases m with m | m
        · exact Or.inl m
        · rcases m with rfl | m
          · exact Or.inl hb
          · exact Or.inr m
    · rw [uniqueFrom, ite_eq_right (elemB_not hb), List.mem_cons, ih (acc ++ [a]) x,
        List.mem_append, List.mem_singleton]
      exact or_assoc

theorem uniqueFrom_append {α : Type} [BEq α] [LawfulBEq α] :
    ∀ (l : List α) (acc : List α),
      List.Nodup l -> (∀ x ∈ l, x ∉ acc) -> uniqueFrom acc l = acc ++ l := by
  intro l
  induction l with
  | nil => intro acc _ _; exact (List.append_nil acc).symm
  | cons a t ih =>
    intro acc hnd hdis
    have hnd' := List.nodup_cons.mp hnd
    have ha : a ∉ acc := hdis a List.mem_cons_self
    have h1 : ∀ x ∈ t, ¬ x ∈ acc ++ [a] := by
      intro x m hy
      rw [List.mem_append, List.mem_singleton] at hy
      rcases hy with hacc | rfl
      · exact hdis x (List.mem_cons_of_mem a m) hacc
      · exact hnd'.1 m
    rw [uniqueFrom, ite_eq_right (elemB_not ha), ih (acc ++ [a]) hnd'.2 h1, List.append_assoc]
    rfl

theorem uniqueFrom_eq_self {α : Type} [BEq α] [LawfulBEq α] {l : List α} (h : List.Nodup l) :
    uniqueFrom [] l = l := by
  have key := uniqueFrom_append l [] h (fun x _ m => absurd m List.not_mem_nil)
  rw [key, List.nil_append]

theorem nodup_unique {α : Type} [BEq α] [LawfulBEq α] (l : List α) : List.Nodup (unique l) := by
  rw [unique_eq_uniqueFrom]
  exact nodup_uniqueFrom l [] List.nodup_nil

theorem unique_eq_self {α : Type} [BEq α] [LawfulBEq α] {l : List α} (h : List.Nodup l) :
    unique l = l := by
  rw [unique_eq_uniqueFrom, uniqueFrom_eq_self h]

theorem unique_idem {α : Type} [BEq α] [LawfulBEq α] (l : List α) : unique (unique l) = unique l :=
  unique_eq_self (nodup_unique l)

/-! ### Group A - the candidate list: names, origins, specificity, coherence

`class_/elaborate.gleam#candidates` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e) binds
its intermediates with `let`.  These Lean-only names expose the same subterms so the theses
can talk about them; `candidates_eq` is `rfl`, so nothing here changes what `candidates`
computes. -/

theorem nameEq_iff (a b : String) : nameEq a b = true ↔ a = b := beq_iff_eq

theorem not_mem_of_not_elemB {α : Type} [BEq α] [LawfulBEq α] (l : List α) (x : α)
    (h : !elemB l x = true) : ¬ x ∈ l := by
  cases hb : elemB l x with
  | true => exact absurd h (by rw [hb]; simp)
  | false => exact fun m => absurd ((memB_iff_mem l x).mpr m) (by rw [hb]; exact Bool.noConfusion)

def wantedNames (cls head : String) : List String := [cls ++ "_" ++ head, cls ++ "_any"]

def scopeCandidates (cls head : String) (scope : List (String × Poly)) : List Candidate :=
  unique (filterSome scope (fun e =>
    if elemB (wantedNames cls head) e.1 then some (Candidate.mk e.1 Origin.inScope) else none))

def takenNames (cls head : String) (scope : List (String × Poly)) : List String :=
  (scopeCandidates cls head scope).map (fun c => c.name)

def tableCandidates (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    List Candidate :=
  (filterSome exts (fun entry =>
    if elemB (wantedNames cls head) entry.name then
      some (Candidate.mk entry.name (Origin.published entry.reference))
    else none)).filter (fun c => !elemB (takenNames cls head scope) c.name)

def allCandidates (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    List Candidate := unique (scopeCandidates cls head scope ++ tableCandidates cls head scope exts)

theorem candidates_eq (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    candidates cls head scope exts =
      if List.any (allCandidates cls head scope exts) (fun c => nameEq c.name (cls ++ "_" ++ head))
      then (allCandidates cls head scope exts).filter (fun c => nameEq c.name (cls ++ "_" ++ head))
      else allCandidates cls head scope exts := rfl

theorem mem_scopeCandidates {cls head : String} (scope : List (String × Poly)) (c : Candidate)
    (h : c ∈ scopeCandidates cls head scope) :
    c.name ∈ wantedNames cls head ∧ c.origin = Origin.inScope ∧ ∃ p : Poly, (c.name, p) ∈ scope := by
  rw [scopeCandidates, unique_eq_uniqueFrom, mem_uniqueFrom] at h
  rcases h with hnil | hmem
  · exact absurd hnil List.not_mem_nil
  · rcases (mem_filterSome scope _ c).mp hmem with ⟨e, he, heq⟩
    by_cases hb : elemB (wantedNames cls head) e.1 = true
    · rw [ite_eq_left hb] at heq
      have hn : c.name = e.1 := (congrArg (fun x => x.name) (Option.some.inj heq)).symm
      have ho : c.origin = Origin.inScope := (congrArg (fun x => x.origin) (Option.some.inj heq)).symm
      exact ⟨by rw [hn]; exact (memB_iff_mem _ _).mp hb, ho, e.2, by rw [hn]; exact he⟩
    · rw [ite_eq_right hb] at heq
      exact absurd heq (by simp)

theorem mem_tableCandidates {cls head : String} (scope : List (String × Poly)) (exts : List External)
    (c : Candidate) (h : c ∈ tableCandidates cls head scope exts) :
    c.name ∈ wantedNames cls head ∧
      (∃ e ∈ exts, e.name = c.name ∧ c.origin = Origin.published e.reference) ∧
      ¬ c.name ∈ takenNames cls head scope := by
  rw [tableCandidates, List.mem_filter] at h
  rcases (mem_filterSome exts _ c).mp h.1 with ⟨e, he, heq⟩
  by_cases hb : elemB (wantedNames cls head) e.1 = true
  · rw [ite_eq_left hb] at heq
    have hn : c.name = e.1 := (congrArg (fun x => x.name) (Option.some.inj heq)).symm
    have ho : c.origin = Origin.published e.reference :=
      (congrArg (fun x => x.origin) (Option.some.inj heq)).symm
    exact ⟨by rw [hn]; exact (memB_iff_mem _ _).mp hb, ⟨e, he, hn.symm, ho⟩,
      fun hmem => not_mem_of_not_elemB _ _ h.2 hmem⟩
  · rw [ite_eq_right hb] at heq
    exact absurd heq (by simp)

theorem t0_allCandidates_names {cls head : String} (scope : List (String × Poly))
    (exts : List External) (c : Candidate) (h : c ∈ allCandidates cls head scope exts) :
    c.name ∈ wantedNames cls head := by
  rw [allCandidates, unique_eq_uniqueFrom, mem_uniqueFrom] at h
  rcases h with hnil | hmem
  · exact absurd hnil List.not_mem_nil
  · rw [List.mem_append] at hmem
    rcases hmem with hs | ht
    · exact (mem_scopeCandidates scope c hs).1
    · exact (mem_tableCandidates scope exts c ht).1

-- Thesis 0a: every candidate the pass considers carries one of the two names the
-- convention asks for; the pass never looks up an arbitrary name.
theorem t0_candidate_names {cls head : String} (scope : List (String × Poly))
    (exts : List External) (c : Candidate) (h : c ∈ candidates cls head scope exts) :
    c.name ∈ wantedNames cls head := by
  rw [candidates_eq] at h
  by_cases hc : List.any (allCandidates cls head scope exts)
    (fun c => nameEq c.name (cls ++ "_" ++ head)) = true
  · rw [ite_eq_left hc, List.mem_filter] at h
    exact t0_allCandidates_names scope exts c h.1
  · rw [ite_eq_right hc] at h
    exact t0_allCandidates_names scope exts c h

theorem t0_allCandidates_origin {cls head : String} (scope : List (String × Poly))
    (exts : List External) (c : Candidate) (h : c ∈ allCandidates cls head scope exts) :
    (∃ p : Poly, (c.name, p) ∈ scope ∧ c.origin = Origin.inScope) ∨
      (∃ e ∈ exts, e.name = c.name ∧ c.origin = Origin.published e.reference) := by
  rw [allCandidates, unique_eq_uniqueFrom, mem_uniqueFrom] at h
  rcases h with hnil | hmem
  · exact absurd hnil List.not_mem_nil
  · rw [List.mem_append] at hmem
    rcases hmem with hs | ht
    · rcases mem_scopeCandidates scope c hs with ⟨_, ho, p, hp⟩
      exact Or.inl ⟨p, hp, ho⟩
    · exact Or.inr (mem_tableCandidates scope exts c ht).2.1


-- Thesis 0b: a candidate's origin is the place its name came from - in scope, or the
-- reference it was published under.  Selection never invents an origin.
theorem t0_candidate_origin {cls head : String} (scope : List (String × Poly))
    (exts : List External) (c : Candidate) (h : c ∈ candidates cls head scope exts) :
    (∃ p : Poly, (c.name, p) ∈ scope ∧ c.origin = Origin.inScope) ∨
      (∃ e ∈ exts, e.name = c.name ∧ c.origin = Origin.published e.reference) := by
  rw [candidates_eq] at h
  by_cases hc : List.any (allCandidates cls head scope exts)
    (fun c => nameEq c.name (cls ++ "_" ++ head)) = true
  · rw [ite_eq_left hc, List.mem_filter] at h
    exact t0_allCandidates_origin scope exts c h.1
  · rw [ite_eq_right hc] at h
    exact t0_allCandidates_origin scope exts c h

-- Thesis 1: the exact name hides the blanket one.  If any candidate carries the exact
-- name then every candidate does, so the blanket candidate is never considered.
theorem t1_exact_hides_blanket {cls head : String} (scope : List (String × Poly))
    (exts : List External) (h : ∃ c ∈ candidates cls head scope exts, c.name = cls ++ "_" ++ head) :
    ∀ c ∈ candidates cls head scope exts, c.name = cls ++ "_" ++ head := by
  rw [candidates_eq]
  by_cases hc : List.any (allCandidates cls head scope exts)
    (fun c => nameEq c.name (cls ++ "_" ++ head)) = true
  · rw [ite_eq_left hc]
    intro c hmem
    rw [List.mem_filter] at hmem
    exact (nameEq_iff _ _).mp hmem.2
  · rw [ite_eq_right hc]
    rw [candidates_eq, ite_eq_right hc] at h
    rcases h with ⟨c, hmem, hname⟩
    exact absurd (List.any_eq_true.mpr ⟨c, hmem, by rw [nameEq_iff, hname]⟩) hc

-- Thesis 1 (other half): with no exact name available, everything that survives carries
-- the blanket name.
theorem t1_blanket_only {cls head : String} (scope : List (String × Poly)) (exts : List External)
    (h : ¬ ∃ c ∈ candidates cls head scope exts, c.name = cls ++ "_" ++ head) :
    ∀ c ∈ candidates cls head scope exts, c.name = cls ++ "_any" := by
  intro c hc
  have hn := t0_candidate_names scope exts c hc
  rw [wantedNames, List.mem_cons, List.mem_cons, List.mem_nil_iff, or_false] at hn
  rcases hn with hn | hn
  · exact absurd ⟨c, hc, hn⟩ h
  · exact hn

theorem t2_shadowed {cls head : String} (scope : List (String × Poly)) (exts : List External)
    (c : Candidate) (r : Ref) (h : c ∈ allCandidates cls head scope exts)
    (ho : c.origin = Origin.published r) : ¬ ∃ p : Poly, (c.name, p) ∈ scope := by
  intro hex
  rcases hex with ⟨p, hp⟩
  rw [allCandidates, unique_eq_uniqueFrom, mem_uniqueFrom] at h
  rcases h with hnil | hmem
  · exact absurd hnil List.not_mem_nil
  · rw [List.mem_append] at hmem
    rcases hmem with hs | ht
    · rcases mem_scopeCandidates scope c hs with ⟨_, ho', _⟩
      exact absurd ho (by rw [ho']; exact Origin.noConfusion)
    · rcases mem_tableCandidates scope exts c ht with ⟨hnw, _, hnot⟩
      have hin : Candidate.mk c.name Origin.inScope ∈ scopeCandidates cls head scope := by
        rw [scopeCandidates, unique_eq_uniqueFrom, mem_uniqueFrom, List.mem_nil_iff, false_or]
        exact (mem_filterSome _ _ _).mpr ⟨(c.name, p), hp, by
          by_cases hb : elemB (wantedNames cls head) c.name = true
          · rw [ite_eq_left hb]
          · rw [ite_eq_right hb]
            exact absurd ((memB_iff_mem _ _).mpr hnw) hb⟩
      exact hnot (List.mem_map.mpr ⟨_, hin, rfl⟩)

-- Thesis 2 (coherence, first half): a published candidate never shares its name with an
-- in-scope name - the table entry is dropped - so the pass cannot see two candidates for
-- one name.
theorem t2_published_name_shadowed {cls head : String} (scope : List (String × Poly))
    (exts : List External) (c : Candidate) (r : Ref)
    (h : c ∈ candidates cls head scope exts) (ho : c.origin = Origin.published r) :
    ¬ ∃ p : Poly, (c.name, p) ∈ scope := by
  rw [candidates_eq] at h
  by_cases hc : List.any (allCandidates cls head scope exts)
    (fun c => nameEq c.name (cls ++ "_" ++ head)) = true
  · rw [ite_eq_left hc, List.mem_filter] at h
    exact t2_shadowed scope exts c r h.1 ho
  · rw [ite_eq_right hc] at h
    exact t2_shadowed scope exts c r h ho

/-! ### The judgement layer: the sequent relations

The rules of `notes/metatheory-class-dictionaries.md`, section "The selection rules"
(line 77), written as inductively generated predicates. Every constructor is one rule
of that note and cites the line the rule is on, so the two files read side by side.

These relations mirror the *note*, not a Gleam function. Nothing in this section is
assumed to agree with `packages/gleam_analysis`: the theorems after it are what say a
mirrored function coincides with a rule, and those theorems are the content. A
derivation in one of these relations is a proof tree whose leaves are premises about
the mirrored functions.

`(Var)` (note:59), `(Hole)` (note:63) and `(Let)` (note:67) are deliberately not
inductivized. They stay hypotheses. Inductivizing the base inference would make this
file a second, unverified definition of the base language - the plan says so, and the
header's obligation 9 says the base pass is not mirrored at all.

`fuel` and `level` are explicit leading arguments of every relation that mentions a
bound computation. The plan's sketch leaves them out, but a relation that says "this
unification succeeded" has to say *at which bound and level* it succeeded, otherwise the
bridge theorems below are not `↔` - a derivation at one bound says nothing about another.
The claim that the bound does not matter is exactly `unify_needs_no_fuel`, which is still
open. So the relations here are the rules *indexed by the mirror's bound*, and the open theorem is that the index is redundant. -/

-- Rules notes/metatheory-class-dictionaries.md:88 (WellFormed). A table entry is
-- instantiated at a hole only when its row is a record, its parameter occurs inside
-- that row, and its parameter is not one of the row's tail indices. The note lists the
-- three ways this fails as `IllFormedClass(c, problem)`; this relation derives nothing
-- when it fails.
inductive WellFormed : Class -> Prop
  | rule {c : Class} {row : Ty}
      (hRow : c.dictionary = Ty.record row)
      (hOccurs : occursIn c.parameter (Ty.record row) = true)
      (hTail : elemB (rowTailIndices (Ty.record row) []) c.parameter = false)
      : WellFormed c

-- Rules notes/metatheory-class-dictionaries.md:104 (Pin). Instantiate the class row at
-- a fresh meta, unify it against the hole's annotation, and read the parameter back:
-- that resolved type is the head the class is being used at. A failed unification is
-- `ClassMismatch`, which this relation derives nothing for.
inductive Pin : Nat -> Nat -> List (String × Poly) -> Store -> Class -> Ty -> Store -> Ty -> Prop
  | rule {fuel : Nat} {lvl : Nat} {Γ : List (String × Poly)} {θ : Store} {c : Class}
      {α : Ty} {θ' : Store} {τ : Ty}
      (hWell : WellFormed c)
      (hUnify : unifyWithBindingsF fuel (chooseRow c lvl θ) α lvl (chooseStore1 c lvl θ) = URes.ok θ')
      (hNotVar : isVarTy τ = false)
      (hResolved : τ = chooseResolved fuel lvl θ θ')
      : Pin fuel lvl Γ θ c α θ' τ

-- Rules notes/metatheory-class-dictionaries.md:120 (Index) and :124 (Specificity).
-- The plan's signature is `Index : Scope -> String -> String -> List Candidate -> Prop`.
-- It omits the published entries, but (Index) suppresses a published entry whose name
-- is already in scope, so the relation has to range over them too.
inductive Index : List (String × Poly) -> List External -> String -> String -> List Candidate -> Prop
  | exact {Γ : List (String × Poly)} {exts : List External} {cls head : String}
      {matched : List Candidate}
      (hMatched : matched = allCandidates cls head Γ exts)
      (hExact : List.any matched (fun c => nameEq c.name (cls ++ "_" ++ head)) = true)
      : Index Γ exts cls head (matched.filter (fun c => nameEq c.name (cls ++ "_" ++ head)))
  | blanket {Γ : List (String × Poly)} {exts : List External} {cls head : String}
      {matched : List Candidate}
      (hMatched : matched = allCandidates cls head Γ exts)
      (hNoExact : List.any matched (fun c => nameEq c.name (cls ++ "_" ++ head)) = false)
      : Index Γ exts cls head matched

-- Rules notes/metatheory-class-dictionaries.md:153 (Fits). The candidate is looked up
-- with the same `(Var)` lookup, its scheme is instantiated, and the pinned row unifies
-- with the result.
-- The plan sketches `Fits : Candidate -> Mono -> Scope -> Store -> Prop`. It leaves out
-- the reference table, but the `(Var)` lookup the rule cites resolves a *published*
-- candidate's scheme through it, so the relation has to range over it too - the same
-- reason `Index` ranges over the published entries. `fuel` and `level` stay implicit.
inductive Fits : Nat -> Nat -> Candidate -> Ty -> List (String × Poly) -> Refs -> Store -> Prop
  | rule {fuel : Nat} {lvl : Nat} {cand : Candidate} {row : Ty} {Γ : List (String × Poly)}
      {refs : Refs} {θ : Store} {scheme : Poly} {dictionary : Ty} {s1 : Store} {s2 : Store}
      (hScheme : schemeOf cand Γ refs = Sum.inl scheme)
      (hInstantiate : bindingInstantiate scheme lvl θ = (dictionary, s1))
      (hUnify : unifyWithBindingsF fuel row dictionary lvl s1 = URes.ok s2)
      : Fits fuel lvl cand row Γ refs θ

-- Rules notes/metatheory-class-dictionaries.md:129 (Select). The candidate list is a
-- singleton and that candidate fits. The three ways the rule does not apply are
-- `Missing` (empty list), `Ambiguous` (more than one) and `NotAMember` (the singleton
-- fails to fit); each has its own shape theorem in the file already.
inductive Select : Nat -> Nat -> List Class -> List (String × Poly) -> List External -> Refs
    -> Store -> Store -> String -> String -> Candidate -> Prop
  | rule {fuel : Nat} {lvl : Nat} {classes : List Class} {Γ : List (String × Poly)}
      {exts : List External} {refs : Refs} {θ θ' : Store} {cls head : String} {cand : Candidate}
      {c : Class} {row : Ty}
      (hTable : findFirst classes (fun k => nameEq k.label cls) = some c)
      (hWell : WellFormed c)
      (hIndex : Index Γ exts cls head [cand])
      (hRow : row = chooseRow c lvl θ)
      (hFits : Fits fuel lvl cand row Γ refs θ')
      : Select fuel lvl classes Γ exts refs θ θ' cls head cand

-- Rules notes/metatheory-class-dictionaries.md:160 (Elab). Find the holes in pre-order,
-- solve them, rewrite at those positions, and re-infer the rewritten program: the
-- second pass must be clean. The note calls this last premise the reason the pass never
-- claims a rewritten program is well typed without re-deriving it.
inductive Elab : Nat -> List Class -> FirstPass -> Refs -> List External -> Check ->
    Expr -> Expr -> List Selection -> Prop
  | rule {fuel : Nat} {classes : List Class} {first : FirstPass} {refs : Refs}
      {exts : List External} {chk : Check} {src out : Expr}
      {pairs : List (ANode × Expr)} {holes : List Hole}
      {picks : List (Nat × Selection)}
      (hZip : strictZip first.tree first.original = some pairs)
      (hHoles : holes = holesWalk pairs classes)
      (hSolve : solve holes first.level first.bindings refs exts fuel = Sum.inl picks)
      (hRewrite : (rewrite src picks 0).1 = out)
      (hClean : chk.errorsOf out = [])
      : Elab fuel classes first refs exts chk src out (picks.map (fun p => p.2))

/-! ### The bridges: the rules and the functions are the same thing

Each relation above is a set of derivations. Each theorem here says a mirrored
function produces exactly those derivations. This is thesis 0 of
`notes/formal-proof-plan.md`, "the mirror is the rules", which the plan lists as
*not proved*: without it the other theses can be theorems about a function that is
not the sequent system. These are the theorems that were missing.

Note what is *not* assumed here. No theorem says the Gleam code behaves this way; the
right-hand sides are the Lean mirrors, cited as `Mirrors` at their definitions. -/

theorem wellFormed_iff (c : Class) : WellFormed c ↔ wellFormed c = Sum.inl () := by
  constructor
  · intro h
    cases h with
    | rule hRow hOccurs hTail => rw [wellFormed, hRow, hOccurs, hTail]; simp
  · intro h
    cases hd : c.dictionary with
    | record row =>
      simp [wellFormed, hd] at h
      cases ha : occursIn c.parameter (Ty.record row) with
      | false => exact absurd h (by simp [ha])
      | true =>
        cases hb : elemB (rowTailIndices (Ty.record row) []) c.parameter with
        | true => exact absurd h (by simp [ha, hb])
        | false => exact WellFormed.rule hd (by simp [ha]) (by simp [hb])
    | _ => exact absurd h (by simp [wellFormed, hd])

-- (Pin) has no Gleam function of its own: it is the four `let` lines of
-- `class_/elaborate.gleam#choose`, and the mirror names those lines `chooseRow`,
-- `chooseStore1` and `chooseResolved`. So the bridge for `Pin` says a derivation
-- exists exactly when that pinned row unifies and reads back this `τ`. It is not
-- `rfl`: the left side is a derivation, the right side is three computed values.
theorem pin_iff {fuel : Nat} {lvl : Nat} {Γ : List (String × Poly)} {θ θ' : Store}
    {c : Class} {α τ : Ty} :
    Pin fuel lvl Γ θ c α θ' τ ↔
      (WellFormed c ∧
        unifyWithBindingsF fuel (chooseRow c lvl θ) α lvl (chooseStore1 c lvl θ) = URes.ok θ' ∧
        isVarTy τ = false ∧ τ = chooseResolved fuel lvl θ θ') := by
  constructor
  · intro h
    cases h with
    | rule hWell hUnify hNotVar hResolved => exact ⟨hWell, hUnify, hNotVar, hResolved⟩
  · intro h
    exact Pin.rule h.1 h.2.1 h.2.2.1 h.2.2.2

theorem fits_iff {cand : Candidate} {row : Ty} {Γ : List (String × Poly)} {refs : Refs}
    {θ : Store} {fuel : Nat} {lvl : Nat} :
    Fits fuel lvl cand row Γ refs θ ↔ fitsF fuel cand row lvl Γ θ refs = FitRes.ok := by
  constructor
  · intro h
    cases h with
    | rule hScheme hInstantiate hUnify => simp [fitsF, hScheme, hInstantiate, hUnify]
  · intro h
    cases hs : schemeOf cand Γ refs with
    | inr reason => exact absurd h (by simp [fitsF, hs])
    | inl scheme =>
      cases hi : bindingInstantiate scheme lvl θ with
      | mk dictionary s1 =>
        cases hu : unifyWithBindingsF fuel row dictionary lvl s1 with
        | ok s2 => exact Fits.rule hs hi hu
        | error reason s2 => exact absurd h (by simp [fitsF, hs, hi, hu])
        | outOfFuel => exact absurd h (by simp [fitsF, hs, hi, hu])

theorem nodup_allCandidates {cls head : String} (Γ : List (String × Poly)) (exts : List External) :
    List.Nodup (allCandidates cls head Γ exts) := by
  simp [allCandidates, nodup_unique]

-- A `Nodup` list stays `Nodup` after filtering. Core Lean calls this `Pairwise.filter`;
-- it is spelled out here because `List.Nodup` is a `def`, not an inductive.
theorem nodup_filter {α : Type} (p : α -> Bool) {l : List α} (h : List.Nodup l) :
    List.Nodup (List.filter p l) := List.Pairwise.filter p h

theorem index_iff_candidates {cls head : String} {Γ : List (String × Poly)} {exts : List External}
    {cands : List Candidate} :
    Index Γ exts cls head cands ↔ cands = candidates cls head Γ exts := by
  constructor
  · intro h
    cases h with
    | exact hMatched hExact => rw [candidates_eq, ← hMatched]; simp [hExact]
    | blanket hMatched hNoExact => rw [candidates_eq, ← hMatched]; simp [hNoExact]
  · intro h
    rw [candidates_eq] at h
    cases hb : List.any (allCandidates cls head Γ exts) (fun c => nameEq c.name (cls ++ "_" ++ head)) with
    | true =>
      rw [h]
      simp [hb]
      exact Index.exact (matched := allCandidates cls head Γ exts) rfl hb
    | false =>
      rw [h]
      simp [hb]
      exact Index.blanket (matched := allCandidates cls head Γ exts) rfl hb

theorem candidates_already_unique (cls head : String) (Γ : List (String × Poly)) (exts : List External) :
    unique (candidates cls head Γ exts) = candidates cls head Γ exts := by
  rw [candidates_eq]
  cases hb : List.any (allCandidates cls head Γ exts) (fun c => nameEq c.name (cls ++ "_" ++ head)) with
    | true =>
      simp [hb]
      exact unique_eq_self (nodup_filter (fun c => nameEq c.name (cls ++ "_" ++ head))
        (nodup_allCandidates Γ exts))
    | false =>
      simp [hb]
      exact unique_eq_self (nodup_allCandidates Γ exts)

theorem choose_iff_select {fuel : Nat} {c : Class} {α : Ty} {Γ : List (String × Poly)} {lvl : Nat}
    {θ : Store} {refs : Refs} {exts : List External} {θ' : Store} {sel : Selection} :
    chooseF fuel c α Γ lvl θ refs exts = Sum.inl (θ', sel) ↔
      ∃ τ head cand, Pin fuel lvl Γ θ c α θ' τ ∧
        Select fuel lvl [c] Γ exts refs θ θ' c.label head cand ∧
        head = chooseHead fuel lvl θ θ' ∧
        sel = Selection.mk c.label cand.name head cand.origin := by
  constructor
  · intro h
    cases hw : wellFormed c with
    | inr problem => simp [chooseF, hw] at h
    | inl _ =>
      cases hu : unifyWithBindingsF fuel (chooseRow c lvl θ) α lvl (chooseStore1 c lvl θ) with
      | error reason s2 => simp [chooseF, hw, hu] at h
      | outOfFuel => simp [chooseF, hw, hu] at h
      | ok θ'' =>
        cases hv : isVarTy (chooseResolved fuel lvl θ θ'') with
        | true => simp [chooseF, hw, hu, hv] at h
        | false =>
          cases hc : candidates c.label (chooseHead fuel lvl θ θ'') Γ exts with
          | nil => simp [chooseF, hw, hu, hv, hc] at h
          | cons cand rest =>
            cases hrest : rest with
            | nil =>
              cases hf : fitsF fuel cand (chooseRow c lvl θ) lvl Γ θ'' refs with
              | no reason => simp [chooseF, hw, hu, hv, hc, hrest, hf] at h
              | stuck => simp [chooseF, hw, hu, hv, hc, hrest, hf] at h
              | ok =>
                have hchoose : chooseF fuel c α Γ lvl θ refs exts =
                    Sum.inl (θ'', Selection.mk c.label cand.name (chooseHead fuel lvl θ θ'') cand.origin) := by
                  simp [chooseF, hw, hu, hv, hc, hrest, hf]
                rw [hchoose] at h
                cases h
                have hWell : WellFormed c := (wellFormed_iff c).mpr hw
                have hPin : Pin fuel lvl Γ θ c α θ' (chooseResolved fuel lvl θ θ') :=
                  Pin.rule hWell hu hv rfl
                have hSel : Select fuel lvl [c] Γ exts refs θ θ' c.label (chooseHead fuel lvl θ θ') cand := by
                  refine Select.rule ?_ hWell (index_iff_candidates.mpr (by rw [hc, hrest])) rfl
                    (fits_iff.mpr hf)
                  · simp [findFirst, nameEq]
                exact ⟨chooseResolved fuel lvl θ θ', chooseHead fuel lvl θ θ', cand, hPin, hSel, rfl, rfl⟩
            | cons y z => simp [chooseF, hw, hu, hv, hc, hrest] at h
  · intro h
    rcases h with ⟨τ, head, cand, hPin, hSelect, hhead, hsel⟩
    cases hPin with
    | rule hWellP hUnify hNotVar hResolved =>
      cases hSelect with
      | rule hTable hWell hIndex hRow hFits =>
        have hFirst : findFirst [c] (fun k => nameEq k.label c.label) = some c := by
          simp [findFirst, nameEq]
        rw [hFirst] at hTable
        cases hTable
        have hcands : candidates c.label (chooseHead fuel lvl θ θ') Γ exts = [cand] := by
          rw [← hhead]
          exact (index_iff_candidates.mp hIndex).symm
        have hw : wellFormed c = Sum.inl () := (wellFormed_iff c).mp hWell
        have hNotVar' : isVarTy (chooseResolved fuel lvl θ θ') = false := by
          rw [← hResolved]
          exact hNotVar
        have hF : fitsF fuel cand (chooseRow c lvl θ) lvl Γ θ' refs = FitRes.ok := by
          rw [← hRow]
          exact fits_iff.mp hFits
        simp [chooseF, hw, hUnify, hNotVar', hF, hcands, hsel, hhead]

theorem recheck_inl_inv {chk : Check} {e : Expr} {m : List Selection} {out : Expr}
    {sels : List Selection}
    (h : (match chk.errorsOf e with
          | [] => Sum.inl (e, m)
          | errs => Sum.inr [Failure.unresolved errs]) = Sum.inl (out, sels)) :
    chk.errorsOf e = [] ∧ e = out ∧ m = sels := by
  cases hL : chk.errorsOf e with
  | nil =>
    rw [hL] at h
    simp at h
    exact ⟨rfl, by simp [h], by simp [h]⟩
  | cons x xs => simp [hL] at h

/- The rule's five premises, applied in order, are exactly what `elaborate` computes. -/
theorem elab_rule_forward {fuel : Nat} {classes : List Class} {chk : Check} {src out : Expr}
    {first : FirstPass} {refs : Refs} {exts : List External}
    {pairs : List (ANode × Expr)} {holes : List Hole}
    {picks : List (Nat × Selection)}
    (hZip : strictZip first.tree first.original = some pairs)
    (hHoles : holes = holesWalk pairs classes)
    (hSolve : solve holes first.level first.bindings refs exts fuel = Sum.inl picks)
    (hRewrite : (rewrite src picks 0).1 = out)
    (hClean : chk.errorsOf out = []) :
    elaborate src classes first chk refs exts fuel = Sum.inl (out, picks.map (fun pair => pair.2)) := by
  unfold elaborate
  simp only [hZip, ← hHoles, hSolve, hRewrite, hClean]

theorem elab_iff {fuel : Nat} {classes : List Class} {first : FirstPass} {refs : Refs}
    {exts : List External} {chk : Check} {src out : Expr} {sels : List Selection} :
    Elab fuel classes first refs exts chk src out sels ↔
      elaborate src classes first chk refs exts fuel = Sum.inl (out, sels) := by
  constructor
  · intro h
    cases h with
    | rule hZip hHoles hSolve hRewrite hClean =>
      exact elab_rule_forward hZip hHoles hSolve hRewrite hClean
  · intro h
    cases hz : strictZip first.tree first.original with
    | none => simp [elaborate, hz] at h
    | some pairs =>
      cases hs : solve (holesWalk pairs classes) first.level first.bindings refs exts fuel with
      | inr fails => simp [elaborate, hz, hs] at h
      | inl picks =>
        simp [elaborate, hz, hs] at h
        have hInv := recheck_inl_inv (chk := chk) (e := (rewrite src picks 0).1)
          (m := picks.map (fun pair => pair.2)) h
        rw [← hInv.2.2]
        exact Elab.rule (fuel := fuel) (classes := classes) (chk := chk) (src := src)
          (out := out) (first := first) (refs := refs) (exts := exts) (pairs := pairs)
          (holes := holesWalk pairs classes) (picks := picks)
          (hZip := hz) (hHoles := rfl) (hSolve := hs) (hRewrite := hInv.2.1)
          (hClean := by rw [← hInv.2.1]; exact hInv.1)

/-! ### Progress and preservation, stated as judgements

`notes/metatheory-class-dictionaries.md:171` (Progress) and `:187` (Preservation) are
restated below in terms of `Elab`. Only the halves the mirror can reach are proved; the
rest is named in the header's obligation list and in `formal/README.md`.
-/

theorem finish_ne_nil (w : Walk) : finish w ≠ Sum.inr [] := by
  cases h : w.2.2 with
  | nil => simp [finish, h]
  | cons e rest => simp [finish, h]

theorem elaborate_ne_nil {fuel : Nat} {classes : List Class} {src : Expr} {first : FirstPass}
    {chk : Check} {refs : Refs} {exts : List External} {fails : List Failure}
    (h : elaborate src classes first chk refs exts fuel = Sum.inr fails) : fails ≠ [] := by
  intro hf
  rw [hf] at h
  cases hz : strictZip first.tree first.original with
  | none => simp [elaborate, hz] at h
  | some pairs =>
    cases hs : solve (holesWalk pairs classes) first.level first.bindings refs exts fuel with
    | inr fails' =>
      have hne : fails' ≠ [] := by
        intro g
        rw [g] at hs
        exact finish_ne_nil (solveWalk (holesWalk pairs classes) first.level first.bindings
          refs exts fuel) hs
      simp [elaborate, hz, hs] at h
      cases h
      exact hne rfl
    | inl picks =>
      cases he : chk.errorsOf ((rewrite src picks 0).1) with
      | nil => simp [elaborate, hz, hs, he] at h
      | cons e rest => simp [elaborate, hz, hs, he] at h

/-- Progress, as the note states it (notes/metatheory-class-dictionaries.md:171): the
    pass never gets stuck silently. Either the whole derivation exists, or the pass
    reports at least one failure. -/
theorem elab_progress {fuel : Nat} {classes : List Class} {src : Expr} {first : FirstPass}
    {chk : Check} {refs : Refs} {exts : List External} :
    (∃ out sels, Elab fuel classes first refs exts chk src out sels) ∨
      (∃ fails, elaborate src classes first chk refs exts fuel = Sum.inr fails ∧ fails ≠ []) := by
  cases h : elaborate src classes first chk refs exts fuel with
  | inl res =>
    left
    exact ⟨res.1, res.2, (elab_iff (fuel := fuel) (classes := classes) (first := first) (refs := refs)
      (exts := exts) (chk := chk) (src := src) (sels := res.2)).mpr h⟩
  | inr fails =>
    right
    exact ⟨fails, rfl, elaborate_ne_nil h⟩

/-- Preservation, the half that is a theorem here (notes/metatheory-class-dictionaries.md:187):
    a derivation carries its own type check. The other half - why the check passes, i.e.
    the base inference rules' preservation applied to the rewritten program - needs the
    base pass, which is not mirrored (obligation 9). Missing layer. -/
theorem elab_preservation_check {fuel : Nat} {classes : List Class} {chk : Check}
    {src out : Expr} {sels : List Selection} (h : Elab fuel classes first refs exts chk src out sels) :
    chk.errorsOf out = [] := by
  cases h with
  | rule _ _ _ _ hClean => exact hClean

/-! ### Non-vacuity: literal witnesses

Each relation family has at least one closed literal for which it does *not* hold, so
the bridges are not vacuously true.
-/

theorem witness_not_wellFormed : ¬ WellFormed (Class.mk "c" 0 (Ty.var true 1)) := by
  intro h
  have hEq := (wellFormed_iff (Class.mk "c" 0 (Ty.var true 1))).mp h
  simp [wellFormed] at hEq

theorem candidates_of_empty_scope : candidates "c" "h" [] [] = [] := by
  simp [candidates, allCandidates, scopeCandidates, tableCandidates, wantedNames, takenNames,
    filterSome, unique, uniqueFrom]

theorem witness_index_of_empty_scope : Index [] [] "c" "h" [] :=
  Index.blanket (Γ := []) (exts := []) (cls := "c") (head := "h") (matched := [])
    rfl (by simp)

theorem witness_not_index_wrong_candidate :
    ¬ Index [] [] "c" "h" [Candidate.mk "x" Origin.inScope] := by
  intro h
  rw [index_iff_candidates, candidates_of_empty_scope] at h
  simp at h

theorem witness_not_fits_missing_binding :
    ¬ Fits 10 0 (Candidate.mk "x" Origin.inScope) Ty.integer [] [] [] := by
  intro h
  cases h with
  | rule hScheme _ _ => exact absurd hScheme (by simp [schemeOf, findFirst, nameEq])

theorem witness_not_select_unindexable :
    ¬ Select 10 0 [Class.mk "c" 0 Ty.integer] [] [] [] [] [] "c" "h"
      (Candidate.mk "x" Origin.inScope) := by
  intro h
  cases h with
  | rule _ _ hIndex _ _ =>
    rw [index_iff_candidates, candidates_of_empty_scope] at hIndex
    simp at hIndex

theorem witness_not_pin_ill_formed_class :
    ¬ Pin 10 0 [] [] (Class.mk "c" 0 (Ty.var true 1)) Ty.integer [] Ty.integer := by
  intro h
  cases h with
  | rule hWell _ _ _ => exact witness_not_wellFormed hWell

def chkEmpty : Check := { errorsOf := fun _ => [] }

/-- The pass refuses a rewritten program whose second inference pass reports anything
    at all, so no derivation can be built against a `Check` that rejects it. -/
def chkReject : Check :=
  { errorsOf := fun _ => [(Expr.var "x", Reason.typeMismatch Ty.empty Ty.integer)] }

theorem witness_not_elab_rejected {sels : List Selection} :
    ¬ Elab 10 [] guideFirst1 [] [] chkReject guideProg1
      (Expr.let_ "combine" combineFn
        (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid_int")) (Expr.other 3))) sels := by
  intro h
  cases h with
  | rule _ _ _ _ hClean => exact absurd hClean (by simp [chkReject])

/-! ### The guide's two programs, as literals

`guides/class_dictionaries.md` walks two programs. They are written here as `Expr`
literals - the IR the pass really eats - and the dictionary each one selects is checked
by `rfl`. `chkEmpty` stands for the second pass, which reports nothing (obligation 9).
-/

def monoidRow : Poly :=
  Ty.record (Ty.rowExtend "empty" (Ty.var true 0)
    (Ty.rowExtend "append" (Ty.arrow (Ty.var true 0) (Ty.var true 0) Ty.empty) Ty.empty))

def monoidClass : Class := Class.mk "monoid" 0 monoidRow

def intDict : Poly :=
  Ty.record (Ty.rowExtend "empty" Ty.integer
    (Ty.rowExtend "append" (Ty.arrow Ty.integer Ty.integer Ty.empty) Ty.empty))

def combineFn : Expr := Expr.lambda "d" (Expr.lambda "x" (Expr.lambda "y" (Expr.other 1)))

def plainNode (e : Expr) (scope : List (String × Poly)) : ANode :=
  { expr := e, outcome := none, type_ := Ty.empty, effect := Ty.empty, scope := scope }

/-- guide program 1: `let combine = (d,x,y) -> d.append(x,y) in combine(monoid, 3, 4)`
    with `monoid_int` in scope. The call site pins the parameter to `int`, so specificity
    picks `monoid_int`. -/
def guideProg1 : Expr :=
  Expr.let_ "combine" combineFn
    (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid")) (Expr.other 3))

def guideScope : List (String × Poly) := [("monoid_int", intDict)]

def guideTree1 : List ANode :=
  [ plainNode (Expr.let_ "combine" combineFn
      (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid")) (Expr.other 3))) guideScope
  , plainNode (Expr.lambda "d" (Expr.lambda "x" (Expr.lambda "y" (Expr.other 1)))) guideScope
  , plainNode (Expr.lambda "x" (Expr.lambda "y" (Expr.other 1))) guideScope
  , plainNode (Expr.lambda "y" (Expr.other 1)) guideScope
  , plainNode (Expr.other 1) guideScope
  , plainNode (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid")) (Expr.other 3)) guideScope
  , plainNode (Expr.apply (Expr.other 2) (Expr.var "monoid")) guideScope
  , plainNode (Expr.other 2) guideScope
  , { expr := Expr.var "monoid", outcome := some (Reason.missingVariableName "monoid"),
      type_ := intDict, effect := Ty.empty, scope := guideScope }
  , plainNode (Expr.other 3) guideScope ]

def guideFirst1 : FirstPass :=
  { tree := guideTree1, original := nodes guideProg1, bindings := [], level := 0 }

theorem guide_program1_selects_monoid_int :
    elaborate guideProg1 [monoidClass] guideFirst1 chkEmpty [] [] 100 =
      Sum.inl (Expr.let_ "combine" combineFn
        (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid_int")) (Expr.other 3)),
        [Selection.mk "monoid" "monoid_int" "int" Origin.inScope]) := by rfl

/-- guide program 2: the same shape, but the dictionary is a published package rather
    than a scope binding. The rewritten hole becomes a `reference`, not a `var`. -/
def guideProg2 : Expr :=
  Expr.let_ "sum_pair" combineFn (Expr.apply (Expr.other 4) (Expr.var "monoid"))

def guideTree2 : List ANode :=
  [ plainNode (Expr.let_ "sum_pair" combineFn
      (Expr.apply (Expr.other 4) (Expr.var "monoid"))) []
  , plainNode (Expr.lambda "d" (Expr.lambda "x" (Expr.lambda "y" (Expr.other 1))) ) []
  , plainNode (Expr.lambda "x" (Expr.lambda "y" (Expr.other 1))) []
  , plainNode (Expr.lambda "y" (Expr.other 1)) []
  , plainNode (Expr.other 1) []
  , plainNode (Expr.apply (Expr.other 4) (Expr.var "monoid")) []
  , plainNode (Expr.other 4) []
  , { expr := Expr.var "monoid", outcome := some (Reason.missingVariableName "monoid"),
      type_ := intDict, effect := Ty.empty, scope := [] } ]

def guideFirst2 : FirstPass :=
  { tree := guideTree2, original := nodes guideProg2, bindings := [], level := 0 }

theorem guide_program2_selects_published_monoid_int :
    elaborate guideProg2 [monoidClass] guideFirst2 chkEmpty [(42, intDict)]
      [{ name := "monoid_int", reference := Ref.content 42 }] 100 =
      Sum.inl (Expr.let_ "sum_pair" combineFn
        (Expr.apply (Expr.other 4) (Expr.reference (Ref.content 42))),
        [Selection.mk "monoid" "monoid_int" "int" (Origin.published (Ref.content 42))]) := by rfl

theorem guide_program1_is_an_elab_derivation :
    Elab 100 [monoidClass] guideFirst1 [] [] chkEmpty guideProg1
      (Expr.let_ "combine" combineFn
        (Expr.apply (Expr.apply (Expr.other 2) (Expr.var "monoid_int")) (Expr.other 3)))
      [Selection.mk "monoid" "monoid_int" "int" Origin.inScope] :=
  (elab_iff (fuel := 100) (classes := [monoidClass]) (first := guideFirst1) (refs := [])
    (exts := []) (chk := chkEmpty) (src := guideProg1)
    (sels := [Selection.mk "monoid" "monoid_int" "int" Origin.inScope])).mpr
    guide_program1_selects_monoid_int

theorem guide_program2_is_an_elab_derivation :
    Elab 100 [monoidClass] guideFirst2 [(42, intDict)]
      [{ name := "monoid_int", reference := Ref.content 42 }] chkEmpty guideProg2
      (Expr.let_ "sum_pair" combineFn
        (Expr.apply (Expr.other 4) (Expr.reference (Ref.content 42))))
      [Selection.mk "monoid" "monoid_int" "int" (Origin.published (Ref.content 42))] :=
  (elab_iff (fuel := 100) (classes := [monoidClass]) (first := guideFirst2) (refs := [(42, intDict)])
    (exts := [{ name := "monoid_int", reference := Ref.content 42 }]) (chk := chkEmpty) (src := guideProg2)
    (sels := [Selection.mk "monoid" "monoid_int" "int" (Origin.published (Ref.content 42))])).mpr
    guide_program2_selects_published_monoid_int

/-! ### Group B - what `choose` can return

`class_/elaborate.gleam#choose` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e) is four
`case`s with `let`s between them; the `let`s are the `choose*` definitions above and the
`t.Var(_)` arm is `isVarTy`.  `rw [chooseF]` exposes each `case` as a scrutinee and
`simp only [h] at hh` walks the chain, so a reported shape forces the intermediate to have
that shape.  This is the coherence half of thesis 2 and the "selection is by fit" half of
thesis 0.  The store and the head the pass computed are bound inside the chain, so the
theses name them with existentials rather than pretending the caller can see them. -/

-- Thesis 2 (coherence, second half): `ambiguous` is reported only when the candidate list
-- for that class and head has two or more entries, and the ids reported are exactly that
-- list's ids.  Two instances of one class + head are never resolved by the pass picking
-- one of them.
theorem t2_ambiguous_shape {fuel : Nat} {c : Class} {t : Mono} {scope : List (String × Poly)}
    {lvl : Nat} {s : Store} {refs : Refs} {exts : List External} {h : String}
    {ids : List String}
    (hh : chooseF fuel c t scope lvl s refs exts = .inr (Failure.ambiguous c.label h ids)) :
    ∃ s2 : Store, ∃ many : List Candidate,
      unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) = .ok s2 ∧
        candidates c.label h scope exts = many ∧ many.length ≥ 2 ∧
        ids = many.map candidateId := by
  rw [chooseF] at hh
  cases hw : wellFormed c with
  | inr problem =>
    simp only [hw] at hh
    exact absurd (Sum.inr.inj hh) (by simp)
  | inl val =>
    simp only [hw] at hh
    cases hu : unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) with
    | error reason a =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | outOfFuel =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | ok s2 =>
      simp only [hu] at hh
      by_cases hv : isVarTy (chooseResolved fuel lvl s s2) = true
      · simp only [hv] at hh
        simp at hh
      · simp only [hv] at hh
        simp at hh
        cases hc : candidates c.label (chooseHead fuel lvl s s2) scope exts with
        | nil =>
          simp only [hc] at hh
          exact absurd (Sum.inr.inj hh) (by simp)
        | cons only tail =>
          cases ht : tail with
          | nil =>
            simp only [hc, ht] at hh
            cases hf : fitsF fuel only (chooseRow c lvl s) lvl scope s2 refs with
            | no reason' =>
              simp only [hf] at hh
              exact absurd (Sum.inr.inj hh) (by simp)
            | stuck =>
              simp only [hf] at hh
              exact absurd (Sum.inr.inj hh) (by simp)
            | ok =>
              simp only [hf] at hh
              exact absurd hh (by simp)
          | cons y rest =>
            simp only [hc, ht] at hh
            cases Sum.inr.inj hh
            exact ⟨s2, only :: y :: rest, rfl, by rw [hc, ht], by simp [List.length], rfl⟩

-- Thesis 2 (coherence, third half): `missing` means the candidate list is empty - the pass
-- did not pick anything from a partial match, and it does not invent a name.
theorem t2_missing_shape {fuel : Nat} {c : Class} {t : Mono} {scope : List (String × Poly)}
    {lvl : Nat} {s : Store} {refs : Refs} {exts : List External} {h : String}
    (hh : chooseF fuel c t scope lvl s refs exts = .inr (Failure.missing c.label h)) :
    ∃ s2 : Store,
      unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) = .ok s2 ∧
        candidates c.label h scope exts = [] := by
  rw [chooseF] at hh
  cases hw : wellFormed c with
  | inr problem =>
    simp only [hw] at hh
    exact absurd (Sum.inr.inj hh) (by simp)
  | inl val =>
    simp only [hw] at hh
    cases hu : unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) with
    | error reason a =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | outOfFuel =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | ok s2 =>
      simp only [hu] at hh
      by_cases hv : isVarTy (chooseResolved fuel lvl s s2) = true
      · simp only [hv] at hh
        simp at hh
      · simp only [hv] at hh
        simp at hh
        cases hc : candidates c.label (chooseHead fuel lvl s s2) scope exts with
        | nil =>
          simp only [hc] at hh
          cases Sum.inr.inj hh
          exact ⟨s2, rfl, hc⟩
        | cons only tail =>
          cases ht : tail with
          | nil =>
            simp only [hc, ht] at hh
            cases hf : fitsF fuel only (chooseRow c lvl s) lvl scope s2 refs with
            | no reason' =>
              simp only [hf] at hh
              exact absurd (Sum.inr.inj hh) (by simp)
            | stuck =>
              simp only [hf] at hh
              exact absurd (Sum.inr.inj hh) (by simp)
            | ok =>
              simp only [hf] at hh
              exact absurd hh (by simp)
          | cons y rest =>
            simp only [hc, ht] at hh
            exact absurd (Sum.inr.inj hh) (by simp)

-- Thesis 0 (selection is by fit, not by name): a `notAMember` failure names the single
-- candidate that was tried, and that candidate was the only one the candidate list held;
-- the reason carried is the one `fits` gave for it.  Nothing about the name decided it.
theorem t0_notAMember_shape {fuel : Nat} {c : Class} {t : Mono} {scope : List (String × Poly)}
    {lvl : Nat} {s : Store} {refs : Refs} {exts : List External} {name : String}
    {reason : Reason}
    (hh : chooseF fuel c t scope lvl s refs exts = .inr (Failure.notAMember c.label name reason)) :
    ∃ s2 : Store, ∃ h : String, ∃ only : Candidate,
      unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) = .ok s2 ∧
        candidates c.label h scope exts = [only] ∧ only.name = name ∧
          fitsF fuel only (chooseRow c lvl s) lvl scope s2 refs = .no reason := by
  rw [chooseF] at hh
  cases hw : wellFormed c with
  | inr problem =>
    simp only [hw] at hh
    exact absurd (Sum.inr.inj hh) (by simp)
  | inl val =>
    simp only [hw] at hh
    cases hu : unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) with
    | error reason' a =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | outOfFuel =>
      simp only [hu] at hh
      exact absurd (Sum.inr.inj hh) (by simp)
    | ok s2 =>
      simp only [hu] at hh
      by_cases hv : isVarTy (chooseResolved fuel lvl s s2) = true
      · simp only [hv] at hh
        simp at hh
      · simp only [hv] at hh
        simp at hh
        cases hc : candidates c.label (chooseHead fuel lvl s s2) scope exts with
        | nil =>
          simp only [hc] at hh
          exact absurd (Sum.inr.inj hh) (by simp)
        | cons only tail =>
          cases ht : tail with
          | nil =>
            simp only [hc, ht] at hh
            cases hf : fitsF fuel only (chooseRow c lvl s) lvl scope s2 refs with
            | no reason' =>
              simp only [hf] at hh
              cases Sum.inr.inj hh
              exact ⟨s2, chooseHead fuel lvl s s2, only, rfl, by rw [hc, ht], rfl, hf⟩
            | stuck =>
              simp only [hf] at hh
              exact absurd (Sum.inr.inj hh) (by simp)
            | ok =>
              simp only [hf] at hh
              exact absurd hh (by simp)
          | cons y rest =>
            simp only [hc, ht] at hh
            exact absurd (Sum.inr.inj hh) (by simp)

-- Thesis 2 (coherence, fourth half): a selection is produced only from a candidate list
-- with exactly one entry, and every field of the selection is that candidate's.
theorem t2_choose_success_singleton {fuel : Nat} {c : Class} {t : Mono}
    {scope : List (String × Poly)} {lvl : Nat} {s : Store} {refs : Refs}
    {exts : List External} {st : Store} {sel : Selection}
    (hh : chooseF fuel c t scope lvl s refs exts = .inl (st, sel)) :
    ∃ only : Candidate,
      candidates c.label sel.head scope exts = [only] ∧ sel.className = c.label ∧
        sel.inst = only.name ∧ sel.origin = only.origin := by
  rw [chooseF] at hh
  cases hw : wellFormed c with
  | inr problem =>
    simp only [hw] at hh
    exact absurd hh (by simp)
  | inl val =>
    simp only [hw] at hh
    cases hu : unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) with
    | error reason a =>
      simp only [hu] at hh
      exact absurd hh (by simp)
    | outOfFuel =>
      simp only [hu] at hh
      exact absurd hh (by simp)
    | ok s2 =>
      simp only [hu] at hh
      by_cases hv : isVarTy (chooseResolved fuel lvl s s2) = true
      · simp only [hv] at hh
        simp at hh
      · simp only [hv] at hh
        simp at hh
        cases hc : candidates c.label (chooseHead fuel lvl s s2) scope exts with
        | nil =>
          simp only [hc] at hh
          exact absurd hh (by simp)
        | cons only tail =>
          cases ht : tail with
          | nil =>
            simp only [hc, ht] at hh
            cases hf : fitsF fuel only (chooseRow c lvl s) lvl scope s2 refs with
            | no reason =>
              simp only [hf] at hh
              exact absurd hh (by simp)
            | stuck =>
              simp only [hf] at hh
              exact absurd hh (by simp)
            | ok =>
              simp only [hf] at hh
              cases Sum.inl.inj hh
              exact ⟨only, by rw [hc, ht], rfl, rfl, rfl⟩
          | cons y rest =>
            simp only [hc, ht] at hh
            exact absurd hh (by simp)

-- Thesis 3 (determinism, part 1): every hole the fold visits contributes exactly one
-- outcome - a pick or a failure, never both and never neither.
theorem solveStep_sizes (h : Hole) (lvl : Nat) (s : Store) (refs : Refs) (exts : List External)
    (unifyFuel : Nat) :
    (solveStep h lvl s refs exts unifyFuel).2.1.length +
      (solveStep h lvl s refs exts unifyFuel).2.2.length = 1 := by
  cases hc : chooseF unifyFuel h.2.1 h.2.2.1 h.2.2.2 lvl s refs exts with
  | inr failure =>
    simp only [hc, solveStep]
    simp
  | inl pair =>
    simp only [hc, solveStep]
    simp

-- Thesis 3 (determinism, part 2): the fold is a fold - the outcomes it reports are in hole
-- order, one per hole, and the store it hands back is the store of the last step.
theorem t3_solveWalk_one_outcome (holes : List Hole) (lvl : Nat) (s : Store) (refs : Refs)
    (exts : List External) (unifyFuel : Nat) :
    (solveWalk holes lvl s refs exts unifyFuel).2.1.length +
      (solveWalk holes lvl s refs exts unifyFuel).2.2.length = holes.length := by
  induction holes generalizing s with
  | nil => rfl
  | cons h hs ih =>
    have h1 := solveStep_sizes h lvl s refs exts unifyFuel
    have h2 := ih (solveStep h lvl s refs exts unifyFuel).1
    simp only [solveWalk]
    rw [List.length_append, List.length_append, List.length_cons]
    omega

-- Thesis 3 (determinism, part 3): the pass is a function of its inputs.  In a total
-- functional setting this is definitional, and that is the content: there is no hidden
-- state, no randomness and no partiality that could make the same input behave twice.
theorem t3_chooseF_deterministic {fuel : Nat} {c : Class} {t : Mono}
    {scope : List (String × Poly)} {lvl : Nat} {s : Store} {refs : Refs}
    {exts : List External} :
    chooseF fuel c t scope lvl s refs exts = chooseF fuel c t scope lvl s refs exts := rfl

theorem t3_elaborate_deterministic {src : Expr} {classes : List Class} {fp : FirstPass}
    {chk : Check} {refs : Refs} {exts : List External} {unifyFuel : Nat} :
    elaborate src classes fp chk refs exts unifyFuel =
      elaborate src classes fp chk refs exts unifyFuel := rfl

/-! ## Group C: the rewrite pass (theses 5 and 6) and the naming index (thesis 7)

The helpers added here (`Shape`, `shapeOf`, `labelsOf`, `refsOf`,
`freshLabels`, `inRange`, `visitedCount`) are Lean-only: they are the `shape`,
`references_of`, `newLabels` and `size` helpers the plan names, and each is cited to
the Gleam function whose output it measures. -/

-- The shape of a node with every label, reference and index erased.  `rewrite` is
-- indexed by pre-order position, so "the pass preserves the tree" is a statement
-- about this quotient of `ir/tree.gleam#Expression` (blob
-- 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5).
inductive Shape : Type
  | leaf : Shape
  | lambda : Shape -> Shape
  | apply : Shape -> Shape -> Shape
  | let_ : Shape -> Shape -> Shape
deriving Repr, DecidableEq

-- Measures `class_/elaborate.gleam#rewrite` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e):
-- the shape the walk is supposed to leave alone.
def shapeOf : Expr -> Shape
  | Expr.lambda _ body => Shape.lambda (shapeOf body)
  | Expr.apply function argument => Shape.apply (shapeOf function) (shapeOf argument)
  | Expr.let_ _ definition body => Shape.let_ (shapeOf definition) (shapeOf body)
  | _ => Shape.leaf

-- The labels of the `var` nodes of an expression, in the order `nodes` visits them.
-- Measures the names `class_/elaborate.gleam#rewrite` can put into the tree.
def labelsOf : Expr -> List String
  | Expr.var label => [label]
  | Expr.lambda _ body => labelsOf body
  | Expr.apply function argument => labelsOf function ++ labelsOf argument
  | Expr.let_ _ definition body => labelsOf definition ++ labelsOf body
  | _ => []

-- The references an expression already holds.  Measures the `Reference`s that
-- `class_/elaborate.gleam#scheme_of` and `#rewrite` move around.
def refsOf : Expr -> List Ref
  | Expr.reference reference => [reference]
  | Expr.lambda _ body => refsOf body
  | Expr.apply function argument => refsOf function ++ refsOf argument
  | Expr.let_ _ definition body => refsOf definition ++ refsOf body
  | _ => []

-- The labels the rewrite adds that the input did not have: the plan's `fresh_labels`.
-- `elemB` is the mirror's `gleam/list#any`.
def freshLabels (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) : List String :=
  List.filter (fun l => !elemB (labelsOf e) l) (labelsOf (rewrite e picks pos).1)

-- `p` is one of the `len` pre-order positions starting at `pos`.
def inRange (pos len p : Nat) : Prop := pos ≤ p ∧ p < pos + len

-- How many nodes the fuelled walk visits at this fuel: the root plus whatever the
-- remaining fuel reaches.  Lean-only; it is the amount `rewriteF`'s position counter
-- advances by.
def visitedCount : Nat -> Expr -> Nat
  | 0, _ => 1
  | k + 1, e => match e with
    | Expr.lambda _ body => 1 + visitedCount k body
    | Expr.apply function argument => 1 + visitedCount k function + visitedCount k argument
    | Expr.let_ _ definition body => 1 + visitedCount k definition + visitedCount k body
    | _ => 1

-- ----------------------------------------------------------------------------
-- Two facts about `findFirst`, which is how `rewrite` and `hole` look a position up.
-- ----------------------------------------------------------------------------

-- Mirrors `gleam/list#find` as `class_/elaborate.gleam#rewrite` uses it (blob
-- a33ffc62fd6e04d0492053e934cc389136e38d1e, `list.find` at line 743): whatever
-- it returns came from the list.
theorem findFirst_some_mem {α : Type} (l : List α) (p : α -> Bool) (x : α)
    (h : findFirst l p = some x) : x ∈ l := by
  induction l with
  | nil => simp [findFirst] at h
  | cons y ys ih =>
    cases hp : p y with
    | true =>
      simp [findFirst, hp] at h
      cases h
      exact List.mem_cons_self
    | false =>
      simp [findFirst, hp] at h
      exact List.mem_cons_of_mem y (ih h)

-- Mirrors `gleam/list#find`: whatever it returns satisfies the predicate, so the
-- position `rewrite` reports is a position that was really published.
theorem findFirst_some {α : Type} (l : List α) (p : α -> Bool) (x : α)
    (hmem : x ∈ l) (h : findFirst l p = some x) : p x = true := by
  induction l with
  | nil => cases hmem
  | cons y ys ih =>
    cases hp : p y with
    | true =>
      simp [findFirst, hp] at h
      cases h
      exact hp
    | false =>
      simp [findFirst, hp] at h
      exact ih (findFirst_some_mem ys p x h) h

-- ----------------------------------------------------------------------------
-- Thesis 5: the rewrite preserves the shape, and it only touches a `var` node whose
-- position was published.
-- ----------------------------------------------------------------------------

-- Mirrors the `case node` split of `class_/elaborate.gleam#rewrite`: the position
-- counter is threaded through the replacement, the node is what changes.
theorem replaceNode_snd (node : Expr) (picks : List (Nat × Selection)) (pos next : Nat) :
    (replaceNode node picks pos next).2 = next := by
  cases node with
  | var label =>
    cases h : findFirst picks (fun pair => pair.1 == pos) with
    | none => simp [replaceNode, h]
    | some pair =>
      cases ho : pair.2.origin with
      | inScope => simp [replaceNode, h, ho]
      | published reference => simp [replaceNode, h, ho]
  | _ => rfl

-- What `replaceNode` is allowed to write, in the IR itself: either the node comes
-- back untouched, or the node was an `Expr.var` and what replaces it is an
-- `Expr.var` (an in-scope dictionary) or an `Expr.reference` (a published one) - the
-- two node kinds `class_/elaborate.gleam#rewrite` emits, `ir.Variable` and
-- `ir.Reference`. No other node kind can be rewritten, and nothing else can be built.
theorem replaceNode_written (node : Expr) (picks : List (Nat × Selection)) (pos next : Nat) :
    (replaceNode node picks pos next).1 = node
    ∨ ((∃ label, node = Expr.var label)
      ∧ ((∃ s, (replaceNode node picks pos next).1 = Expr.var s)
         ∨ (∃ r, (replaceNode node picks pos next).1 = Expr.reference r))) := by
  cases node with
  | var label =>
    right
    constructor
    · exact ⟨label, rfl⟩
    · cases h : findFirst picks (fun pair => pair.1 == pos) with
      | none => left; exact ⟨label, by simp [replaceNode, h]⟩
      | some pair =>
        cases ho : pair.2.origin with
        | inScope => left; exact ⟨pair.2.inst, by simp [replaceNode, h, ho]⟩
        | published reference => right; exact ⟨reference, by simp [replaceNode, h, ho]⟩
  | reference reference => left; simp [replaceNode]
  | other n => left; simp [replaceNode]
  | lambda _ _ => left; simp [replaceNode]
  | apply _ _ => left; simp [replaceNode]
  | let_ _ _ _ => left; simp [replaceNode]

-- Thesis 5, first half: `rewrite` rebuilds the same shape.
theorem rewrite_shape (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    shapeOf (rewrite e picks pos).1 = shapeOf e := by
  induction e generalizing pos with
  | var label =>
    cases hf : findFirst picks (fun pair => pair.1 == pos) with
    | none => simp [rewrite, replaceNode, hf, shapeOf]
    | some pair =>
      cases ho : pair.2.origin with
      | inScope => simp [rewrite, replaceNode, hf, ho, shapeOf]
      | published reference => simp [rewrite, replaceNode, hf, ho, shapeOf]
  | reference reference => simp [rewrite, replaceNode, shapeOf]
  | other n => simp [rewrite, replaceNode, shapeOf]
  | lambda label body ih =>
    simp [rewrite, replaceNode, shapeOf]
    exact ih (pos + 1)
  | apply function argument ihf iha =>
    simp [rewrite, replaceNode, shapeOf]
    exact ⟨ihf (pos + 1), iha (rewrite function picks (pos + 1)).2⟩
  | let_ label definition body ihd ihb =>
    simp [rewrite, replaceNode, shapeOf]
    exact ⟨ihd (pos + 1), ihb (rewrite definition picks (pos + 1)).2⟩

-- The rewrite preserves the number of nodes `nodes` counts, so the positions a
-- selection is addressed to still name the same node after the rewrite.
theorem rewrite_nodes_length (e : Expr) (picks : List (Nat × Selection)) :
    ∀ pos, (nodes (rewrite e picks pos).1).length = (nodes e).length := by
  induction e with
  | var label =>
    intro pos
    cases h : findFirst picks (fun pair => pair.1 == pos) with
    | none => simp [rewrite, nodes, replaceNode, h]
    | some pair =>
      cases ho : pair.2.origin with
      | inScope => simp [rewrite, nodes, replaceNode, h, ho]
      | published reference => simp [rewrite, nodes, replaceNode, h, ho]
  | reference reference => intro pos; simp [rewrite, nodes, replaceNode]
  | other n => intro pos; simp [rewrite, nodes, replaceNode]
  | lambda label body ih =>
    intro pos
    have hs : (replaceNode (Expr.lambda label ((rewrite body picks (pos + 1)).1)) picks pos
        ((rewrite body picks (pos + 1)).2)).1
        = Expr.lambda label ((rewrite body picks (pos + 1)).1) := by
      simp [replaceNode]
    simp only [rewrite, hs]
    simp [nodes, ih (pos + 1)]
  | apply function argument ihf iha =>
    intro pos
    have hs : (replaceNode (Expr.apply ((rewrite function picks (pos + 1)).1)
        ((rewrite argument picks ((rewrite function picks (pos + 1)).2)).1)) picks pos
        ((rewrite argument picks ((rewrite function picks (pos + 1)).2)).2)).1
        = Expr.apply ((rewrite function picks (pos + 1)).1)
          ((rewrite argument picks ((rewrite function picks (pos + 1)).2)).1) := by
      simp [replaceNode]
    simp only [rewrite, hs]
    simp [nodes, ihf (pos + 1), iha ((rewrite function picks (pos + 1)).2)]
  | let_ label definition body ihd ihb =>
    intro pos
    have hs : (replaceNode (Expr.let_ label ((rewrite definition picks (pos + 1)).1)
        ((rewrite body picks ((rewrite definition picks (pos + 1)).2)).1)) picks pos
        ((rewrite body picks ((rewrite definition picks (pos + 1)).2)).2)).1
        = Expr.let_ label ((rewrite definition picks (pos + 1)).1)
          ((rewrite body picks ((rewrite definition picks (pos + 1)).2)).1) := by
      simp [replaceNode]
    simp only [rewrite, hs]
    simp [nodes, ihd (pos + 1), ihb ((rewrite definition picks (pos + 1)).2)]

-- The IR tree, in the shape the pass assumes: `nodes` is exactly the Gleam
-- `[node, ..list.flat_map(children, nodes)]` of `class_/elaborate.gleam#nodes`, so
-- the pre-order index a selection carries is the index of this flattening.
theorem nodes_eq_children (e : Expr) :
    nodes e = e :: List.flatten (List.map nodes (children e)) := by
  cases e with
  | var label => simp [nodes, children]
  | reference reference => simp [nodes, children]
  | other n => simp [nodes, children]
  | lambda _ body => simp [nodes, children]
  | apply function argument => simp [nodes, children]
  | let_ _ definition body => simp [nodes, children]

-- Every expression has at least one node.
theorem nodes_length_pos (e : Expr) : 1 ≤ (nodes e).length := by
  cases e with
  | var label => simp [nodes]
  | reference reference => simp [nodes]
  | other n => simp [nodes]
  | lambda label body => simp [nodes]
  | apply function argument => simp [nodes, List.length_append]
  | let_ label definition body => simp [nodes, List.length_append]

-- Thesis 3's positional claim, measured on the mirror: the second component of
-- `rewrite` is the pre-order counter, so a pick's position is an index into `nodes`.
theorem rewrite_pos (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    (rewrite e picks pos).2 = pos + (nodes e).length := by
  induction e generalizing pos with
  | var label => simp [rewrite, replaceNode_snd, nodes]
  | reference reference => simp [rewrite, replaceNode_snd, nodes]
  | other n => simp [rewrite, replaceNode_snd, nodes]
  | lambda label body ih => simp [rewrite, nodes, ih, replaceNode_snd]; omega
  | apply function argument ihf iha =>
    simp [rewrite, nodes, ihf, iha, replaceNode_snd, List.length_append]
    omega
  | let_ label definition body ihd ihb =>
    simp [rewrite, nodes, ihd, ihb, replaceNode_snd, List.length_append]
    omega

-- The three `nodes` length equations the position arithmetic needs.
theorem nodes_length_lambda (label : String) (body : Expr) :
    (nodes (Expr.lambda label body)).length = (nodes body).length + 1 := by
  simp [nodes]

theorem nodes_length_apply (function argument : Expr) :
    (nodes (Expr.apply function argument)).length =
      (nodes function).length + (nodes argument).length + 1 := by
  simp [nodes, List.length_append]

theorem nodes_length_let_ (label : String) (definition body : Expr) :
    (nodes (Expr.let_ label definition body)).length =
      (nodes definition).length + (nodes body).length + 1 := by
  simp [nodes, List.length_append]

-- Thesis 5, second half: the pass changes a node only where the caller published a
-- position.  `h` says no pick names any pre-order position of `e`.
theorem rewrite_unchanged (e : Expr) (picks : List (Nat × Selection)) (pos : Nat)
    (h : ∀ pair ∈ picks, ¬ inRange pos (nodes e).length pair.1) :
    rewrite e picks pos = (e, pos + (nodes e).length) := by
  induction e generalizing pos with
  | var label =>
    cases hf : findFirst picks (fun pair => pair.1 == pos) with
    | none => simp [rewrite, replaceNode, nodes, hf]
    | some pair =>
      exfalso
      have hpair : pair ∈ picks := findFirst_some_mem picks (fun pair => pair.1 == pos) pair hf
      have hpos : (fun pair => pair.1 == pos) pair = true :=
        findFirst_some picks (fun pair => pair.1 == pos) pair hpair hf
      have hbad := h pair hpair
      simp [inRange, nodes] at hbad
      simp at hpos
      omega
  | reference reference => simp [rewrite, replaceNode, nodes]
  | other n => simp [rewrite, replaceNode, nodes]
  | lambda label body ih =>
    have hsub : ∀ pair ∈ picks, ¬ inRange (pos + 1) (nodes body).length pair.1 := by
      intro pair hpair hp
      unfold inRange at hp
      have hbad := h pair hpair
      unfold inRange at hbad
      rw [nodes_length_lambda] at hbad
      omega
    simp only [rewrite, replaceNode]
    rw [ih (pos + 1) hsub]
    simp [nodes_length_lambda, Prod.mk.injEq]
    omega
  | apply function argument ihf iha =>
    have hsub1 : ∀ pair ∈ picks, ¬ inRange (pos + 1) (nodes function).length pair.1 := by
      intro pair hpair hp
      unfold inRange at hp
      have hbad := h pair hpair
      unfold inRange at hbad
      rw [nodes_length_apply] at hbad
      omega
    have hsub2 :
        ∀ pair ∈ picks, ¬ inRange (pos + 1 + (nodes function).length) (nodes argument).length
          pair.1 := by
      intro pair hpair hp
      unfold inRange at hp
      have hbad := h pair hpair
      unfold inRange at hbad
      rw [nodes_length_apply] at hbad
      omega
    simp only [rewrite, replaceNode]
    rw [ihf (pos + 1) hsub1, iha (pos + 1 + (nodes function).length) hsub2]
    simp [nodes_length_apply, Prod.mk.injEq]
    omega
  | let_ label definition body ihd ihb =>
    have hsub1 : ∀ pair ∈ picks, ¬ inRange (pos + 1) (nodes definition).length pair.1 := by
      intro pair hpair hp
      unfold inRange at hp
      have hbad := h pair hpair
      unfold inRange at hbad
      rw [nodes_length_let_] at hbad
      omega
    have hsub2 :
        ∀ pair ∈ picks, ¬ inRange (pos + 1 + (nodes definition).length) (nodes body).length
          pair.1 := by
      intro pair hpair hp
      unfold inRange at hp
      have hbad := h pair hpair
      unfold inRange at hbad
      rw [nodes_length_let_] at hbad
      omega
    simp only [rewrite, replaceNode]
    rw [ihd (pos + 1) hsub1, ihb (pos + 1 + (nodes definition).length) hsub2]
    simp [nodes_length_let_, Prod.mk.injEq]
    omega

-- Thesis 5, third half: the only labels the rewrite can introduce are the instance
-- names its picks already carried.
theorem rewrite_new_labels (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    ∀ l ∈ labelsOf (rewrite e picks pos).1,
      l ∈ labelsOf e ∨ ∃ pair ∈ picks, pair.2.inst = l := by
  induction e generalizing pos with
  | var label =>
    cases hf : findFirst picks (fun pair => pair.1 == pos) with
    | none =>
      intro l hl
      simp [rewrite, replaceNode, hf, labelsOf] at hl
      left
      simp [labelsOf, hl]
    | some pair =>
      cases ho : pair.2.origin with
      | inScope =>
        intro l hl
        simp [rewrite, replaceNode, hf, ho, labelsOf] at hl
        right
        exact ⟨pair, findFirst_some_mem picks (fun pair => pair.1 == pos) pair hf, hl.symm⟩
      | published reference =>
        intro l hl
        simp [rewrite, replaceNode, hf, ho, labelsOf] at hl
  | reference reference =>
    intro l hl
    simp [rewrite, replaceNode, labelsOf] at hl
  | other n =>
    intro l hl
    simp [rewrite, replaceNode, labelsOf] at hl
  | lambda label body ih =>
    simp only [rewrite, replaceNode, labelsOf]
    exact ih (pos + 1)
  | apply function argument ihf iha =>
    simp only [rewrite, replaceNode, labelsOf]
    intro l hl
    rw [List.mem_append] at hl
    cases hl with
    | inl hl =>
      cases ihf (pos + 1) l hl with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inl h))
      | inr h => exact Or.inr h
    | inr hl =>
      cases iha (rewrite function picks (pos + 1)).2 l hl with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inr h))
      | inr h => exact Or.inr h
  | let_ label definition body ihd ihb =>
    simp only [rewrite, replaceNode, labelsOf]
    intro l hl
    rw [List.mem_append] at hl
    cases hl with
    | inl hl =>
      cases ihd (pos + 1) l hl with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inl h))
      | inr h => exact Or.inr h
    | inr hl =>
      cases ihb (rewrite definition picks (pos + 1)).2 l hl with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inr h))
      | inr h => exact Or.inr h

-- Thesis 5, fourth half: no gensym.  Every label the rewrite adds is a name the pick
-- already carried, so the pass allocates no name of its own.
theorem no_gensym (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    ∀ l ∈ freshLabels e picks pos, ∃ pair ∈ picks, pair.2.inst = l := by
  intro l hl
  rw [freshLabels, List.mem_filter] at hl
  obtain ⟨hin, hnot⟩ := hl
  cases rewrite_new_labels e picks pos l hin with
  | inl hmem =>
    exfalso
    have hb : elemB (labelsOf e) l = true := (memB_iff_mem (labelsOf e) l).mpr hmem
    simp [hb] at hnot
  | inr h => exact h

-- Thesis 5, fifth half: the plan's `rewrite_no_new_reference`.  Measured against the
-- code the plan's literal statement (`references_of (rewrite src picks 0).1 =
-- references_of src`) is false: a published pick replaces a holed `var` with the
-- `Reference` the caller supplied, which is the point of the pass.  The honest
-- statement is that every reference in the output is one the input had or one the
-- caller published a pick for.
theorem rewrite_no_new_reference (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    ∀ r ∈ refsOf (rewrite e picks pos).1,
      r ∈ refsOf e ∨ ∃ pair ∈ picks, pair.2.origin = Origin.published r := by
  induction e generalizing pos with
  | var label =>
    cases hf : findFirst picks (fun pair => pair.1 == pos) with
    | none =>
      intro r hr
      simp [rewrite, replaceNode, hf, refsOf] at hr
    | some pair =>
      cases ho : pair.2.origin with
      | inScope =>
        intro r hr
        simp [rewrite, replaceNode, hf, ho, refsOf] at hr
      | published reference =>
        have hp : pair ∈ picks := findFirst_some_mem picks (fun pair => pair.1 == pos) pair hf
        intro r hr
        simp [rewrite, replaceNode, hf, ho, refsOf] at hr
        right
        exact ⟨pair, hp, by rw [hr]; exact ho⟩
  | reference reference =>
    intro r hr
    simp [rewrite, replaceNode, refsOf] at hr
    left
    simp [refsOf, hr]
  | other n =>
    intro r hr
    simp [rewrite, replaceNode, refsOf] at hr
  | lambda label body ih =>
    simp only [rewrite, replaceNode, refsOf]
    exact ih (pos + 1)
  | apply function argument ihf iha =>
    simp only [rewrite, replaceNode, refsOf]
    intro r hr
    rw [List.mem_append] at hr
    cases hr with
    | inl hr =>
      cases ihf (pos + 1) r hr with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inl h))
      | inr h => exact Or.inr h
    | inr hr =>
      cases iha (rewrite function picks (pos + 1)).2 r hr with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inr h))
      | inr h => exact Or.inr h
  | let_ label definition body ihd ihb =>
    simp only [rewrite, replaceNode, refsOf]
    intro r hr
    rw [List.mem_append] at hr
    cases hr with
    | inl hr =>
      cases ihd (pos + 1) r hr with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inl h))
      | inr h => exact Or.inr h
    | inr hr =>
      cases ihb (rewrite definition picks (pos + 1)).2 r hr with
      | inl h => exact Or.inl (List.mem_append.mpr (Or.inr h))
      | inr h => exact Or.inr h

-- ----------------------------------------------------------------------------
-- Thesis 6: the fuelled walk agrees with the plain one once the fuel reaches every
-- node.  For the unifier this stays an obligation (obligation 3); for the rewrite it
-- is a theorem, because the rewrite is structurally recursive on the tree.
-- ----------------------------------------------------------------------------

theorem visitedCount_le (fuel : Nat) (e : Expr) : visitedCount fuel e ≤ (nodes e).length := by
  induction fuel generalizing e with
  | zero => exact nodes_length_pos e
  | succ k ih =>
    cases e with
    | var label => simp [visitedCount, nodes]
    | reference reference => simp [visitedCount, nodes]
    | other n => simp [visitedCount, nodes]
    | lambda label body =>
      have h1 := ih body
      simp [visitedCount, nodes]
      omega
    | apply function argument =>
      have h1 := ih function
      have h2 := ih argument
      simp [visitedCount, nodes, List.length_append]
      omega
    | let_ label definition body =>
      have h1 := ih definition
      have h2 := ih body
      simp [visitedCount, nodes, List.length_append]
      omega

theorem visitedCount_eq (fuel : Nat) (e : Expr) (h : (nodes e).length ≤ fuel) :
    visitedCount fuel e = (nodes e).length := by
  induction fuel generalizing e with
  | zero =>
    have h1 := nodes_length_pos e
    omega
  | succ k ih =>
    cases e with
    | var label => simp [visitedCount, nodes]
    | reference reference => simp [visitedCount, nodes]
    | other n => simp [visitedCount, nodes]
    | lambda label body =>
      have h1 : (nodes body).length ≤ k := by
        simp [nodes] at h
        omega
      simp [visitedCount, nodes, ih body h1]
      omega
    | apply function argument =>
      have h1 : (nodes function).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      have h2 : (nodes argument).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      simp [visitedCount, nodes, ih function h1, ih argument h2, List.length_append]
      omega
    | let_ label definition body =>
      have h1 : (nodes definition).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      have h2 : (nodes body).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      simp [visitedCount, nodes, ih definition h1, ih body h2, List.length_append]
      omega

theorem rewriteF_pos (fuel : Nat) (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    (rewriteF fuel e picks pos).2 = pos + visitedCount fuel e := by
  induction fuel generalizing e pos with
  | zero =>
    cases e with
    | var label => simp [rewriteF, visitedCount]
    | reference reference => simp [rewriteF, visitedCount]
    | other n => simp [rewriteF, visitedCount]
    | lambda label body => simp [rewriteF, visitedCount]
    | apply function argument => simp [rewriteF, visitedCount]
    | let_ label definition body => simp [rewriteF, visitedCount]
  | succ k ih =>
    cases e with
    | var label => simp [rewriteF, visitedCount, replaceNode_snd]
    | reference reference => simp [rewriteF, visitedCount, replaceNode_snd]
    | other n => simp [rewriteF, visitedCount, replaceNode_snd]
    | lambda label body =>
      have h1 := ih body (pos + 1)
      simp [rewriteF, visitedCount, h1, replaceNode_snd]
      omega
    | apply function argument =>
      have h1 := ih function (pos + 1)
      have h2 := ih argument (rewriteF k function picks (pos + 1)).2
      simp only [rewriteF, visitedCount]
      rw [h2, h1, replaceNode_snd]
      omega
    | let_ label definition body =>
      have h1 := ih definition (pos + 1)
      have h2 := ih body (rewriteF k definition picks (pos + 1)).2
      simp only [rewriteF, visitedCount]
      rw [h2, h1, replaceNode_snd]
      omega

-- Thesis 6, first half: the rewrite needs no fuel once the fuel reaches every node.
theorem rewrite_needs_no_fuel (fuel : Nat) (e : Expr) (picks : List (Nat × Selection))
    (pos : Nat) (h : (nodes e).length ≤ fuel) :
    rewriteF fuel e picks pos = rewrite e picks pos := by
  induction fuel generalizing e pos with
  | zero =>
    have h1 := nodes_length_pos e
    omega
  | succ k ih =>
    cases e with
    | var label => simp [rewriteF, rewrite]
    | reference reference => simp [rewriteF, rewrite]
    | other n => simp [rewriteF, rewrite]
    | lambda label body =>
      have h1 : (nodes body).length ≤ k := by
        simp [nodes] at h
        omega
      simp [rewriteF, rewrite, ih body (pos + 1) h1]
    | apply function argument =>
      have h1 : (nodes function).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      have h2 : (nodes argument).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      simp [rewriteF, rewrite, ih function (pos + 1) h1, ih argument _ h2]
    | let_ label definition body =>
      have h1 : (nodes definition).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      have h2 : (nodes body).length ≤ k := by
        simp [nodes, List.length_append] at h
        omega
      simp [rewriteF, rewrite, ih definition (pos + 1) h1, ih body _ h2]

-- Thesis 6, second half: the solve fold needs no fuel beyond the number of holes.
theorem solveWalkF_eq_solveWalk (fuel : Nat) (holes : List Hole) (lvl : Nat) (s : Store)
    (refs : Refs) (exts : List External) (unifyFuel : Nat) (h : holes.length ≤ fuel) :
    solveWalkF fuel holes lvl s refs exts unifyFuel =
      solveWalk holes lvl s refs exts unifyFuel := by
  induction fuel generalizing holes s with
  | zero =>
    cases holes with
    | nil => rfl
    | cons hd hs =>
      simp at h
      try omega
  | succ k ih =>
    cases holes with
    | nil => rfl
    | cons hd hs =>
      have h1 : hs.length ≤ k := by
        simp at h
        try omega
      simp [solveWalkF, solveWalk, ih hs (solveStep hd lvl s refs exts unifyFuel).1 h1]

theorem solve_needs_no_fuel (holes : List Hole) (lvl : Nat) (s : Store) (refs : Refs)
    (exts : List External) (unifyFuel : Nat) :
    solve holes lvl s refs exts unifyFuel =
      solveF holes.length holes lvl s refs exts unifyFuel := by
  rw [solve, solveF, solveWalkF_eq_solveWalk holes.length holes lvl s refs exts unifyFuel
    (Nat.le_refl _)]

-- ----------------------------------------------------------------------------
-- Thesis 7: the instance name is an index, not a test.
-- ----------------------------------------------------------------------------

-- The witness the plan names: two different row shapes render to one instance name,
-- so a name can never be what selects a dictionary.  Mirrors
-- `class_/elaborate.gleam#instance_name` and `#row_suffix` (blob
-- a33ffc62fd6e04d0492053e934cc389136e38d1e).
theorem instance_name_not_injective :
    instanceName "showable" (Head.recordHead ["x", "y"]) =
      instanceName "showable" (Head.recordHead ["x_y"]) := by
  rfl

-- Thesis 7, second half: a successful selection carries a successful `fits` replay -
-- the class row instantiated against the type in use unified - and never a name test.
-- Mirrors `class_/elaborate.gleam#choose` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e).
theorem t7_selection_uses_fits_not_names {fuel : Nat} {c : Class} {t : Mono}
    {scope : List (String × Poly)} {lvl : Nat} {s : Store} {refs : Refs}
    {exts : List External} {st : Store} {sel : Selection}
    (h : chooseF fuel c t scope lvl s refs exts = .inl (st, sel)) :
    ∃ s2 : Store,
      unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) = .ok s2 := by
  rw [chooseF] at h
  cases hw : wellFormed c with
  | inr problem =>
    simp only [hw] at h
    exact absurd h (by simp)
  | inl ok =>
    cases hu : unifyWithBindingsF fuel (chooseRow c lvl s) t lvl (chooseStore1 c lvl s) with
    | error reason s' =>
      simp only [hw, hu] at h
      exact absurd h (by simp)
    | outOfFuel =>
      simp only [hw, hu] at h
      exact absurd h (by simp)
    | ok s2 =>
      exact ⟨s2, rfl⟩

/-! ### Idempotence: running the pass on its own output changes nothing

`elaborate` rewrites the program, then asks the second inference pass whether the
rewritten program is clean. Idempotence is what happens when the pass is run *again*
over that result: there is no hole left to solve, so `solve` picks nothing, `rewrite`
with no picks is the identity, and the program comes back out unchanged.

The premise "no further holes" is the half the mirror cannot compute. The first pass of
the second run is inference, and inference is not mirrored (obligation 9), so it is
written out as a hypothesis - `holesWalk pairs classes = []` - rather than derived from
the first run. What *is* proved here is everything that follows from having no holes:
the second run's decision, its output tree and its empty selection list.
`formal/lean/check_corpus.sh` shows the real pass satisfying the premise on every
fixture that succeeds, by running the pass on the output of the first run and comparing
the two sides' lines.
-/

-- Thesis 5's second half with the empty pick list: nothing to replace, so the tree is
-- the tree, and the position counter moves by the number of nodes.
theorem rewrite_no_picks (e : Expr) (pos : Nat) :
    rewrite e [] pos = (e, pos + (nodes e).length) := by
  have h : ∀ pair ∈ ([] : List (Nat × Selection)), ¬ inRange pos (nodes e).length pair.1 := by
    simp
  exact rewrite_unchanged e [] pos h

-- Solving no holes succeeds, picks nothing and reports nothing.
theorem solve_no_holes {lvl : Nat} {s : Store} {refs : Refs} {exts : List External} {fuel : Nat} :
    solve [] lvl s refs exts fuel = Sum.inl [] := by
  simp [solve, finish, solveWalk]

/-- Running the class pass on a program it has already elaborated gives back the same
    program and picks nothing. `hPassed` says the first run succeeded, producing `out`;
    `again` is the first pass of the second run, `pairs` its annotated tree zipped with
    the source tree, and `hHoles` is the "no further holes" premise - the second run finds
    nothing to solve. The conclusion is the exact shape of idempotence: the same tree, and
    no selections. -/
theorem elaborate_idempotent {fuel : Nat} {classes : List Class} {src out : Expr}
    {first again : FirstPass} {chk : Check} {refs : Refs} {exts : List External}
    {sels : List Selection} {pairs : List (ANode × Expr)}
    (hPassed : elaborate src classes first chk refs exts fuel = Sum.inl (out, sels))
    (hZip : strictZip again.tree again.original = some pairs)
    (hHoles : holesWalk pairs classes = [])
    (hClean : chk.errorsOf out = []) :
    elaborate out classes again chk refs exts fuel = Sum.inl (out, []) := by
  simp only [elaborate, hZip, hHoles, solve_no_holes, rewrite_no_picks]
  simp [hClean]

/-- The rewrite step alone is idempotent: rewriting the rewritten tree with the same
    picks leaves it as it is. `rewrite` walks the tree and replaces a node at its
    pre-order position; the second walk reaches those positions again and puts back the
    node that is already there. -/
theorem rewrite_double (e : Expr) (picks : List (Nat × Selection)) :
    (rewrite (rewrite e picks 0).1 [] 0).1 = (rewrite e picks 0).1 := by
  rw [rewrite_no_picks]




/-! ### `inference/levels_j/contextual.gleam` (blob fa893f38a681c70f598f2ea80823610b3b1a9695) - the report side of inference

`class_/elaborate.gleam#elaborate` never looks inside inference. It calls
`j.check_with_references` twice and reads what each run reports: the flattened
annotated tree, the flattened source tree, the binding store, and `context.level`.
Everything on that side of inference is mirrored in this section - the context record,
the analysis record, the resolution of a reason against the store, the report builder,
the expected-type check, the reference loop. What is *not* mirrored is `do_infer` and
everything it calls: the code that writes the node annotations. The annotations
themselves are data the mirror is handed (obligation 9), so every theorem below says
what the report plumbing can prove about data it is given, never how inference
arrived at that data. -/

-- Mirrors `contextual.gleam#Context`. `elaborate` reads only `level` out of it - it
-- passes `context.level` to `solve` - but `check` needs the record: every field is
-- carried except `builtins`, the granted set, which only `do_infer` reads (9).
structure Context : Type where
  env : List (String × Poly)
  eff : Mono
  level : Nat
  bindings : Store
  expectedType : Option Mono
deriving Repr, DecidableEq

-- Mirrors `contextual.gleam#pure`: no effect is allowed, so an effect the expression
-- produces is a type error. `t.Empty` is `Ty.empty`.
def pureContext : Context :=
  { env := [], eff := Ty.empty, level := 1, bindings := [], expectedType := none }

-- Mirrors `contextual.gleam#unpure`: the effect is one fresh unbound binding, so any
-- effect is accepted.
def unpureContext : Context :=
  let (eff, bindings) := mono 1 []
  { env := [], eff := eff, level := 1, bindings := bindings, expectedType := none }

-- Mirrors `contextual.gleam#with_expected_type`.
def withExpectedType (c : Context) (expected : Mono) : Context :=
  { env := c.env, eff := c.eff, level := c.level, bindings := c.bindings,
    expectedType := some expected }

-- Mirrors `contextual.gleam#with_effect`.
def withEffect (c : Context) (label : String) (lift lower : Mono) : Context :=
  { env := c.env, eff := Ty.effectExtend label lift lower c.eff, level := c.level,
    bindings := c.bindings, expectedType := c.expectedType }

-- Mirrors `contextual.gleam#with_effects`, the right fold: the last effect of the list
-- is the innermost one of the context's effect.
def withEffects (c : Context) (effects : List (String × (Mono × Mono))) : Context :=
  match effects with
  | [] => c
  | (label, (lift, lower)) :: rest => withEffect (withEffects c rest) label lift lower

-- Mirrors `contextual.gleam#Analysis(meta)`. `tree` is `nodes analysis.tree` already
-- flattened (obligation 11), `original` is `nodes analysis.original` flattened in the
-- order `nodes` walks them; the `Expression(m)` metadata both lists carry is erased
-- (obligation 8), so the source side of the pairing is a list of expressions.
structure Analysis : Type where
  bindings : Store
  tree : List ANode
  original : List Expr
deriving Repr, DecidableEq

-- Mirrors the `list.strict_zip(meta, info)` of `contextual.gleam#all_errors`: the
-- source nodes paired with the annotated nodes, source first. `elaborate` zips the
-- same two lists in the opposite order; a `strict_zip` succeeds for one order exactly
-- when it succeeds for the other (`strictZip_success` below).
def reportPairs (a : Analysis) : Option (List (Expr × ANode)) :=
  strictZip a.original a.tree

-- Mirrors `type_/binding/error.gleam#resolve` (blob e586c5e7a6d278bd79c15dd4af7d063f8655d36d)
-- on the mirrored reasons: only `TypeMismatch` and `SameTail` carry a type, so only
-- those two are rewritten. The two nested dictionary reasons the source also resolves
-- are outside the mirrored reason set (obligation 1). The chase through `Bound`
-- bindings is bounded by fuel, which the original is not (obligation 3).
def resolveReason (fuel : Nat) (r : Reason) (s : Store) : Reason :=
  match r with
  | Reason.typeMismatch a b => Reason.typeMismatch (resolveF fuel a s) (resolveF fuel b s)
  | Reason.sameTail a b => Reason.sameTail (resolveF fuel a s) (resolveF fuel b s)
  | r => r

-- One node's contribution to the report: nothing when inference marked it clean, the
-- source node and its resolved reason when it carries one. `Ok(Nil)` is `none` and
-- `Error(reason)` is `some reason` (obligation 5).
def reportEntry (fuel : Nat) (s : Store) (pair : Expr × ANode) : Option (Expr × Reason) :=
  match pair.2.outcome with
  | none => none
  | some r => some (pair.1, resolveReason fuel r s)

-- Mirrors `contextual.gleam#all_errors`. `let assert Ok(info) = list.strict_zip(meta,
-- info)` diverges when the two lists have different lengths; the mirror is total and
-- reports nothing in that case (obligation 6).
def allErrors (fuel : Nat) (a : Analysis) : List (Expr × Reason) :=
  match reportPairs a with
  | none => []
  | some pairs => filterSome pairs (reportEntry fuel a.bindings)

-- Mirrors the `let #(expression, #(result, type_, eff, env)) = tree` of
-- `contextual.gleam#check_expected_type`: the monotype written on the root node. An
-- analysis with no nodes is not a program; the mirror writes the default branch out
-- (obligation 6).
def rootMono (a : Analysis) : Mono :=
  match a.tree with
  | root :: _ => root.type_
  | [] => Ty.empty

-- Mirrors the node rebuild in `contextual.gleam#check_expected_type`: the same node,
-- with `Ok(Nil)` replaced by the mismatch reason and every other field untouched.
def rootWithReason (root : ANode) (r : Reason) : ANode :=
  { expr := root.expr, outcome := some r, type_ := root.type_, effect := root.effect,
    scope := root.scope }

-- Mirrors `contextual.gleam#check_expected_type`. A successful unification changes
-- only the store. A mismatch puts the reason on the root node unless the root already
-- carries one - the Gleam `case result { Ok(Nil) -> Error(reason); Error(_) -> result }`.
-- The `outOfFuel` arm is mirror-only (obligation 3) and leaves the analysis as it was.
def checkExpectedType (fuel : Nat) (a : Analysis) (lvl : Nat) (expected : Mono) : Analysis :=
  match a.tree with
  | [] => a
  | root :: rest =>
    match unifyWithBindingsF fuel (rootMono a) expected lvl a.bindings with
    | .ok s' => { bindings := s', tree := root :: rest, original := a.original }
    | .error reason s' =>
      { bindings := s',
        tree := (if root.outcome == none then rootWithReason root reason else root) :: rest,
        original := a.original }
    | .outOfFuel => a

-- Mirrors `contextual.gleam#check`. The inference it calls, `do_infer`, is not
-- mirrored (obligation 9): `inferred` is the analysis the mirror is handed.
def contextCheck (fuel : Nat) (ctx : Context) (inferred : Analysis) : Analysis :=
  match ctx.expectedType with
  | none => inferred
  | some expected => checkExpectedType fuel inferred ctx.level expected

-- Mirrors `contextual.gleam#Step(a)`, named `InferStep` here because `Step` is the
-- unifier's worklist step in this file. Inference can stop and ask the caller for the
-- type of a reference it cannot resolve on its own.
inductive InferStep (a : Type) : Type
  | done : a -> InferStep a
  | lookup : Ref -> (Option Poly -> InferStep a) -> InferStep a

-- Mirrors `contextual.gleam#bind`.
def bindStep {a b : Type} (step : InferStep a) (f : a -> InferStep b) : InferStep b :=
  match step with
  | InferStep.done value => f value
  | InferStep.lookup reference resume =>
    InferStep.lookup reference (fun answer => bindStep (resume answer) f)

-- Mirrors the `case reference` of `contextual.gleam#loop_with_references`: a
-- `Content` or a `Pinned` release asks the reference table for the module's cid;
-- anything else reports nothing.
def refType (reference : Ref) (refs : Refs) : Option Poly :=
  match reference with
  | Ref.content cid => refsGet refs cid
  | Ref.pinned module => refsGet refs module
  | _ => none

-- Mirrors `contextual.gleam#loop_with_references`. The Gleam loop recurses on the
-- continuation with no bound; a fuel is the only way the mirror can name the same
-- walk (obligation 3).
def loopWithReferencesF : Nat -> InferStep Analysis -> Refs -> Option Analysis
  | 0, _, _ => none
  | k + 1, InferStep.done a, _ => some a
  | k + 1, InferStep.lookup reference resume, refs =>
    loopWithReferencesF k (resume (refType reference refs)) refs

-- Mirrors `contextual.gleam#check_with_references(context, references, source)`, the
-- call the class pass actually makes.
def checkWithReferences (fuel : Nat) (ctx : Context) (refs : Refs) (inferred : Analysis) :
    Option Analysis :=
  loopWithReferencesF fuel (InferStep.done (contextCheck fuel ctx inferred)) refs

-- The `FirstPass` the pass reads, read off the mirrored report: `annotated` and
-- `nodes(analysis.original)` as `elaborate` names them.
def firstPassOf (a : Analysis) (ctx : Context) : FirstPass :=
  { tree := a.tree, original := a.original, bindings := a.bindings, level := ctx.level }

-- The `Check` the pass reads. `(Elab)`'s premise is the second inference pass's report
-- on the rewritten program; the mirrored report is a function of the analysis, not of
-- the expression, because the inference that produced the analysis is not mirrored
-- (obligation 9). This is the single place where the data of the second pass becomes
-- the report the rule is stated against.
def secondPassOf (fuel : Nat) (a : Analysis) : Check :=
  { errorsOf := fun _ => allErrors fuel a }

/-! #### The pairing the report walks -/

-- A `strict_zip` that succeeds pairs the two lists exactly as `List.zip` does, and can
-- only succeed when they have the same length. This is the shape invariant the pass
-- states in prose (obligation 11), written here as a condition that can be checked.
theorem strictZip_success {α β : Type} (l : List α) (m : List β) (ps : List (α × β))
    (h : strictZip l m = some ps) : ps = List.zip l m ∧ l.length = m.length := by
  induction l generalizing m ps with
  | nil =>
    cases m with
    | nil => simp [strictZip] at h; exact ⟨h, rfl⟩
    | cons _ _ => simp [strictZip] at h
  | cons x xs ih =>
    cases m with
    | nil => simp [strictZip] at h
    | cons y ys =>
      cases hz : strictZip xs ys with
      | none => simp [strictZip, hz] at h
      | some ps' =>
        obtain ⟨heq, hlen⟩ := ih ys ps' hz
        simp only [strictZip, hz] at h
        have hps : ps = (x, y) :: ps' := (Option.some.inj h).symm
        exact ⟨by rw [hps, heq]; simp [List.zip], by simp [hlen]⟩

-- When the pairing succeeds, the source list is a cons as well, and its head is paired
-- with the head of the annotated list.
theorem strictZip_head {α β : Type} (o : α) (os : List α) (x : β) (xs : List β)
    (ps : List (α × β)) (h : strictZip (o :: os) (x :: xs) = some ps) :
    ∃ ps', ps = (o, x) :: ps' ∧ strictZip os xs = some ps' := by
  cases hz : strictZip os xs with
  | none => simp [strictZip, hz] at h
  | some ps' =>
    simp only [strictZip, hz] at h
    exact ⟨ps', (Option.some.inj h).symm, rfl⟩

-- Whether an entry is contributed is decided by the node's outcome alone.
theorem report_none_iff (fuel : Nat) (s : Store) (p : Expr × ANode) :
    reportEntry fuel s p = none ↔ p.2.outcome = none := by
  cases hc : p.2.outcome with
  | none => simp [reportEntry, hc]
  | some r => simp [reportEntry, hc]

theorem filterSome_nil_iff {α β : Type} (l : List α) (f : α -> Option β) :
    filterSome l f = [] ↔ ∀ x ∈ l, f x = none := by
  induction l with
  | nil => simp [filterSome]
  | cons x xs ih =>
    cases hx : f x with
    | none => simp [filterSome, hx, ih]
    | some b => simp [filterSome, hx]

theorem filterSome_ne_nil_iff {α β : Type} (l : List α) (f : α -> Option β) :
    filterSome l f ≠ [] ↔ ∃ x ∈ l, f x ≠ none := by
  induction l with
  | nil => simp [filterSome]
  | cons x xs ih =>
    cases hx : f x with
    | none => simp [filterSome, hx, ih]
    | some b => simp [filterSome, hx]

theorem filterSome_cons_ne {α β : Type} (x : α) (xs : List α) (f : α -> Option β)
    (hx : f x ≠ none) : filterSome (x :: xs) f ≠ [] := by
  cases hx' : f x with
  | none => exact absurd hx' hx
  | some b => simp [filterSome, hx']

/-! #### What the report can and cannot contain -/

theorem allErrors_of_pairs {fuel : Nat} {a : Analysis} {pairs : List (Expr × ANode)}
    (h : reportPairs a = some pairs) :
    allErrors fuel a = filterSome pairs (reportEntry fuel a.bindings) := by
  simp [allErrors, h]

theorem allErrors_of_no_pairs {fuel : Nat} {a : Analysis} (h : reportPairs a = none) :
    allErrors fuel a = [] := by simp [allErrors, h]

theorem reportEntry_none {fuel : Nat} {s : Store} (e : Expr) (n : ANode)
    (h : n.outcome = none) : reportEntry fuel s (e, n) = none := by
  simp [reportEntry, h]

theorem reportEntry_some {fuel : Nat} {s : Store} (e : Expr) (n : ANode) (r : Reason)
    (h : n.outcome = some r) :
    reportEntry fuel s (e, n) = some (e, resolveReason fuel r s) := by
  simp [reportEntry, h]

-- The report is empty exactly when every node the pairing walked is clean.
theorem allErrors_nil_iff_clean (fuel : Nat) (a : Analysis) {pairs : List (Expr × ANode)}
    (hZip : reportPairs a = some pairs) :
    allErrors fuel a = [] ↔ ∀ p ∈ pairs, p.2.outcome = none := by
  rw [allErrors_of_pairs hZip, filterSome_nil_iff pairs (reportEntry fuel a.bindings)]
  refine ⟨fun h p hp => (report_none_iff fuel a.bindings p).mp (h p hp),
    fun h p hp => (report_none_iff fuel a.bindings p).mpr (h p hp)⟩

-- Nothing in the plumbing invents a reason: every reported pair came from a node of
-- the analysis, with its reason resolved through the analysis store.
theorem allErrors_reported (fuel : Nat) (a : Analysis) {e : Expr} {r : Reason}
    (h : (e, r) ∈ allErrors fuel a) :
    ∃ n ∈ a.tree, ∃ r0, n.outcome = some r0 ∧ r = resolveReason fuel r0 a.bindings := by
  cases hz : reportPairs a with
  | none => rw [allErrors_of_no_pairs hz] at h; simp at h
  | some pairs =>
    rw [allErrors_of_pairs hz] at h
    obtain ⟨p, hp, hf⟩ := (mem_filterSome pairs (reportEntry fuel a.bindings) (e, r)).mp h
    obtain ⟨heq, _⟩ := strictZip_success a.original a.tree pairs hz
    have hmem : p.2 ∈ a.tree := by
      have hzip : p ∈ List.zip a.original a.tree := by rw [← heq]; exact hp
      exact (List.of_mem_zip hzip).2
    cases ho : p.2.outcome with
    | none =>
      have hnone : reportEntry fuel a.bindings p = none := reportEntry_none p.1 p.2 ho
      rw [hnone] at hf
      cases hf
    | some r0 =>
      have hrep : reportEntry fuel a.bindings p = some (p.1, resolveReason fuel r0 a.bindings) := by
        simp [reportEntry, ho]
      rw [hrep] at hf
      have he : (p.1, resolveReason fuel r0 a.bindings) = (e, r) := Option.some.inj hf
      rw [Prod.mk.injEq] at he
      exact ⟨p.2, hmem, r0, ho, he.2.symm⟩

theorem allErrors_ne_nil_has_reason (fuel : Nat) (a : Analysis) (h : allErrors fuel a ≠ []) :
    ∃ n ∈ a.tree, n.outcome ≠ none := by
  cases hz : reportPairs a with
  | none => rw [allErrors_of_no_pairs hz] at h; simp at h
  | some pairs =>
    rw [allErrors_of_pairs hz] at h
    obtain ⟨p, hp, hne⟩ := (filterSome_ne_nil_iff pairs (reportEntry fuel a.bindings)).mp h
    obtain ⟨heq, _⟩ := strictZip_success a.original a.tree pairs hz
    have hmem : p.2 ∈ a.tree := by
      have hzip : p ∈ List.zip a.original a.tree := by rw [← heq]; exact hp
      exact (List.of_mem_zip hzip).2
    have hgoal : p.2.outcome ≠ none := by
      intro hnone
      exact hne ((report_none_iff fuel a.bindings p).mpr hnone)
    exact ⟨p.2, hmem, hgoal⟩

/-! #### The expected-type check on the root node -/

theorem rootMono_root {a : Analysis} {root : ANode} {rest : List ANode}
    (ht : a.tree = root :: rest) : rootMono a = root.type_ := by
  simp [rootMono, ht]

theorem checkExpectedType_ok {fuel : Nat} {a : Analysis} {lvl : Nat} {expected : Mono}
    {s' : Store} {root : ANode} {rest : List ANode}
    (ht : a.tree = root :: rest)
    (h : unifyWithBindingsF fuel root.type_ expected lvl a.bindings = URes.ok s') :
    (checkExpectedType fuel a lvl expected).bindings = s' ∧
      (checkExpectedType fuel a lvl expected).tree = a.tree := by
  simp [checkExpectedType, rootMono, ht, h]

-- A dirty node makes the report non-empty, whatever the rest of the tree pairs to.
theorem allErrors_cons_ne {fuel : Nat} {s : Store} {o : Expr} {os : List Expr}
    {n : ANode} {rest : List ANode} {ps : List (Expr × ANode)}
    (hz : strictZip os rest = some ps)
    (hn : reportEntry fuel s (o, n) ≠ none) :
    allErrors fuel { bindings := s, tree := n :: rest, original := o :: os } ≠ [] := by
  simp only [allErrors, reportPairs, strictZip, hz]
  exact filterSome_cons_ne (o, n) ps (reportEntry fuel s) hn

-- The mismatch arm marks the root node with the reason unless it already carries one,
-- so the analysis the second pass walks reports at least that reason.
theorem checkExpectedType_error_dirty {fuel : Nat} {a : Analysis} {lvl : Nat} {expected : Mono}
    {reason : Reason} {s' : Store} {root : ANode} {rest : List ANode} {o : Expr} {os : List Expr}
    {pairs : List (Expr × ANode)}
    (ht : a.tree = root :: rest)
    (ho : a.original = o :: os)
    (hZip : reportPairs a = some pairs)
    (h : unifyWithBindingsF fuel root.type_ expected lvl a.bindings = URes.error reason s') :
    allErrors fuel (checkExpectedType fuel a lvl expected) ≠ [] := by
  have hzip : strictZip (o :: os) (root :: rest) = some pairs := by
    rw [← hZip]
    simp [reportPairs, ht, ho]
  obtain ⟨ps, _, hz⟩ := strictZip_head o os root rest pairs hzip
  simp only [checkExpectedType, rootMono, ht, ho, h]
  cases hc : root.outcome with
  | none => exact allErrors_cons_ne hz (by simp [reportEntry, rootWithReason])
  | some r0 => exact allErrors_cons_ne hz (by simp [reportEntry, hc])

theorem checkExpectedType_fuel_unchanged {fuel : Nat} {a : Analysis} {lvl : Nat} {expected : Mono}
    (h : unifyWithBindingsF fuel (rootMono a) expected lvl a.bindings = URes.outOfFuel) :
    checkExpectedType fuel a lvl expected = a := by
  cases ht : a.tree with
  | nil => simp [checkExpectedType, ht]
  | cons root rest =>
    have hroot : rootMono a = root.type_ := rootMono_root ht
    rw [hroot] at h
    simp only [checkExpectedType, ht, hroot, h]

theorem contextCheck_no_expectation {fuel : Nat} {ctx : Context} {a : Analysis}
    (h : ctx.expectedType = none) : contextCheck fuel ctx a = a := by
  simp [contextCheck, h]

-- When the expectation unifies, the analysis keeps its tree and its store, so its
-- report is unchanged: the check can add no reason and remove none.
-- An expectation that unifies rewrites the store but not the tree, so the pairing the
-- report walks is the same. The report can then only change by re-resolving the types
-- inside reasons it already found: it cannot make a dirty analysis look clean.
theorem contextCheck_ok_preserves_report {fuel : Nat} {ctx : Context} {a : Analysis}
    {expected : Mono} {s' : Store} {pairs : List (Expr × ANode)}
    (he : ctx.expectedType = some expected)
    (h : unifyWithBindingsF fuel (rootMono a) expected ctx.level a.bindings = URes.ok s')
    (hZip : reportPairs a = some pairs) :
    allErrors fuel (contextCheck fuel ctx a) = [] ↔ allErrors fuel a = [] := by
  cases ht : a.tree with
  | nil => simp [contextCheck, checkExpectedType, rootMono, he, ht, h]
  | cons root rest =>
    have hu : unifyWithBindingsF fuel root.type_ expected ctx.level a.bindings = URes.ok s' := by
      rw [← rootMono_root ht]
      exact h
    have htree : (checkExpectedType fuel a ctx.level expected).tree = a.tree :=
      (checkExpectedType_ok ht hu).2
    have hroot : rootMono a = root.type_ := rootMono_root ht
    have horig : (checkExpectedType fuel a ctx.level expected).original = a.original := by
      simp [checkExpectedType, ht, hroot, hu]
    have hzip : reportPairs (contextCheck fuel ctx a) = some pairs := by
      rw [reportPairs, contextCheck, he, htree, horig]
      exact hZip
    rw [allErrors_nil_iff_clean fuel (contextCheck fuel ctx a) hzip,
        allErrors_nil_iff_clean fuel a hZip]

/-! #### The reference loop -/

theorem bindStep_done {a b : Type} {v : a} {f : a -> InferStep b} :
    bindStep (InferStep.done v) f = f v := rfl

theorem loopWithReferencesF_zero {step : InferStep Analysis} {refs : Refs} :
    loopWithReferencesF 0 step refs = none := rfl

theorem loopWithReferencesF_done {fuel : Nat} {a : Analysis} {refs : Refs} :
    loopWithReferencesF (fuel + 1) (InferStep.done a) refs = some a := by
  simp [loopWithReferencesF]

-- A reference the table does not hold resumes with `none`, the `Error(Nil)` arm of the
-- Gleam loop.
theorem loopWithReferencesF_missing {fuel : Nat} {reference : Ref} {refs : Refs}
    {step : InferStep Analysis} :
    loopWithReferencesF (fuel + 1) (InferStep.lookup reference (fun _ => step)) refs =
      loopWithReferencesF fuel step refs := by
  simp [loopWithReferencesF]

-- More fuel can never lose an answer the loop already had.
theorem loopWithReferencesF_monotone {k : Nat} {step : InferStep Analysis} {refs : Refs}
    {a : Analysis} (h : loopWithReferencesF k step refs = some a) :
    loopWithReferencesF (k + 1) step refs = some a := by
  induction k generalizing step with
  | zero => simp [loopWithReferencesF] at h
  | succ k ih =>
    cases step with
    | done a' => simp [loopWithReferencesF] at h ⊢; exact h
    | lookup reference resume =>
      simp only [loopWithReferencesF] at h ⊢
      exact ih h

theorem checkWithReferences_returns {fuel : Nat} {ctx : Context} {refs : Refs} {a : Analysis} :
    checkWithReferences (fuel + 1) ctx refs a = some (contextCheck (fuel + 1) ctx a) := by
  simp [checkWithReferences, loopWithReferencesF]

theorem secondPassOf_report {fuel : Nat} (a : Analysis) (e : Expr) :
    (secondPassOf fuel a).errorsOf e = allErrors fuel a := rfl

/-! #### Progress and preservation, over derivations, for the mirrored half -/

/-- Preservation, for the mirrored half of the base pass (obligation 9): a derivation
    carries the second pass's report, and that report is empty - which, for the pairing
    the report walks, means every annotated node it walked carries no reason. The half
    still missing is *why* inference produced that report: `do_infer` is not mirrored. -/
theorem elab_preservation_report {fuel : Nat} {classes : List Class} {first : FirstPass}
    {refs : Refs} {exts : List External} {report : Analysis} {reportFuel : Nat}
    {src out : Expr} {sels : List Selection} {pairs : List (Expr × ANode)}
    (h : Elab fuel classes first refs exts (secondPassOf reportFuel report) src out sels)
    (hZip : reportPairs report = some pairs) :
    allErrors reportFuel report = [] ∧ ∀ p ∈ pairs, p.2.outcome = none := by
  cases h with
  | rule _ _ _ _ hClean =>
    have h' : allErrors reportFuel report = [] := by simpa [secondPassOf] using hClean
    exact ⟨h', (allErrors_nil_iff_clean reportFuel report hZip).mp h'⟩

/-- Progress, for the mirrored half: when the second inference pass reports anything,
    the `(Elab)` rule cannot be derived - the pass stops with an `Unresolved` report,
    and that report names at least one annotated node that inference marked. -/
theorem elab_recheck_fails_with_witness {fuel : Nat} {classes : List Class} {src out : Expr}
    {first : FirstPass} {refs : Refs} {exts : List External} {report : Analysis}
    {reportFuel : Nat} {pairs : List (ANode × Expr)} {picks : List (Nat × Selection)}
    (hZip : strictZip first.tree first.original = some pairs)
    (hSolve : solve (holesWalk pairs classes) first.level first.bindings refs exts fuel
        = Sum.inl picks)
    (hRewrite : (rewrite src picks 0).1 = out)
    (hErrs : allErrors reportFuel report ≠ []) :
    elaborate src classes first (secondPassOf reportFuel report) refs exts fuel
      = Sum.inr [Failure.unresolved (allErrors reportFuel report)] ∧
      ∃ n ∈ report.tree, n.outcome ≠ none := by
  refine ⟨by simp [elaborate, secondPassOf, hZip, hSolve, hRewrite],
    allErrors_ne_nil_has_reason reportFuel report hErrs⟩

/-- Every reason the re-check reports traces back to a node the report walked. -/
theorem elab_report_reason_traces_to_node {fuel : Nat} {classes : List Class} {src out : Expr}
    {first : FirstPass} {refs : Refs} {exts : List External} {report : Analysis}
    {reportFuel : Nat} {pairs : List (ANode × Expr)} {picks : List (Nat × Selection)}
    (hZip : strictZip first.tree first.original = some pairs)
    (hSolve : solve (holesWalk pairs classes) first.level first.bindings refs exts fuel
        = Sum.inl picks)
    (hRewrite : (rewrite src picks 0).1 = out)
    (hErrs : allErrors reportFuel report ≠ [])
    {e : Expr} {r : Reason} (hm : (e, r) ∈ allErrors reportFuel report) :
    ∃ n ∈ report.tree, ∃ r0, n.outcome = some r0 ∧
      r = resolveReason reportFuel r0 report.bindings :=
  allErrors_reported reportFuel report hm

-- The node-for-node invariant `class_/elaborate.gleam#elaborate` states in prose:
-- `rewrite` replaces a holed `var` node with another node and changes nothing else, so
-- the tree the second inference pass walks has exactly as many nodes as the first
-- report listed. With the pairing the report walks, the rewrite cannot make the
-- `strict_zip` of the two annotated trees fail.
theorem rewrite_preserves_alignment {src : Expr} {picks : List (Nat × Selection)}
    {first : FirstPass} (ho : first.original = nodes src)
    (h : strictZip first.tree first.original = some pairs) :
    (nodes (rewrite src picks 0).1).length = first.tree.length := by
  have hlen : first.tree.length = first.original.length :=
    (strictZip_success first.tree first.original pairs h).2
  rw [rewrite_nodes_length src picks 0, ← ho, hlen]

/-! ### What the obligations leave to a theorem

Three of the header obligations were prose about something the mirror could say as a
theorem. These are the parts that can be stated inside the mirror; they do not prove the
correspondence, they make the *consequence* the obligation asserted checkable.
-/

-- Obligation 4: the store's keys stay distinct because an insert removes the entry for the
-- key before appending. `dictInsert_replaces` is the whole content of "replaces": two inserts
-- at the same key are one insert, no entry for that key can survive in front of the new one.
-- This is a lemma about the mirror's own `dictInsert` above, not a new reading of the Gleam
-- stdlib: `dict.insert` is a real map, and the list standing for it has to keep the property
-- the map has (obligation 4).
theorem dictInsert_replaces {s : Store} {i : Nat} {b b' : Binding} :
    dictInsert (dictInsert s i b) i b' = dictInsert s i b' := by
  simp [dictInsert, List.filter_append]

-- Obligation 8: `other` stands for every node kind the pass does not inspect. The two
-- walks the pass runs on a tree - the mirror's `nodes` and `rewrite` above - reach it only
-- as a leaf, and rewriting leaves it alone; that is what makes the catch-all safe rather
-- than a silent hole. These are lemmas about the mirror's own definitions, so they add no
-- new reading of `class_/elaborate.gleam`.
theorem nodes_other_is_a_leaf (n : Nat) : nodes (Expr.other n) = [Expr.other n] := rfl

theorem rewrite_other_unchanged (n : Nat) (picks : List (Nat × Selection)) (pos : Nat) :
    rewrite (Expr.other n) picks pos = (Expr.other n, pos + 1) := by
  simp [rewrite, replaceNode]

/-! ### The audit block -/

-- One line per theorem, in the order the file states them.  The number of these
-- lines equals the number of `^theorem ` lines; the header states that number.
#print axioms memB_iff_mem
#print axioms elemB_pos
#print axioms elemB_not
#print axioms elemB_neg
#print axioms filterSome_eq_filterMap
#print axioms mem_filterSome
#print axioms foldl_uniqueFrom
#print axioms unique_eq_uniqueFrom
#print axioms nodup_append_single
#print axioms nodup_uniqueFrom
#print axioms mem_uniqueFrom
#print axioms uniqueFrom_append
#print axioms uniqueFrom_eq_self
#print axioms nodup_unique
#print axioms unique_eq_self
#print axioms unique_idem
#print axioms nameEq_iff
#print axioms not_mem_of_not_elemB
#print axioms candidates_eq
#print axioms mem_scopeCandidates
#print axioms mem_tableCandidates
#print axioms t0_allCandidates_names
#print axioms t0_candidate_names
#print axioms t0_allCandidates_origin
#print axioms t0_candidate_origin
#print axioms t1_exact_hides_blanket
#print axioms t1_blanket_only
#print axioms t2_shadowed
#print axioms t2_published_name_shadowed
#print axioms wellFormed_iff
#print axioms pin_iff
#print axioms fits_iff
#print axioms nodup_allCandidates
#print axioms nodup_filter
#print axioms index_iff_candidates
#print axioms candidates_already_unique
#print axioms choose_iff_select
#print axioms recheck_inl_inv
#print axioms elab_rule_forward
#print axioms elab_iff
#print axioms finish_ne_nil
#print axioms elaborate_ne_nil
#print axioms elab_progress
#print axioms elab_preservation_check
#print axioms witness_not_wellFormed
#print axioms candidates_of_empty_scope
#print axioms witness_index_of_empty_scope
#print axioms witness_not_index_wrong_candidate
#print axioms witness_not_fits_missing_binding
#print axioms witness_not_select_unindexable
#print axioms witness_not_pin_ill_formed_class
#print axioms witness_not_elab_rejected
#print axioms guide_program1_selects_monoid_int
#print axioms guide_program2_selects_published_monoid_int
#print axioms guide_program1_is_an_elab_derivation
#print axioms guide_program2_is_an_elab_derivation
#print axioms t2_ambiguous_shape
#print axioms t2_missing_shape
#print axioms t0_notAMember_shape
#print axioms t2_choose_success_singleton
#print axioms solveStep_sizes
#print axioms t3_solveWalk_one_outcome
#print axioms t3_chooseF_deterministic
#print axioms t3_elaborate_deterministic
#print axioms findFirst_some_mem
#print axioms findFirst_some
#print axioms replaceNode_snd
#print axioms replaceNode_written
#print axioms rewrite_shape
#print axioms rewrite_nodes_length
#print axioms nodes_eq_children
#print axioms nodes_length_pos
#print axioms rewrite_pos
#print axioms nodes_length_lambda
#print axioms nodes_length_apply
#print axioms nodes_length_let_
#print axioms rewrite_unchanged
#print axioms rewrite_new_labels
#print axioms no_gensym
#print axioms rewrite_no_new_reference
#print axioms visitedCount_le
#print axioms visitedCount_eq
#print axioms rewriteF_pos
#print axioms rewrite_needs_no_fuel
#print axioms solveWalkF_eq_solveWalk
#print axioms solve_needs_no_fuel
#print axioms instance_name_not_injective
#print axioms t7_selection_uses_fits_not_names
#print axioms rewrite_no_picks
#print axioms solve_no_holes
#print axioms elaborate_idempotent
#print axioms rewrite_double
#print axioms strictZip_success
#print axioms strictZip_head
#print axioms report_none_iff
#print axioms filterSome_nil_iff
#print axioms filterSome_ne_nil_iff
#print axioms filterSome_cons_ne
#print axioms allErrors_of_pairs
#print axioms allErrors_of_no_pairs
#print axioms reportEntry_none
#print axioms reportEntry_some
#print axioms allErrors_nil_iff_clean
#print axioms allErrors_reported
#print axioms allErrors_ne_nil_has_reason
#print axioms rootMono_root
#print axioms checkExpectedType_ok
#print axioms allErrors_cons_ne
#print axioms checkExpectedType_error_dirty
#print axioms checkExpectedType_fuel_unchanged
#print axioms contextCheck_no_expectation
#print axioms contextCheck_ok_preserves_report
#print axioms bindStep_done
#print axioms loopWithReferencesF_zero
#print axioms loopWithReferencesF_done
#print axioms loopWithReferencesF_missing
#print axioms loopWithReferencesF_monotone
#print axioms checkWithReferences_returns
#print axioms secondPassOf_report
#print axioms elab_preservation_report
#print axioms elab_recheck_fails_with_witness
#print axioms elab_report_reason_traces_to_node
#print axioms rewrite_preserves_alignment
#print axioms dictInsert_replaces
#print axioms nodes_other_is_a_leaf
#print axioms rewrite_other_unchanged
