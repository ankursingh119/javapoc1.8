#!/usr/bin/env bash
# Verify SBJ17-17, runs inside a maven container with the clone at /work and HBase in the shared network namespace.
#   drive.sh OUTDIR YEAR      (env axis comes from JAVA_TOOL_OPTIONS / TZ / LANG set by the caller)
# Uses the clone's OWN scripts/reference/capture.sh (server start, REST flow) up to its first "run" line,
# then runs every sample and sweep file with a unique business date YEAR01DD.
set -u
OUT=$1; YEAR=$2
cd /work
awk '/^run sales-20261113/ {exit} {print}' scripts/reference/capture.sh > /tmp/capture-head.sh
{
  cat /tmp/capture-head.sh
  echo 'i=0'
  echo 'for f in $(cd sample-data && ls *.csv | sort); do i=$((i+1)); run "$f" "'"$YEAR"'01$(printf %02d $i)" || echo "capture: $f not started"; done'
  echo 'java -version > "$OUT/java-version.txt" 2>&1 || true'
} > /work/scripts/reference/capture-sweep.sh
export SKIP_BUILD=1 REFERENCE_WAIT_SECONDS=240
bash /work/scripts/reference/capture-sweep.sh "$OUT"
