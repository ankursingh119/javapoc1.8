#!/usr/bin/env bash
# Verify, SBJ17-17: compare main's JDK 8 pipeline outputs (run 46153587605) with the head's (run 46164405028).
cd "$(dirname "$0")/artifacts" || exit 2
for f in reports/report-20261113.csv reports/report-20261115.csv outcome-sales-20261113.csv.txt outcome-sales-20261115.csv.txt outcome-sales-bad.csv.txt java-version.txt; do
  echo "== reference-run $f"
  diff main/reference-run/$f head/reference-run/reference-run/$f && echo same
done
echo "== reference-run sales_agg (timestamps masked)"
mask() { sed -E 's/timestamp=[0-9]+/timestamp=T/g' "$1"; }
diff <(mask main/reference-run/hbase-sales_agg.txt | grep 'column=' | sort) <(mask head/reference-run/reference-run/hbase-sales_agg.txt | grep 'column=' | sort) && echo same
echo "== cluster-run sales_agg (clean)"
diff main/cluster-run/hbase-sales_agg.txt.clean head/cluster-run/hbase-sales_agg.txt.clean && echo same
echo "== cluster-run keys"
diff main/cluster-run/expected-keys.txt head/cluster-run/expected-keys.txt && echo expected-same
diff main/cluster-run/found-keys.txt head/cluster-run/found-keys.txt && echo found-same
echo "cells: $(grep -c 'column=' main/cluster-run/hbase-sales_agg.txt.clean) main, $(grep -c 'column=' head/cluster-run/hbase-sales_agg.txt.clean) head"
echo "== cluster java"
grep -ihE 'java version|java\.version|openjdk' main/cluster-run/spark-submit-20261113.log head/cluster-run/spark-submit-20261113.log | head -4
