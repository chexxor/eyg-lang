#!/bin/sh
# formal/lean/check_obligations.sh - the header obligations as checkable lines.
#
# formal/lean/Theorems.lean opens with a list of faithfulness obligations: the things the
# mirror asserts about the Gleam code but cannot prove. Prose is easy to leave behind, so
# every item in that list now ends with `[discharged: kind name]`, and this script re-checks
# each item against the mirror and the Gleam sources as they sit on disk:
#
#   * kind `type`   - the mirror's own types leave no room for the misreading; the script
#                     re-derives the shape of those types from the file.
#   * kind `theorem`- a named theorem in the mirror now carries the half that was prose; the
#                     script checks the theorem is stated (check.sh separately proves it has a
#                     `#print axioms` line naming no unproved goal).
#   * kind `gate`   - only a structural check can do it: a count over the Gleam source that
#                     the mirror's text has to match.
#
#   sh formal/lean/check_obligations.sh
#
# It needs no Lean and no Gleam toolchain; it reads text. `sh formal/lean/check.sh` runs it,
# and formal/lean/check_citations.sh requires the reader documents to quote its summary line.

set -u

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$here" || { echo "FAIL cannot cd to $here"; exit 1; }
repo=$(CDPATH= cd -- "$here/../.." && pwd)

fail() { echo "FAIL $1"; exit 1; }
say() { printf '%-58s %s\n' "$1" "$2"; }

lean=Theorems.lean
tree=$repo/packages/gleam_ir/src/eyg/ir/tree.gleam
err=$repo/packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam
uni=$repo/packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam
bin=$repo/packages/gleam_analysis/src/eyg/analysis/type_/binding.gleam
can=$repo/packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam
ctx=$repo/packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam
elab=$repo/packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam
for f in "$lean" "$tree" "$err" "$uni" "$bin" "$can" "$ctx" "$elab"; do
  [ -f "$f" ] || fail "$f is missing: the obligation gate reads it"
done

