#!/usr/bin/env bash
# Verify SBJ17-17 (second Verify lead): same harness as docs/cards/SBJ17-17-verify, old and new run one after the other.
cd "$(dirname "$0")"
bash make-inputs.sh "$PWD/inputs"
cp old/sample-data/sales-20261113.csv old/sample-data/sales-20261115.csv old/sample-data/sales-bad.csv inputs/
echo "inputs: $(ls inputs | wc -l)"
bash sbs.sh build
bash sbs.sh hbase
envs=("default||UTC" "fa-IR|-Duser.language=fa -Duser.country=IR|UTC" "tr-TR|-Duser.language=tr -Duser.country=TR|UTC" "latin1-IST|-Dfile.encoding=ISO-8859-1|Asia/Kolkata")
i=0
for spec in "${envs[@]}"; do
  IFS='|' read -r name jto tz <<< "$spec"
  echo "$(date +%T) old $name: $(bash sbs.sh run old "$name" $((2030+i)) "$jto" "$tz")"
  echo "$(date +%T) new $name: $(bash sbs.sh run new "$name" $((2040+i)) "$jto" "$tz")"
  i=$((i+1))
done
bash sbs.sh scan
bash compare.sh
echo ALL_DONE
