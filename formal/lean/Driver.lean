import Theorems

/-!
# The corpus driver

This file holds **no theorems**. It is a machine: it reads the fixtures in
`formal/lean/corpus/`, feeds them to the mirror in `Theorems.lean`, and prints one line per
case in the same text the Gleam harness prints for the real pass.
`formal/lean/check_corpus.sh` runs both and compares them.

Read it as a checker, not as a proof: it says the mirror decides the same dictionary as the
pass on these inputs. It cannot say the mirror *is* the pass — that correspondence stays a
cited obligation (`formal/README.md`, `docs/world/entities/formal.mirror-coverage.md`).

Two things make the comparison honest:

* the first inference pass is not mirrored (obligation 9), so a fixture *carries* it and this
  file prints it back out while the Gleam harness recomputes its copy. A fixture that no
  longer describes what `contextual` produces shows up as a mismatch in the `fp` half of the
  line rather than as a silent lie;
* anything outside the mirror's model is a parse error here, so a case cannot quietly lean on
  an unmodelled node, reference or reason. `formal/lean/census.sh` prints that boundary.

The parsers carry a fuel number so that they terminate by construction; the number is a
recursion bound on this driver, not a property of the pass.

Usage: `lake env lean Driver.lean <corpus-dir> <case-id> ...`
-/

-- ------------------------------------------------------------------ the grammar

inductive Tok : Type
  | lp
  | rp
  | atom : String -> Tok
deriving Repr, DecidableEq

def showTok : Tok -> String
  | Tok.lp => "("
  | Tok.rp => ")"
  | Tok.atom a => a

-- Parens are their own tokens; everything else is one atom, quoted strings included.
def tokenize (s : String) : List Tok :=
  let spaced := ((s.replace "(" " ( ").replace ")" " ) ")
  spaced.splitOn " " |>.filter (fun t => !t.isEmpty)
    |>.map (fun t => if t == "(" then Tok.lp else if t == ")" then Tok.rp else Tok.atom t)

-- A parser consumes tokens and returns a value plus what is left. `fuel` bounds the
-- recursion; every call passes a smaller number.
abbrev P (alpha : Type) := Nat -> List Tok -> Except String (alpha × List Tok)

def joinWith (sep : String) (xs : List String) : String :=
  match xs with
  | [] => ""
  | [x] => x
  | x :: rest => x ++ sep ++ joinWith sep rest

def err {alpha : Type} (what : String) (rest : List Tok) : Except String alpha :=
  Except.error ("near " ++ what ++ ", left: " ++ joinWith ", " (rest.map showTok))

def takeAtom : P String
  | _, Tok.atom a :: rest => Except.ok (a, rest)
  | _, rest => err "an atom" rest

def takeLp : P Unit
  | _, Tok.lp :: rest => Except.ok ((), rest)
  | _, rest => err "(" rest

def takeRp : P Unit
  | _, Tok.rp :: rest => Except.ok ((), rest)
  | _, rest => err ")" rest

def takeWord (w : String) : P Unit := fun fuel ts =>
  takeAtom fuel ts >>= fun (a, rest) => if a == w then Except.ok ((), rest) else err w rest

def takeNat : P Nat
  | fuel, ts =>
      takeAtom fuel ts >>= fun (a, rest) =>
      match String.toNat? a with
      | some n => Except.ok (n, rest)
      | none => Except.error ("not a number: " ++ a)

-- A quoted atom as the Gleam printers write it: `"monoid"`. The corpus only ever quotes
-- labels without spaces, so unquoting is stripping the pair of quotes.
def unquote (a : String) : String :=
  if a.startsWith "\"" && a.endsWith "\"" then
    String.ofList (((String.toList a).drop 1).dropLast)
  else
    a

def dropColon (a : String) : String :=
  if a.endsWith ":" then String.ofList ((String.toList a).dropLast) else a

-- ---------------------------------------------------------------- types and rows

