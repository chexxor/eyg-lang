#!/usr/bin/env bash
# Regenerate editors/corpus/manifest.tsv from the corpus programs.
# Run from the repository root. Needs: eyg (on PATH), jq.
# Columns: id <TAB> class <TAB> ir_objects <TAB> features (comma-separated)
set -euo pipefail

EYG="${EYG:-eyg}"
cd "$(dirname "$0")/.."

features_for() {
  case "$1" in
    01_arith) echo "integers" ;;
    02_strings) echo "strings,records" ;;
    03_identity) echo "lambdas" ;;
    04_record) echo "records" ;;
    05_list_pop) echo "lists,match,tags" ;;
    06_let_block) echo "lets,lambdas" ;;
    07_two_arg) echo "lambdas" ;;
    08_compare) echo "match,tags" ;;
    09_hole) echo "holes" ;;
    10_destructure) echo "records,destructuring" ;;
    11_infix) echo "operators" ;;
    12_tag_match) echo "tags,match" ;;
    13_shared_list) echo "lists,records,shared" ;;
    14_numeric_record) echo "records" ;;
    01_word_stats) echo "strings,lists,folds" ;;
    02_sign_counts) echo "lists,match,records,folds" ;;
    03_record_pipeline) echo "records,destructuring" ;;
    04_factorial_fix) echo "recursion,fix,folds" ;;
    05_string_join) echo "strings,lists,folds" ;;
    06_three_folds) echo "lists,folds,match" ;;
    07_binary_ops) echo "binary,strings" ;;
    08_oldest_person) echo "records,lists,folds,match" ;;
    09_function_match) echo "tags,match,higher_order" ;;
    10_extern) echo "externs" ;;
    01_chain) echo "lets,large" ;;
    02_record) echo "records,large" ;;
    03_tower) echo "match,large" ;;
    04_big_list) echo "lists,folds,large" ;;
    05_function_zoo) echo "lambdas,records,large" ;;
    01_team_report) echo "imports,records,lists,folds" ;;
    02_log_analyzer) echo "imports,strings,lists,match,folds" ;;
    03_task_tracker) echo "imports,records,lists,match,folds" ;;
    *) echo "unclassified" ;;
  esac
}

out="manifest.tsv"
: > "$out"
for dir in small medium large realistic; do
  for f in "$dir"/*.eyg; do
    [ -e "$f" ] || continue
    id="$(basename "$f" .eyg)"
    objects="$("$EYG" parse "$f" 2>/dev/null | jq '[.. | objects] | length')"
    printf '%s\t%s\t%s\t%s\n' "$id" "$dir" "$objects" "$(features_for "$id")" >> "$out"
  done
done
echo "wrote $out ($(wc -l < "$out") programs)"