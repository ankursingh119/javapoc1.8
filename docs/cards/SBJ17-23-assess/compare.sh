#!/usr/bin/env bash
# Assess SBJ17-23: compare the old server (HBase 2.1.3) with the new (HBase 2.5.10), same build, same inputs, same
# business dates, per environment: the run's outcome, its report and its sales_agg cells (HBase timestamps masked).
cd "$(dirname "$0")/out" || exit 2
cells() { # side out-dir file -> sales_agg cells of that file's business date, masked, sorted
  local d; d=$(sed -n 's/^businessDate=//p' "$2/outcome-$3.txt" 2>/dev/null)
  [ -n "$d" ] && grep "^ *${d}_" "$1-sales_agg-scan.txt" | sed -E "s/timestamp=[^,]+/timestamp=T/"   # 2.1's shell prints epoch ms, 2.5's an ISO time | sort
}
total=0; differ=0
for e in default fa-IR latin1-IST; do
  old=old-$e; new=new-$e
  echo "== env $e"
  for o in $old/outcome-*.txt; do
    f=${o#$old/outcome-}; f=${f%.txt}; total=$((total+1)); bad=""
    [ -f "$new/outcome-$f.txt" ] || { echo "  MISSING $f in $new"; differ=$((differ+1)); continue; }
    diff -q "$o" "$new/outcome-$f.txt" >/dev/null || bad="$bad outcome"
    d=$(sed -n 's/^businessDate=//p' "$o")
    r1=$old/reports/report-$d.csv; r2=$new/reports/report-$d.csv
    if [ -f "$r1" ] || [ -f "$r2" ]; then diff -q "$r1" "$r2" >/dev/null 2>&1 || bad="$bad report"; fi
    diff -q <(cells old $old "$f") <(cells new $new "$f") >/dev/null || bad="$bad sales_agg"
    st=$(sed -n 's/^status=//p' "$o"); n=$(cells old $old "$f" | wc -l)
    if [ -n "$bad" ]; then differ=$((differ+1)); echo "  DIFF $f:$bad"
      diff "$o" "$new/outcome-$f.txt" | sed 's/^/      /'
    else echo "  same $f ($st, $n cells)"; fi
  done
done
echo "inputs x environments compared: $total, differing: $differ"