def parseLeafTy : String -> Option Ty
  | "int" => some Ty.integer
  | "string" => some Ty.string
  | "binary" => some Ty.binary
  | "empty" => some Ty.empty
  | "never" => some Ty.never
  | _ => none

-- A type: either a bare leaf, or a bracketed constructor.
def parseType : P Ty
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      match ts with
      | Tok.atom w :: rest =>
          match parseLeafTy w with
          | some t => Except.ok (t, rest)
          | none => err "a type constructor" ts
      | Tok.lp :: Tok.atom w :: rest =>
          match w with
          | "v" => takeNat fuel rest >>= fun (n, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.var false n, r)
          | "q" => takeNat fuel rest >>= fun (n, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.var true n, r)
          | "->" => parseType fuel rest >>= fun (a, r) =>
              parseType fuel r >>= fun (e, r) =>
              parseType fuel r >>= fun (x, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.arrow a e x, r)
          | "list" => parseType fuel rest >>= fun (t, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.list t, r)
          | "promise" => parseType fuel rest >>= fun (t, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.promise t, r)
          | "rec" => parseType fuel rest >>= fun (t, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.record t, r)
          | "uni" => parseType fuel rest >>= fun (t, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.union t, r)
          | "field" => takeAtom fuel rest >>= fun (l, r) =>
              parseType fuel r >>= fun (t, r) =>
              parseType fuel r >>= fun (more, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.rowExtend l t more, r)
          | "effect" => takeAtom fuel rest >>= fun (l, r) =>
              parseType fuel r >>= fun (lift, r) =>
              parseType fuel r >>= fun (reply, r) =>
              parseType fuel r >>= fun (more, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Ty.effectExtend l lift reply more, r)
          | other => Except.error ("unknown type constructor: " ++ other)
      | ts => err "a type" ts

-- ------------------------------------------------------------------------ refs

def parseRef : P Ref
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      takeLp fuel ts >>= fun (_, ts) =>
      takeWord "ref" fuel ts >>= fun (_, ts) =>
      match ts with
      | Tok.atom "content" :: rest => takeNat fuel rest >>= fun (k, r) =>
          takeRp fuel r >>= fun (_, r) => pure (Ref.content k, r)
      | Tok.atom "pinned" :: rest => takeNat fuel rest >>= fun (k, r) =>
          takeRp fuel r >>= fun (_, r) => pure (Ref.pinned k, r)
      | Tok.atom w :: _ => Except.error ("reference outside the mirror: " ++ w)
      | rest => err "content or pinned" rest

-- ---------------------------------------------------------------------- the IR

-- The node kinds the mirror folds into `Expr.other`. The name is what a fixture carries;
-- the number is what the mirror carries. `census.sh` prints the counts: `ir/tree.gleam` has
-- 21 constructors, the mirror names 5, these 16 sit behind one catch-all (obligation 8).
def otherKinds : List String :=
  ["Integer", "String", "Binary", "Builtin", "Extend", "Select", "Overwrite", "Tag", "Case",
    "Perform", "Handle", "Tail", "Cons", "Vacant", "Empty", "NoCases"]

def otherKindNumber (w : String) : Option Nat := go 1 otherKinds
where
  go : Nat -> List String -> Option Nat
    | _, [] => none
    | i, x :: xs => if x == w then some i else go (i + 1) xs

def otherKindName (n : Nat) : String :=
  match otherKinds.drop (n - 1) with
  | w :: _ => w
  | [] => "?" ++ toString n

