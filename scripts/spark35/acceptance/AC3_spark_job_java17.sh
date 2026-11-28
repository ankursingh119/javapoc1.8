#!/usr/bin/env bash
# AC3 spark-job's class files are the project's Java class files and its tests run on that Java.
# Card SBJ17-11 required Java 8 (major 52, tests on JDK 8). Card SBJ17-17 (docs/cards/SBJ17-17.md) moved the whole
# build to Java 17, so this guard now requires Java 17 (it was AC3_spark_job_java8.sh). Scala 2.12 can only emit
# Java 8 format class files; the person decided (SBJ17-Q29) that spark-job's stay major 52, compiled against the
# Java 17 API (scalac -release:17) and run on Java 17, until a later card moves it to Scala 2.13.
# Runs in the JDK 17 job after `mvn -B test`. Every .class under spark-job/target/classes and
# spark-job/target/test-classes has class-file major version 52, spark-job/pom.xml passes -release:17, and every
# spark-job surefire report records java.specification.version 17 (the JVM the tests ran on).
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/spark35/acceptance/lib.sh

# Scala 2.12's class-file level, the one the person agreed for spark-job (SBJ17-Q29); not a Java 8 platform.
scala212_major=52
n=0; bad=0
for dir in spark-job/target/classes spark-job/target/test-classes; do
  while IFS= read -r -d '' f; do
    major=$(od -An -tu1 -j6 -N2 "$f" | awk '{print $1 * 256 + $2}')
    n=$((n + 1))
    if [ "$major" != "$scala212_major" ]; then
      echo "  $f: major version $major" >&2
      bad=$((bad + 1))
    fi
  done < <(find "$dir" -name '*.class' -print0 2>/dev/null)
done
[ "$n" -gt 0 ] || fail "no class files under spark-job/target (build spark-job first)"
[ "$bad" -eq 0 ] || fail "$bad of $n spark-job class files are not major 52 (Scala 2.12, SBJ17-Q29)"
grep -q '<arg>-release:17</arg>' spark-job/pom.xml || fail "spark-job/pom.xml does not compile against the Java 17 API (-release:17)"

reports=0
for f in spark-job/target/surefire-reports/TEST-*.xml; do
  [ -f "$f" ] || continue
  reports=$((reports + 1))
  grep -qE '<property name="java\.specification\.version" value="17"' "$f" \
    || fail "$f did not run on JDK 17 ($(grep -oE 'name="java\.specification\.version" value="[^"]*"' "$f" | head -1))"
done
[ "$reports" -gt 0 ] || fail "spark-job has no surefire reports (run mvn -B test first)"
pass "AC3 all $n spark-job class files are Scala 2.12 major 52 built with -release:17, and its $reports test classes ran on JDK 17"
