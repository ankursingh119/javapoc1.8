#!/usr/bin/env bash
# Verify SBJ17-17 sensitivity, inside maven:3.9.9-eclipse-temurin-17 with the clone at /work and HBase in the
# shared network namespace. Baseline build and tests, then single-fault mutants; each must make its check fail.
set -u
git config --global --add safe.directory '*'
git config --global user.email verify@example.invalid; git config --global user.name verify
cd /work
A=scripts/java17f/acceptance
export SPARK_LOCAL_IP=127.0.0.1
echo "### baseline build + tests on $(java -version 2>&1 | head -1)"
mvn -B -q -ntp install -DskipTests > /tmp/install.log 2>&1 || { echo "install failed"; tail -30 /tmp/install.log; }
mvn -B -ntp test -fae > /tmp/test.log 2>&1; echo "mvn test exit $?"; grep -E 'Tests run: [0-9]+, Failures' /tmp/test.log | grep -v ' - in '
for c in AC1_one_java17_job_all_tests_pass AC3_class_files_java17 AC4_earlier_checks_run_on_java17 AC6_no_main_source_change; do
  echo "baseline $c: $(bash $A/$c.sh 2>&1 | tail -1)"
done

mutant() { # name, check, shell edit; commits the edit, runs the check, resets
  local name=$1 check=$2 edit=$3
  git reset -q --hard HEAD; git clean -qfd -e target -e '*/target'
  bash -c "$edit"; git add -u; git commit -qm "mutant $name" >/dev/null 2>&1 || { echo "mutant $name: edit did not apply"; return; }
  out=$(bash $A/$check.sh 2>&1); rc=$?
  if [ $rc -ne 0 ]; then v=KILLED; else v=SURVIVED; fi
  echo "mutant $name -> $check: $v | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
  git reset -q --hard HEAD~1
}
T=$(git ls-files 'common/src/test/**/*.java' | head -1)
M=$(git ls-files 'common/src/main/**/*.java' | head -1)
mutant test-line   AC1_one_java17_job_all_tests_pass "echo '// mutant' >> $T"
mutant test-delete AC1_one_java17_job_all_tests_pass "git rm -q $T"
mutant allowed-to-fail AC1_one_java17_job_all_tests_pass "sed -i '0,/^    runs-on:/s//    continue-on-error: true\n    runs-on:/' .github/workflows/ci.yml"
mutant job-renamed AC1_one_java17_job_all_tests_pass "sed -i '0,/^    name: .*JDK 17.*/s//    name: JDK 17 (allowed to fail)/' .github/workflows/ci.yml"
mutant main-line   AC6_no_main_source_change "echo '// mutant' >> $M"
mutant check-gated AC4_earlier_checks_run_on_java17 "sed -i 's#^\(\s*\)run: bash scripts/hbase2/acceptance/AC3_no_hbase1_left.sh#\1if: github.head_ref == '\''never'\''\n\1run: bash scripts/hbase2/acceptance/AC3_no_hbase1_left.sh#' .github/workflows/ci.yml"
mutant readme-jdk8 AC5_readme_setup_needs_only_jdk17 "sed -i '0,/JDK 17/s//JDK 8/' README.md"

echo "### class-file mutant: parent pom release 11"
git reset -q --hard HEAD
sed -i 's#<release>17</release>#<release>11</release>#' pom.xml
grep -c '<release>11</release>' pom.xml
mvn -B -q -ntp clean install -DskipTests > /tmp/install11.log 2>&1; echo "build exit $?"
mvn -B -q -ntp test-compile > /dev/null 2>&1
out=$(bash $A/AC3_class_files_java17.sh 2>&1); rc=$?
echo "mutant release-11 -> AC3: $([ $rc -ne 0 ] && echo KILLED || echo SURVIVED) | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
git reset -q --hard HEAD