def parseExpr : P Expr
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      takeLp fuel ts >>= fun (_, ts) =>
      match ts with
      | Tok.atom w :: rest =>
          match w with
          | "var" => takeAtom fuel rest >>= fun (l, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Expr.var l, r)
          | "lambda" => takeAtom fuel rest >>= fun (l, r) =>
              parseExpr fuel r >>= fun (b, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Expr.lambda l b, r)
          | "apply" => parseExpr fuel rest >>= fun (f, r) =>
              parseExpr fuel r >>= fun (a, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Expr.apply f a, r)
          | "let" => takeAtom fuel rest >>= fun (l, r) =>
              parseExpr fuel r >>= fun (v, r) =>
              parseExpr fuel r >>= fun (b, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Expr.let_ l v b, r)
          | "ref" => parseRef fuel (Tok.lp :: Tok.atom "ref" :: rest) >>= fun (k, r) => pure (Expr.reference k, r)
          | "other" => takeAtom fuel rest >>= fun (w, r) =>
              match otherKindNumber w with
              | none => Except.error ("node kind outside the mirror table: " ++ w)
              | some n => takeAtom fuel r >>= fun (_, r) =>
                  takeRp fuel r >>= fun (_, r) => pure (Expr.other n, r)
          | other => Except.error ("node constructor outside the mirror: " ++ other)
      | rest => err "a node constructor" rest

-- --------------------------------------------------------------------- reasons

def parseReason : P Reason
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      match ts with
      | Tok.atom "recursive" :: rest => Except.ok (Reason.recursive, rest)
      | Tok.lp :: Tok.atom "ref" :: _ => parseRef fuel ts >>= fun (k, r) =>
          pure (Reason.missingReference k, r)
      | Tok.lp :: Tok.atom w :: rest =>
          match w with
          | "missing_var" => takeAtom fuel rest >>= fun (a, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Reason.missingVariableName (unquote a), r)
          | "missing_row" => takeAtom fuel rest >>= fun (a, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Reason.missingRow (unquote a), r)
          | "mismatch" => parseType fuel rest >>= fun (x, r) =>
              parseType fuel r >>= fun (y, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Reason.typeMismatch x y, r)
          | "same_tail" => parseType fuel rest >>= fun (x, r) =>
              parseType fuel r >>= fun (y, r) =>
              takeRp fuel r >>= fun (_, r) => pure (Reason.sameTail x y, r)
          | other => Except.error ("reason outside the mirror: " ++ other)
      | ts => err "a reason" ts

-- ------------------------------------------------- store entries, scopes, nodes

def parseBinding : P Binding
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      takeLp fuel ts >>= fun (_, ts) =>
      match ts with
      | Tok.atom "bound" :: rest => parseType fuel rest >>= fun (t, r) =>
          takeRp fuel r >>= fun (_, r) => pure (Binding.bound t, r)
      | Tok.atom "unbound" :: rest => takeNat fuel rest >>= fun (n, r) =>
          takeRp fuel r >>= fun (_, r) => pure (Binding.unbound n, r)
      | rest => err "bound or unbound" rest

def parseScopeEntries : P (List (String × Poly))
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      match ts with
      | Tok.rp :: rest => Except.ok ([], rest)
      | Tok.atom a :: rest =>
          parseType fuel rest >>= fun (t, r) =>
          parseScopeEntries fuel r >>= fun (more, r) =>
          pure ((unquote (dropColon a), t) :: more, r)
      | rest => err "a scope entry" rest

def parseScope : P (List (String × Poly))
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      takeLp fuel ts >>= fun (_, ts) =>
      takeWord "sc" fuel ts >>= fun (_, ts) => parseScopeEntries fuel ts

def parseOutcome : P (Option Reason)
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      match ts with
      | Tok.atom "ok" :: rest => Except.ok (none, rest)
      | Tok.lp :: Tok.atom "err" :: rest =>
          parseReason fuel rest >>= fun (why, r) =>
          takeRp fuel r >>= fun (_, r) => pure (some why, r)
      | rest => err "ok or (err ..)" rest

def parseNode : P ANode
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      parseExpr fuel ts >>= fun (e, ts) =>
      parseOutcome fuel ts >>= fun (outcome, ts) =>
      parseType fuel ts >>= fun (ty, ts) =>
      parseType fuel ts >>= fun (eff, ts) =>
      parseScope fuel ts >>= fun (sc, ts) =>
      pure ({ expr := e, outcome := outcome, type_ := ty, effect := eff, scope := sc }, ts)

-- ------------------------------------------------------------------ a fixture

