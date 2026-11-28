#!/usr/bin/env bash
# Verify SBJ17-17: compare old (main 50a119c, JDK 8) with new (head 1ef4c16, JDK 17) per environment and input.
# Business dates differ per run (YYYY01DD, years 2030-2045), so they are masked as DATE; HBase timestamps as T.
#   compare.sh [OLD_SUFFIX_MAP]   e.g. env tr-TR may use old-tr-TR-alone (a solo rerun of main)
cd "$(dirname "$0")/out" || exit 2
scan=sales_agg-scan.txt
norm() { sed -E 's/20[34][0-9]01[0-3][0-9]/DATE/g'; }
cells() { # out-dir file -> sales_agg cells of that file's date, masked, sorted
  local d; d=$(sed -n 's/^businessDate=//p' "$1/outcome-$2.txt" 2>/dev/null)
  [ -n "$d" ] && grep "^ *${d}_" "$scan" | sed -E "s/^ *${d}_/DATE_/; s/timestamp=[0-9]+/timestamp=T/" | sort
}
total=0; differ=0
for e in default fa-IR tr-TR latin1-IST; do
  old=old-$e; [ -d "old-$e-alone" ] && old=old-$e-alone
  new=new-$e
  echo "== env $e ($old vs $new)"
  for o in $old/outcome-*.txt; do
    f=${o#$old/outcome-}; f=${f%.txt}; total=$((total+1)); bad=""
    [ -f "$new/outcome-$f.txt" ] || { echo "  MISSING $f in $new"; differ=$((differ+1)); continue; }
    diff -q <(norm < "$o") <(norm < "$new/outcome-$f.txt") >/dev/null || bad="$bad outcome"
    d1=$(sed -n 's/^businessDate=//p' "$o"); d2=$(sed -n 's/^businessDate=//p' "$new/outcome-$f.txt")
    r1=$old/reports/report-$d1.csv; r2=$new/reports/report-$d2.csv
    if [ -f "$r1" ] || [ -f "$r2" ]; then
      diff -q <(norm < "$r1" 2>/dev/null) <(norm < "$r2" 2>/dev/null) >/dev/null || bad="$bad report"
    fi
    diff -q <(cells $old "$f") <(cells $new "$f") >/dev/null || bad="$bad sales_agg"
    st=$(sed -n 's/^status=//p' "$o"); n=$(cells $old "$f" | wc -l)
    if [ -n "$bad" ]; then differ=$((differ+1)); echo "  DIFF $f:$bad"
      diff <(norm < "$o") <(norm < "$new/outcome-$f.txt") | sed 's/^/      /'
    else echo "  same $f ($st, $n cells)"; fi
  done
done
echo "inputs x environments compared: $total, differing: $differ"
echo "== reports against docs/reference (new, every environment)"
for e in default fa-IR tr-TR latin1-IST; do
  for k in 13:01 15:02; do d=$(sed -n 's/^businessDate=//p' new-$e/outcome-sales-202611${k%%:*}.csv.txt)
    diff -q <(norm < new-$e/reports/report-$d.csv | tr -d '\r') <(tr -d '\r' < ../new/docs/reference/report-202611${k%%:*}.csv | sed -E 's/202611[0-9]{2}/DATE/g') >/dev/null \
      && echo "  $e report-202611${k%%:*}: equal to reference" || echo "  $e report-202611${k%%:*}: DIFFERS from reference"
  done
done
