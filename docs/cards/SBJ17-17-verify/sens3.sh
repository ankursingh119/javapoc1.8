#!/usr/bin/env bash
# Verify SBJ17-17 sensitivity, third pass: java.version 11 with a clean build (the second pass reused stale classes).
set -u
git config --global --add safe.directory '*'
cd /work; git reset -q --hard HEAD
A=scripts/java17f/acceptance
sed -i 's#<java.version>17</java.version>#<java.version>11</java.version>#' pom.xml; grep -c '<java.version>11' pom.xml
mvn -B -q -ntp clean install -DskipTests > /tmp/b11.log 2>&1; echo "clean build exit $?"
mvn -B -q -ntp test-compile > /dev/null 2>&1; mvn -B -q -ntp test -pl spark-job > /dev/null 2>&1
for c in common workflow-app; do f=$(find $c/target/classes -name '*.class' | head -1); echo "$f major $(od -An -j6 -N2 -tu1 "$f" | awk '{print $1*256+$2}')"; done
out=$(bash $A/AC3_class_files_java17.sh 2>&1); rc=$?
echo "mutant java.version-11 (clean) -> AC3: $([ $rc -ne 0 ] && echo KILLED || echo SURVIVED) | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
git reset -q --hard HEAD
mvn -B -q -ntp clean install -DskipTests > /dev/null 2>&1; echo "restored build exit $?"