structure Case where
  id : String
  -- The package test this case's program and class table come from. Provenance only: the
  -- driver never reads it, but a fixture naming no test is a fixture nobody can trace.
  fromTest : String
  expect : String
  fuel : Nat
  classes : List Class
  refs : Refs
  exts : List External
  src : Expr
  level : Nat
  bindings : Store
  nodes : List ANode
  originals : List Expr
  -- The second-pass report the fixture records. A fixture carries only the reason half of
  -- each error: the class pass never reads the annotation attached to it, it re-reports it.
  chkErrors : List (Expr × Reason)
  -- The inference pass over the program the first run returned, present only for a case the
  -- pass rewrote. The second run's source tree is not recorded: it is the mirror's own
  -- output, so the re-elaboration is the mirror feeding itself.
  again : Bool
  level2 : Nat
  bindings2 : Store
  nodes2 : List ANode

def parseLine (line : String) : Except String (String × List Tok) :=
  match tokenize line with
  | Tok.atom key :: rest => Except.ok (key, rest)
  | _ => Except.error ("a line must start with a field name: " ++ line)

def collectErrors : P (List (Expr × Reason))
  | 0, ts => err "fuel" ts
  | fuel + 1, ts =>
      match ts with
      | [] => Except.ok ([], [])
      | _ => parseReason fuel ts >>= fun (r, rest) =>
          collectErrors fuel rest >>= fun (more, _) =>
          pure ((Expr.other 0, r) :: more, [])

def fieldOf (fuel : Nat) (acc : Case) (line : String) : Except String Case := do
  let (key, ts) ← parseLine line
  match key with
  | "id" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with id := value }
  | "from_test" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with fromTest := value }
  | "expect" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with expect := value }
  | "fuel" =>
      let (value, _) ← takeNat fuel ts
      pure { acc with fuel := value }
  | "class" => do
      let (label, ts) ← takeAtom fuel ts
      let (parameter, ts) ← takeNat fuel ts
      let (dictionary, _) ← parseType fuel ts
      pure { acc with classes := acc.classes ++ [{ label, parameter, dictionary }] }
  | "reference" => do
      let (k, ts) ← takeNat fuel ts
      let (p, _) ← parseType fuel ts
      pure { acc with refs := acc.refs ++ [(k, p)] }
  | "external" => do
      let (name, ts) ← takeAtom fuel ts
      let (reference, _) ← parseRef fuel ts
      pure { acc with exts := acc.exts ++ [{ name, reference }] }
  | "src" => do
      let (value, _) ← parseExpr fuel ts
      pure { acc with src := value }
  | "level" => do
      let (value, _) ← takeNat fuel ts
      pure { acc with level := value }
  | "binding" => do
      let (k, ts) ← takeNat fuel ts
      let (b, _) ← parseBinding fuel ts
      pure { acc with bindings := acc.bindings ++ [(k, b)] }
  | "node" => do
      let (value, _) ← parseNode fuel ts
      pure { acc with nodes := acc.nodes ++ [value] }
  | "original" => do
      let (value, _) ← parseExpr fuel ts
      pure { acc with originals := acc.originals ++ [value] }
  | "level2" => do
      let (value, _) ← takeNat fuel ts
      pure { acc with level2 := value, again := true }
  | "binding2" => do
      let (k, ts) ← takeNat fuel ts
      let (b, _) ← parseBinding fuel ts
      pure { acc with bindings2 := acc.bindings2 ++ [(k, b)] }
  | "node2" => do
      let (value, _) ← parseNode fuel ts
      pure { acc with nodes2 := acc.nodes2 ++ [value] }
  | "chk" =>
      match ts with
      | Tok.atom "clean" :: _ => pure { acc with chkErrors := [] }
      | Tok.atom "unresolved" :: rest => do
          let (errs, _) ← collectErrors fuel rest
          pure { acc with chkErrors := errs }
      | _ => Except.error ("bad chk line: " ++ line)
  | other => Except.error ("unknown field: " ++ other)

