#!/usr/bin/env bash
# Assess SBJ17-23: a fresh server for SIDE, the real artifact over every input in three environments, then a scan.
#   bash run-side.sh old|new
cd "$(dirname "$0")"
s=$1
bash sbs.sh hbase $s
y=2030
for spec in "default||UTC" "fa-IR|-Duser.language=fa -Duser.country=IR|UTC" "latin1-IST|-Dfile.encoding=ISO-8859-1|Asia/Kolkata"; do
  IFS='|' read -r name jto tz <<< "$spec"
  echo "$(date +%T) $s $name: $(bash sbs.sh run $s "$name" "$jto" "$tz" $y) captured"
  y=$((y+1))
done
echo "cells: $(bash sbs.sh scan $s)"
