#!/usr/bin/env bash
# AC3 Class files Java 17.
# Runs in the Java 17 job after the build and tests. Every .class under target/classes and target/test-classes of
# common and workflow-app has class-file major version 61 (Java 17), and each module has some.
# spark-job is Scala 2.12, which can only emit Java 8 format class files (major 52). The person decided
# (SBJ17-Q29, docs/cards/SBJ17-17.md) that its class files stay major 52, compiled against the Java 17 API
# (scalac -release:17 in spark-job/pom.xml) and run on Java 17; Scala 2.13 is a later card. So spark-job's class
# files must be exactly major 52, its pom must pass -release:17, and its tests must have run on Java 17.
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/java17f/acceptance/lib.sh

total=0; bad=0
for m in common spark-job workflow-app; do
  n=0
  for dir in "$m/target/classes" "$m/target/test-classes"; do
    while IFS= read -r -d '' f; do
      major=$(class_major "$f")
      n=$((n + 1))
      want=61; [ "$m" = spark-job ] && want=52
      if [ "$major" != "$want" ]; then
        [ "$bad" -lt 10 ] && echo "  $f: major version $major, want $want" >&2
        bad=$((bad + 1))
      fi
    done < <(find "$dir" -name '*.class' -print0 2>/dev/null)
  done
  [ "$n" -gt 0 ] || fail "no class files under $m/target (build $m first)"
  echo "$m: $n class files"
  total=$((total + n))
done
[ "$bad" -eq 0 ] || fail "$bad of $total class files are not at the agreed level (common, workflow-app major 61; spark-job major 52)"
grep -q '<arg>-release:17</arg>' spark-job/pom.xml || fail "spark-job/pom.xml does not compile the Scala job against the Java 17 API (-release:17)"
reports=0
for f in spark-job/target/surefire-reports/TEST-*.xml; do
  [ -f "$f" ] || continue
  reports=$((reports + 1))
  grep -qE '<property name="java\.specification\.version" value="17"' "$f" || fail "$f did not run on Java 17"
done
[ "$reports" -gt 0 ] || fail "spark-job has no surefire reports (run mvn -B test first)"
pass "AC3 all $total class files checked: common and workflow-app Java 17 (major 61); spark-job Scala 2.12 major 52, built with -release:17, its $reports test classes run on Java 17 (SBJ17-Q29)"