-- 200 000 is far above the longest fixture; the bound is there so the parsers cannot loop,
-- and a fixture that needs more would be rejected rather than hung on.
def corpusFuel : Nat := 200000

def emptyCase : Case :=
  { id := "", fromTest := "", expect := "", fuel := 0, classes := [], refs := [], exts := []
    src := Expr.other 0, level := 0, bindings := [], nodes := [], originals := []
    chkErrors := []
    again := false, level2 := 0, bindings2 := [], nodes2 := [] }

def parseCase (lines : List String) : Except String Case := go lines emptyCase
where
  go : List String -> Case -> Except String Case
    | [], acc => pure acc
    | line :: rest, acc => do
        let acc ← fieldOf corpusFuel acc line
        go rest acc

-- ------------------------------------------------------------------- printing

partial def printTy : Ty -> String
  | Ty.var false n => "(v " ++ toString n ++ ")"
  | Ty.var true n => "(q " ++ toString n ++ ")"
  | Ty.arrow a e r => "(-> " ++ printTy a ++ " " ++ printTy e ++ " " ++ printTy r ++ ")"
  | Ty.binary => "binary"
  | Ty.integer => "int"
  | Ty.string => "string"
  | Ty.empty => "empty"
  | Ty.never => "never"
  | Ty.list t => "(list " ++ printTy t ++ ")"
  | Ty.promise t => "(promise " ++ printTy t ++ ")"
  | Ty.record r => "(rec " ++ printTy r ++ ")"
  | Ty.union r => "(uni " ++ printTy r ++ ")"
  | Ty.rowExtend l t more => "(field " ++ l ++ " " ++ printTy t ++ " " ++ printTy more ++ ")"
  | Ty.effectExtend l lift reply more =>
      "(effect " ++ l ++ " " ++ printTy lift ++ " " ++ printTy reply ++ " " ++ printTy more ++ ")"

def quote (s : String) : String := "\"" ++ s ++ "\""

def printRef : Ref -> String
  | Ref.content k => "(ref content " ++ toString k ++ ")"
  | Ref.pinned k => "(ref pinned " ++ toString k ++ ")"
  | Ref.packageRef n => "(UNSUPPORTED Reference Package " ++ n ++ ")"
  | Ref.versionRef n v => "(UNSUPPORTED Reference Version " ++ n ++ " " ++ toString v ++ ")"
  | Ref.relativeRef l => "(UNSUPPORTED Reference Relative " ++ l ++ ")"

partial def printExpr : Expr -> String
  | Expr.var l => "(var " ++ l ++ ")"
  | Expr.lambda l b => "(lambda " ++ l ++ " " ++ printExpr b ++ ")"
  | Expr.apply f a => "(apply " ++ printExpr f ++ " " ++ printExpr a ++ ")"
  | Expr.let_ l v b => "(let " ++ l ++ " " ++ printExpr v ++ " " ++ printExpr b ++ ")"
  | Expr.reference r => printRef r
  | Expr.other n => "(other " ++ otherKindName n ++ " 0)"

partial def printReason : Reason -> String
  | Reason.missingVariableName n => "(missing_var " ++ quote n ++ ")"
  | Reason.missingReference r => printRef r
  | Reason.typeMismatch x y => "(mismatch " ++ printTy x ++ " " ++ printTy y ++ ")"
  | Reason.missingRow l => "(missing_row " ++ quote l ++ ")"
  | Reason.recursive => "recursive"
  | Reason.sameTail x y => "(same_tail " ++ printTy x ++ " " ++ printTy y ++ ")"

def printProblem : IllFormed -> String
  | IllFormed.notARecordRow => "not_a_record_row"
  | IllFormed.unusedParameter => "unused_parameter"
  | IllFormed.parameterIsRowTail => "parameter_is_row_tail"

