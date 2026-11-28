#!/usr/bin/env bash
# Verify SBJ17-17: the environment axis. Each (version, env) uses its own business-date year, so one HBase serves
# all; old and new of one environment run at the same time on different server ports.
cd "$(dirname "$0")"
envs=(
  "default||UTC"
  "fa-IR|-Duser.language=fa -Duser.country=IR|UTC"
  "tr-TR|-Duser.language=tr -Duser.country=TR|UTC"
  "latin1-IST|-Dfile.encoding=ISO-8859-1|Asia/Kolkata"
)
i=0
for spec in "${envs[@]}"; do
  IFS='|' read -r name jto tz <<< "$spec"
  if [ $name = default ] && [ -f out/old-default/java-version.txt ]; then
    echo "$(date +%T) new $name: $(bash sbs.sh run new "$name" $((2040+i)) "$jto" "$tz")"
  else
    bash sbs.sh run old "$name" $((2030+i)) "$jto" "$tz" > /dev/null &
    bash sbs.sh run new "$name" $((2040+i)) "$jto" "$tz" > /dev/null
    wait
    echo "$(date +%T) $name: old $(grep -c ' -> ' out/old-$name.console), new $(grep -c ' -> ' out/new-$name.console)"
  fi
  i=$((i+1))
done
bash sbs.sh scan
echo ALL_DONE