# constructors of a Gleam `pub type`, between its braces
gct() {
  awk -v t="$2" '
    $0 ~ "^pub type " t "(\\([A-Za-z0-9_(), ]*\\))? \\{$" {f=1; next}
    f && /^}/ {f=0}
    f && /^  [A-Z][A-Za-z0-9_]*([({].*)?$/ {c++}
    END {print c+0}' "$1"
}
# the same, but the constructor names themselves
gcn() {
  awk -v t="$2" '
    $0 ~ "^pub type " t "([(][A-Za-z0-9_(), ]*[)])? [{]" {f=1; next}
    f && /^}/ {f=0}
    f && /^  [A-Z][A-Za-z0-9_]*([({].*)?$/ {sub(/^  /, ""); sub(/[({].*$/, ""); print}
  ' "$1"
}
# constructor names of a Lean `inductive`
lcn() {
  awk -v t="$1" '
    $0 ~ "^inductive " t " " {f=1; next}
    f && /^[^ |]/ {f=0}
    f && /^  [|] / {sub(/^  [|] /, ""); sub(/ :.*/, ""); print}
  ' Theorems.lean
}
lct() { lcn "$1" | grep -c . || true; }
has() { grep -qF "$1" Theorems.lean || fail "$2"; }

# --- the obligations section, read from the file itself
start=$(grep -n '^## Faithfulness obligations' Theorems.lean | head -1 | cut -d: -f1)
[ -n "$start" ] || fail "the header has no 'Faithfulness obligations' section"
end=$(awk -v s="$start" 'NR>s && /^## / {print NR; exit}' Theorems.lean)
[ -n "$end" ] || fail "the obligations section never ends"

items=$(awk -v s="$start" -v e="$end" 'NR>s && NR<e && /^[0-9]+\. /' Theorems.lean | grep -c . || true)
stated=$(awk -v s="$start" -v e="$end" '
  NR>s && NR<e && match($0, /[0-9]+ obligations are listed/) {
    rest = substr($0, RSTART, RLENGTH); gsub(/[^0-9]/, "", rest); print rest; exit
  }' Theorems.lean)
[ -n "$stated" ] || fail "the header states no obligation count"
[ "$stated" = "$items" ] || fail "the header says $stated obligations, the section lists $items"

tags=$(awk -v s="$start" -v e="$end" '
  NR>s && NR<e && match($0, /\[discharged: (type|theorem|gate) [a-z0-9-]+\]/) {
    print substr($0, RSTART, RLENGTH)
  }' Theorems.lean)
tagcount=$(printf '%s\n' "$tags" | grep -c . || true)
[ "$tagcount" = "$items" ] \
  || fail "$items numbered obligations, only $tagcount carry a [discharged: kind name] tag"

kinds=$(printf '%s\n' "$tags" | sed 's/^\[discharged: //; s/\]$//' | cut -d' ' -f1)
n_type=$(printf '%s\n' "$kinds" | grep -cx type || true)
n_theorem=$(printf '%s\n' "$kinds" | grep -cx theorem || true)
n_gate=$(printf '%s\n' "$kinds" | grep -cx gate || true)
[ $((n_type + n_theorem + n_gate)) = "$items" ] || fail "the discharge kinds do not add up to $items"
[ "$(printf '%s\n' "$tags" | grep -cE '\[discharged: [a-z]+ [a-z0-9-]+\]')" = "$items" ] \
  || fail "an obligation carries an unknown discharge kind"

# --- one check per tag. A name here is the name in the tag; an obligation whose check is
# removed fails the gate rather than silently returning to prose.
while read -r tag; do
  [ -n "$tag" ] || continue
  kind=${tag%% *}; name=${tag#* }
  case "$name" in    reason-cases)
      live=$(gct "$err" Reason); mir=$(lct Reason)
      [ "$mir" -gt 0 ] || fail "the mirror mirrors no Reason constructor at all"
      [ "$mir" -le "$live" ] || fail "Lean Reason has $mir constructors, error.gleam#Reason has $live"
      missing=0
      for c in $(lcn Reason); do
        lc=$(printf '%s' "$c" | tr 'A-Z' 'a-z')
        found=0
        for L in $(gcn "$err" Reason); do
          lL=$(printf '%s' "$L" | tr 'A-Z' 'a-z')
          case "$lc" in "$lL"*|*"$lL") found=1; break ;; esac
        done
        [ "$found" = 1 ] || { echo "  mirror case \`$c\` matches no live error.gleam#Reason constructor"; missing=$((missing + 1)); }
      done
      [ "$missing" = 0 ] || fail "$missing mirrored Reason cases are not live error.gleam#Reason constructors"
      say "obligation 1 Reason: every mirrored case is a live error.gleam#Reason constructor" "$mir of $live"
      ;;

    cid-as-nat)
      live=$(gct "$tree" Reference); mir=$(lct Ref)
      [ "$live" = "$mir" ] || fail "Ref mirrors $mir of the $live live ir/tree.gleam#Reference constructors"
      has "| content : Nat -> Ref" "obligation 2: Ref.content no longer stands for a Cid by Nat"
      cid=$(grep -cE '^(inductive|structure|abbrev) Cid' Theorems.lean || true)
      [ "${cid:-0}" = 0 ] || fail "obligation 2 says Cid is mirrored by Nat, but the mirror declares a Cid type"
      has "def candidateId (c : Candidate) : String" "obligation 2: candidate_id's rendering is not a String in the mirror"
      say "obligation 2 Cid: Ref mirrors all live Reference constructors; content is Nat; no Cid type" "$mir / $live"
      ;;

    fuel-bounded)
      bounded=0
      for d in occursF rewriteRowF rewriteEffectF doUnifyF unifyWithBindingsF; do
        grep -qE "^def ${d} : Nat ->" Theorems.lean || { echo "  \`$d\` no longer takes the fuel as its first argument"; bounded=$((bounded - 1)); }
        bounded=$((bounded + 1))
      done
      [ "$bounded" = 5 ] || fail "obligation 3: only $bounded of the 5 unify-side definitions are bounded by fuel"
      outof=$(grep -c '^  | outOfFuel :' Theorems.lean || true)
      [ "${outof:-0}" = 3 ] || fail "obligation 3: $outof outOfFuel arms, expected 3 (URes, RowRes, EffRes)"
      proved=$(grep -cE '^theorem [A-Za-z0-9_]*needs_no_fuel' Theorems.lean || true)
      [ "${proved:-0}" = 2 ] || fail "obligation 3 claims exactly rewrite_needs_no_fuel and solve_needs_no_fuel prove a bound; the file states $proved needs_no_fuel theorems"
      unbound=$(grep -cE '^theorem (unify|doUnify|occurs)[A-Za-z0-9_]*needs_no_fuel' Theorems.lean || true)
      [ "${unbound:-0}" = 0 ] || fail "obligation 3 says no bound is proved for the unifier, but one is: a unify-side needs_no_fuel theorem exists"
      say "obligation 3 fuel: unify-side definitions bounded, outOfFuel arms, no-fuel theorems proved" "5 / 3 / 2 (unifier bound proved: 0)"
      ;;

    store-keys)
      has "abbrev Store := List (Nat × Binding)" "obligation 4: the store is no longer an association list"
      has "def dictSize (s : Store) : Nat := s.length" "obligation 4: dictSize is no longer the length of the list"
      has "s.filter (fun e => e.1 != i) ++ [(i, b)]" "obligation 4: dictInsert no longer removes the old entry before appending"
      grep -q '^theorem dictInsert_replaces' Theorems.lean || fail "obligation 4: the theorem that makes 'replaces' checkable (dictInsert_replaces) is gone"
      say "obligation 4 store: dictInsert is filter-then-append, dictSize is length, replacement is a theorem" "1 (dictInsert_replaces)"
      ;;

    polarity)
      has "abbrev Mono := Ty" "obligation 5: Mono is no longer Ty"
      has "abbrev Poly := Ty" "obligation 5: Poly is no longer Ty"
      has '`some r` = `Error(r)`, `none` = `Ok(nil)`' 'obligation 5: the Option polarity is no longer written down'
      inr_unit=$(grep -c 'Sum.inr ()' Theorems.lean || true)
      [ "${inr_unit:-0}" = 0 ] || fail "obligation 5: the mirror writes Sum.inr () for success somewhere, which is the polarity the obligation says it does not use"
      bridges=$(grep -cE '^theorem [A-Za-z0-9_]*_iff' Theorems.lean || true)
      [ "${bridges:-0}" -gt 0 ] || fail "obligation 5: no bridge theorem relates a mirror function to Sum.inl, so the polarity is untested"
      say "obligation 5 polarity: Mono and Poly are Ty; success is Sum.inl, never Sum.inr (); bridge theorems" "$bridges"
      ;;

    panic-arms)
      panics=$(grep -hoE 'panic as "[^"]+"' "$uni" "$ctx" "$elab" | sort -u)
      pc=$(printf '%s\n' "$panics" | grep -c . || true)
      [ "${pc:-0}" -gt 0 ] || fail "obligation 6 names panic branches, but no mirrored Gleam file contains one"
      unmentioned=0
      for p in $panics; do
        s=${p#panic as }
        grep -qF "$s" Theorems.lean || { echo "  the mirror never mentions $p"; unmentioned=$((unmentioned + 1)); }
      done
      [ "$unmentioned" = 0 ] || fail "$unmentioned panic branch in the mirrored code is not written out in the mirror"
      # Every function the mirror cites is read by the pass. If the Gleam body of a cited
      # function diverges - a `panic as` or a `let assert` - the mirror has to say what it
      # does instead. It does so either by naming the function in the obligations section or
      # by writing out every panic string that function can reach. Walk the citations, look
      # at the live body, and check one of those two holds.
      diverged=0; described=0
      citelist=$(awk '
        /Mirrors/ {
          s = $0
          while (match(s, /`[a-z_]+\.gleam#[a-z_0-9]+`/)) {
            print substr(s, RSTART + 1, RLENGTH - 2) " " NR
            s = substr(s, RSTART + RLENGTH)
          }
        }' Theorems.lean | sort -u)
      while read -r cite line; do
        [ -n "$cite" ] || continue
        fname=${cite%%#*}
        fn=${cite#*#}
        case "$fname" in
          unify.gleam) path=$uni ;;
          binding.gleam) path=$bin ;;
          canonical.gleam) path=$can ;;
          elaborate.gleam) path=$elab ;;
          *) continue ;;
        esac
        body=$(awk -v n="$fn" '
          $0 ~ "^(pub )?fn " n "[(]" {on = 1}
          on { print }
          on && /^}/ {exit}
        ' "$path")
        case "$body" in
          *'panic as '*|*'let assert'*)
            diverged=$((diverged + 1))
            named=0
            sed -n "${start},${end}p" Theorems.lean | grep -qF "$cite" && named=1
            panics=$(mktemp)
            printf '%s\n' "$body" | grep -oE 'panic as "[^"]+"' > "$panics"
            pcount=$(grep -c . "$panics" || true)
            missing=0
            while read -r p; do
                [ -n "$p" ] || continue
                grep -qF "$p" Theorems.lean || missing=$((missing + 1))
            done < "$panics"
            rm -f "$panics"
            [ "${pcount:-0}" -gt 0 ] && [ "${missing:-0}" = 0 ] && named=1
            [ "$named" = 1 ] || echo "  \`$cite\` diverges in the Gleam code and nothing in the mirror says what it does instead"
            described=$((described + named))
          ;;
        esac
      done <<EOF