-- The pass renders a candidate id as `name@<cid text>`, and the cid spelling belongs to the
-- caller; the mirror spells a reference `(ref content k)`. So the corpus compares candidate
-- names and leaves the cid spelling out of the line, exactly as the Gleam harness does.
def beforeAt (s : String) : String :=
  match s.splitOn "@" with
  | name :: _ => name
  | [] => s

def printFailure : Failure -> String
  | Failure.missing c h => "(missing " ++ c ++ " " ++ h ++ ")"
  | Failure.ambiguous c h ids =>
      "(ambiguous " ++ c ++ " " ++ h ++ " " ++ joinWith " " (ids.map beforeAt) ++ ")"
  | Failure.undetermined c => "(undetermined " ++ c ++ ")"
  | Failure.classMismatch c why => "(class_mismatch " ++ c ++ " " ++ printReason why ++ ")"
  | Failure.notAMember c i why =>
      "(not_a_member " ++ c ++ " " ++ i ++ " " ++ printReason why ++ ")"
  | Failure.classIllFormed c p => "(class_ill_formed " ++ c ++ " " ++ printProblem p ++ ")"
  | Failure.unresolved errs =>
      "(unresolved " ++ joinWith " " (errs.map (fun e => printReason e.snd)) ++ ")"
  | Failure.malformed => "(malformed)"
  | Failure.stuck label => "(stuck " ++ label ++ ")"

def printOrigin : Origin -> String
  | Origin.inScope => "in-scope"
  | Origin.published r => printRef r

def printSelection : Selection -> String
  | { className, inst, head, origin } =>
      "(instance " ++ className ++ " " ++ inst ++ " " ++ head ++ " " ++ printOrigin origin ++ ")"

def printBinding : Binding -> String
  | Binding.bound t => "(bound " ++ printTy t ++ ")"
  | Binding.unbound n => "(unbound " ++ toString n ++ ")"

def printScope (sc : List (String × Poly)) : String :=
  match sc with
  | [] => "(sc)"
  | _ => "(sc " ++ joinWith " " (sc.map (fun e => e.fst ++ ":" ++ printTy e.snd)) ++ ")"

def printNode (n : ANode) : String :=
  "node " ++ printExpr n.expr ++ " "
    ++ (match n.outcome with
      | none => "ok"
      | some why => "(err " ++ printReason why ++ ")")
    ++ " " ++ printTy n.type_ ++ " " ++ printTy n.effect ++ " " ++ printScope n.scope

-- The first inference pass as the mirror was handed it. The Gleam harness prints its own
-- recomputed copy of the same text, so a fixture that no longer matches real inference fails
-- here instead of quietly describing a stale analysis.
def printFp (c : Case) : String :=
  joinWith " ; "
    (["level " ++ toString c.level]
      ++ c.bindings.map (fun b => "binding " ++ toString b.fst ++ " " ++ printBinding b.snd)
      ++ c.nodes.map printNode
      ++ c.originals.map (fun e => "original " ++ printExpr e))

def firstRun (c : Case) : Sum (Expr × List Selection) (List Failure) :=
  elaborate c.src c.classes
    { tree := c.nodes, original := c.originals, bindings := c.bindings, level := c.level }
    { errorsOf := fun _ => c.chkErrors }
    c.refs c.exts c.fuel

def printRes (c : Case) : String :=
  match firstRun c with
  | .inl (out, picked) =>
      joinWith " " ((picked.map printSelection) ++ ["rewritten " ++ printExpr out])
  | .inr failures => joinWith " " (failures.map printFailure)

def printLine (c : Case) : String :=
  "CORPUS " ++ c.id ++ " fp " ++ printFp c ++ " res " ++ printRes c

/-- The second line for a case the pass rewrote: the mirror's `elaborate` run on the tree its
    own first run returned. That tree is `nodes out`, the mirror's own `nodes` mirroring
    `elaborate.gleam#nodes`, not a copy recorded in the fixture - so the second run is the
    mirror composed with itself. The annotated tree of the second inference pass still comes
    from the fixture, because inference is not mirrored (obligation 9), and `chk` is reused
    because that report is about the same rewritten tree either way. -/
