#!/usr/bin/env bash
# Verify SBJ17-17 sensitivity, second pass (inside maven:3.9.9-eclipse-temurin-17, clone at /work).
# 1) AC1's tests-unchanged guard run alone (its own lines, unchanged), because this container's HBase probe on
#    localhost makes 3 spark-job tests skip, which fails AC1 earlier (an environment effect, not the change).
# 2) AC3 against a class-file mutant: java.version 11 in the parent pom.
set -u
git config --global --add safe.directory '*'
git config --global user.email verify@example.invalid; git config --global user.name verify
cd /work; git reset -q --hard HEAD
A=scripts/java17f/acceptance
guard() { bash -c '. scripts/java17f/acceptance/lib.sh
base=$(merge_base)
changed=$(git diff --name-status --diff-filter=MDRT "$base" HEAD -- ":(glob)**/src/test/**")
[ -n "$changed" ] && { echo "$changed"; fail "existing test sources changed since $(git rev-parse --short "$base")"; }
pass "tests unchanged"' 2>&1 | tail -2 | tr '\n' ' '; }
echo "baseline AC1 tests-unchanged: $(guard)"
T=$(git ls-files 'workflow-app/src/test/**/*.java' | head -1)
echo '// mutant' >> "$T"; git commit -qam m1; echo "mutant test-line ($T): $(guard)"; git reset -q --hard HEAD~1
git rm -q "$T"; git commit -qm m2; echo "mutant test-delete: $(guard)"; git reset -q --hard HEAD~1
S=$(git ls-files 'spark-job/src/test/**/*.scala' | head -1)
sed -i '0,/@Test/s//@org.junit.Ignore @Test/' "$S"; git commit -qam m3; echo "mutant test-ignored ($S): $(guard)"; git reset -q --hard HEAD~1

echo "### class-file mutant: java.version 11"
mvn -B -q -ntp install -DskipTests > /tmp/b.log 2>&1; mvn -B -q -ntp test -pl spark-job > /dev/null 2>&1
echo "baseline AC3: $(bash $A/AC3_class_files_java17.sh 2>&1 | tail -1)"
sed -i 's#<java.version>17</java.version>#<java.version>11</java.version>#' pom.xml; grep -c '<java.version>11' pom.xml
mvn -B -q -ntp install -DskipTests > /tmp/b11.log 2>&1; echo "build exit $?"
mvn -B -q -ntp test -pl spark-job > /dev/null 2>&1
out=$(bash $A/AC3_class_files_java17.sh 2>&1); rc=$?
echo "mutant java.version-11 -> AC3: $([ $rc -ne 0 ] && echo KILLED || echo SURVIVED) | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
git checkout -q pom.xml
sed -i 's#<arg>-release:17</arg>#<arg>-release:11</arg>#' spark-job/pom.xml
mvn -B -q -ntp install -DskipTests -pl spark-job > /tmp/s11.log 2>&1; echo "build exit $?"
mvn -B -q -ntp test -pl spark-job > /dev/null 2>&1
out=$(bash $A/AC3_class_files_java17.sh 2>&1); rc=$?
echo "mutant scalac-release-11 -> AC3: $([ $rc -ne 0 ] && echo KILLED || echo SURVIVED) | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
git reset -q --hard HEAD