$citelist
EOF
      [ "$described" = "$diverged" ] || fail "$diverged cited Gleam functions diverge, the mirror describes only $described of their default branches"
      say "obligation 6 divergence: panic branches named, diverging mirrored functions described" "$pc panics, $described of $diverged defaults written out"
      ;;

    nat-for-int)
      decls=$(grep -cE '^(def|inductive|structure|abbrev)[^#]*Int' Theorems.lean || true)
      [ "${decls:-0}" = 0 ] || fail "obligation 7 says every Gleam Int the pass reads is mirrored by Nat, but $decls mirror declarations use Int"
      orders=$(grep -hoE 'int\.min' "$uni" "$ctx" "$elab" | grep -c . || true)
      [ "${orders:-0}" -gt 0 ] || fail "obligation 7's wording no longer matches: no int.min in the mirrored code"
      mirrored=$(grep -c 'min ' Theorems.lean || true)
      [ "${mirrored:-0}" -ge "${orders:-0}" ] || fail "obligation 7: $orders int.min calls in the mirrored code, only $mirrored mirrors of it in the Lean file"
      say "obligation 7 Ints: no Int in the mirror; the only order applied to a level is int.min" "0 Int, $orders int.min mirrored by min"
      ;;

    inert-other)
      catch=$(grep -c '^  | other : Nat -> Expr' Theorems.lean || true)
      [ "${catch:-0}" = 1 ] || fail "obligation 8: the Expr catch-all is not a single Nat-tagged constructor ($catch)"
      live=$(gct "$tree" Expression); mir=$(lct Expr)
      [ "$mir" -lt "$live" ] || fail "obligation 8: Expr mirrors $mir of $live live constructors, so `other` stands for nothing"
      grep -q '^theorem nodes_other_is_a_leaf' Theorems.lean || fail "obligation 8: nodes_other_is_a_leaf is gone, the catch-all is no longer proved inert in the node walk"
      grep -q '^theorem rewrite_other_unchanged' Theorems.lean || fail "obligation 8: rewrite_other_unchanged is gone, the catch-all is no longer proved inert in the rewrite"
      say "obligation 8 Expr: named constructors plus one inert catch-all" "$mir - 1 named, 1 other, $live live"
      ;;

    inference-slice)
      defs=$(grep -cE '^(pub )?(fn|type) ' "$ctx" || true)
      cited=$(grep -c 'Mirrors `contextual.gleam#' Theorems.lean || true)
      [ "${defs:-0}" -gt 0 ] || fail "obligation 9: contextual.gleam has no definitions to count"
      [ "${cited:-0}" -lt "${defs:-0}" ] || fail "obligation 9 says the inference pass is not mirrored whole, but every one of its $defs definitions is cited"
      grep -q 'Mirrors `contextual.gleam#do_infer' Theorems.lean && fail "obligation 9 says do_infer is not mirrored, but the mirror cites it"
      grep -q '`do_infer`' Theorems.lean || fail "obligation 9 no longer names `do_infer` as unmirrored"
      grep -q 'is not mirrored' Theorems.lean || fail "obligation 9 no longer says what is not mirrored"
      for th in elab_preservation_report elab_recheck_fails_with_witness; do
        grep -q "^theorem ${th}" Theorems.lean || fail "obligation 9: the derivation theorem ${th} is gone"
      done
      say "obligation 9 inference: report side mirrored, do_infer not, progress/preservation over derivations" "$cited of $defs definitions, 2 theorems"
      ;;

    shadowing)
      grep -qE 'Ok\(binding\.Unbound\(level\)\)' "$uni" \
        || fail "obligation 10 describes a shadowing pattern that is no longer in unify.gleam"
      grep -q 'Binding.unbound blvl' Theorems.lean || fail "obligation 10: the mirror no longer names the binding's own level"
      grep -q 'occursF fuel i blvl' Theorems.lean || fail "obligation 10: the mirror no longer passes the binding's level to the occurs check"
      probes=0
      for f in "$here/corpus/unify"/*.txt; do
        [ -f "$f" ] || continue
        lvl=$(grep -m1 '^level ' "$f" | sed 's/^level //')
        pins=$(grep -m1 '^pins ' "$f" | sed 's/^pins //')
        [ "$pins" = "unify.gleam#do_unify" ] || continue
        for pair in $(grep -oE '\(unbound [0-9]+\)' "$f"); do
          blvl=${pair#\(unbound }; blvl=${blvl%)}
          [ "$blvl" != "$lvl" ] && probes=$((probes + 1)) && break
        done
      done
      [ "$probes" -gt 0 ] || fail "obligation 10: no probe pins the shadowing, so the two readings are not distinguished anywhere"
      say "obligation 10 shadowing: the mirror reads the binding's level; probes that separate the two readings" "$probes"
      ;;

    flatten-walk)
      for th in strictZip_success rewrite_preserves_alignment; do
        grep -q "^theorem ${th}" Theorems.lean || fail "obligation 11: the walk is no longer a checked condition, ${th} is gone"
      done
      say "obligation 11 the flatten walk is a checked condition, not an assertion" "2 theorems"
      ;;

    *) fail "obligation tag \`$name\` has no check in this script" ;;
  esac
done <<EOF
$(printf '%s\n' "$tags" | sed 's/^\[discharged: //; s/\]$//')
EOF

echo "OK obligations: $items header obligations, $((n_type + n_theorem + n_gate)) discharged, $n_type by a tighter mirror type, $n_theorem by a named theorem, $n_gate by a structural gate"   # @gate obligations-count