def printIdem (c : Case) : String :=
  match firstRun c with
  | .inl (out, _) =>
      let again :=
        elaborate out c.classes
          { tree := c.nodes2, original := nodes out, bindings := c.bindings2, level := c.level2 }
          { errorsOf := fun _ => c.chkErrors }
          c.refs c.exts c.fuel
      let fp :=
        joinWith " ; "
          (["level " ++ toString c.level2]
            ++ c.bindings2.map (fun b => "binding " ++ toString b.fst ++ " " ++ printBinding b.snd)
            ++ c.nodes2.map printNode
            ++ (nodes out).map (fun e => "original " ++ printExpr e))
      let res :=
        match again with
        | .inl (out2, picked) =>
            joinWith " " ((picked.map printSelection) ++ ["rewritten " ++ printExpr out2])
        | .inr failures => joinWith " " (failures.map printFailure)
      "IDEM " ++ c.id ++ " fp " ++ fp ++ " res " ++ res
  | .inr _ => ""

-- -------------------------------------------------------------- an unifier probe

/-- One unifier probe: the two types and the store the Gleam harness feeds to
`unify_with_bindings` in `type_/binding/unify.gleam`. The Gleam half computes its line from
the table in `corpus_harness.gleam`; this file rebuilds it from the fixture and runs the
mirror's `unifyWithBindingsF`, `occursF`, `rewriteRowF` and `rewriteEffectF`. The gate
compares the two lines. Agreement here pins which arm of the worklist loop ran and what the
store looked like afterwards; it is not a theorem that the Lean definitions are the Gleam
functions. -/
structure Probe where
  id : String
  -- Which Gleam function the probe is about, e.g. `unify.gleam#rewrite_row`.
  pins : String
  -- The arm of that function the probe exercises, spelled so the gate can list coverage.
  arm : String
  expect : String
  fuel : Nat
  level : Nat
  t1 : Ty
  t2 : Ty
  store : Store

def emptyProbe : Probe :=
  { id := "", pins := "", arm := "", expect := "", fuel := 0, level := 0
    t1 := Ty.empty, t2 := Ty.empty, store := [] }

-- A Gleam `Dict` has no iteration order, and the mirror's store is an association list built
-- by `filter`-then-append, so both sides sort by index before printing. Written out as an
-- insertion sort because this Lean toolchain has no `List.sort` (the same reason
-- `sortLabels` is written out in Theorems.lean).
def insertByIndex (entry : Nat × Binding) (list : Store) : Store :=
  match list with
  | [] => [entry]
  | x :: xs => if entry.fst < x.fst then entry :: x :: xs else x :: insertByIndex entry xs

def sortStore : Store -> Store
  | [] => []
  | x :: xs => insertByIndex x (sortStore xs)

def printStore (s : Store) : String :=
  joinWith " " (List.map (fun e =>
    "binding " ++ toString e.fst ++ " " ++ printBinding e.snd) (sortStore s))

def printURes : URes -> String
  | URes.ok s => "(ok " ++ printStore s ++ ")"
  | URes.error r s => "(error " ++ printReason r ++ " " ++ printStore s ++ ")"
  | URes.outOfFuel => "(out-of-fuel)"

def probeField (fuel : Nat) (acc : Probe) (line : String) : Except String Probe := do
  let (key, ts) ← parseLine line
  match key with
  | "id" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with id := value }
  | "pins" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with pins := value }
  | "arm" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with arm := value }
  | "expect" =>
      let (value, _) ← takeAtom fuel ts
      pure { acc with expect := value }
  | "fuel" =>
      let (value, _) ← takeNat fuel ts
      pure { acc with fuel := value }
  | "level" =>
      let (value, _) ← takeNat fuel ts
      pure { acc with level := value }
  | "probe" => do
      let (left, ts) ← parseType fuel ts
      let (right, _) ← parseType fuel ts
      pure { acc with t1 := left, t2 := right }
  | "binding" => do
      let (key, ts) ← takeNat fuel ts
      let (binding, _) ← parseBinding fuel ts
      pure { acc with store := acc.store ++ [(key, binding)] }
  | other => Except.error ("unknown probe field: " ++ other)

def parseProbe (lines : List String) : Except String Probe := go lines emptyProbe
where
  go : List String -> Probe -> Except String Probe
    | [], acc => pure acc
    | line :: rest, acc => do
        let acc ← probeField corpusFuel acc line
        go rest acc

-- The mirror's unifier is bounded by fuel (obligation 3); the Gleam loop is not. A probe is
-- meaningful only while the bound is far above the worklist the probe runs, so the fixture's
-- `fuel` is echoed in the line and the gate shows `(out-of-fuel)` if a probe ever gets that
-- close to the bound.
def printProbeLine (p : Probe) : String :=
  "UNI " ++ p.id ++ " lvl " ++ toString p.level
    ++ " store " ++ printStore p.store
    ++ " t1 " ++ printTy p.t1
    ++ " t2 " ++ printTy p.t2
    ++ " res " ++ printURes (unifyWithBindingsF p.fuel p.t1 p.t2 p.level p.store)

-- ---------------------------------------------------------------------- entry

def usage : IO UInt32 := do
  IO.eprintln "usage: lean Driver.lean <corpus-dir> <case-id> ..."
  pure 1

def report (dir : String) (id : String) : IO UInt32 := do
  let lines ← IO.FS.lines (dir ++ "/" ++ id ++ ".txt")
  match parseCase lines.toList with
  | Except.error message =>
      IO.eprintln ("FAIL " ++ id ++ " does not parse: " ++ message)
      pure 1
  | Except.ok c =>
      IO.println (printLine c)
      if c.again then IO.println (printIdem c)
      pure 0

def runIds : String -> List String -> IO UInt32
  | _, [] => pure 0
  | dir, id :: rest => do
      let code ← report dir id
      let later ← runIds dir rest
      pure (max code later)

def probeReport (dir : String) (id : String) : IO UInt32 := do
  let lines ← IO.FS.lines (dir ++ "/unify/" ++ id ++ ".txt")
  match parseProbe lines.toList with
  | Except.error message =>
      IO.eprintln ("FAIL " ++ id ++ " does not parse: " ++ message)
      pure 1
  | Except.ok p =>
      IO.println (printProbeLine p)
      pure 0

def runProbeIds : String -> List String -> IO UInt32
  | _, [] => pure 0
  | dir, id :: rest => do
      let code ← probeReport dir id
      let later ← runProbeIds dir rest
      pure (max code later)

-- With no case list the driver reads the manifest `corpus/ids.txt`, so the whole table can be
-- printed with `lake env lean --run Driver.lean formal/lean/corpus`. check_corpus.sh gates that
-- manifest against the directory listing, so a fixture nobody runs cannot hide.
def idsFromManifest (dir : String) : IO (List String) := do
  let manifest ← IO.FS.lines (dir ++ "/ids.txt")
  pure (manifest.toList.filter (fun l => l.length > 0))

def main (args : List String) : IO UInt32 :=
  match args with
  | [] => usage
  | dir :: caseIds => do
      let caseCode ←
        if caseIds.length == 0 then
          let manifest ← idsFromManifest dir
          if manifest.length == 0 then
            IO.eprintln ("FAIL " ++ dir ++ "/ids.txt lists no cases")
            pure 1
          else
            runIds dir manifest
        else
          runIds dir caseIds
      -- The unifier probes always come from their own manifest: they are a separate corpus,
      -- one line per probe, and the gate compares each with the Gleam harness's line for the
      -- same inputs.
      let probeManifest ← idsFromManifest (dir ++ "/unify")
      if probeManifest.length == 0 then
        IO.eprintln ("FAIL " ++ dir ++ "/unify/ids.txt lists no probes")
        pure (max caseCode 1)
      else
        let probeCode ← runProbeIds dir probeManifest
        pure (max caseCode probeCode)
