#!/usr/bin/env bash
# Verify SBJ17-17 (second Verify lead): static sensitivity on a fresh clone of d2dd981, mutants not used by the
# first Verify lead. Runs on the host (git bash); checks that need no build.
set -u
cd "$(dirname "$0")/sens4" || exit 2
git checkout -q -B sens d2dd9812257dc3e0eca0024a5fa68540f95e2812
A=scripts/java17f/acceptance
for c in AC4_earlier_checks_run_on_java17 AC6_no_main_source_change; do
  echo "baseline $c: $(bash $A/$c.sh 2>&1 | tail -1)"
done
mutant() {
  local name=$1 check=$2 edit=$3
  git reset -q --hard d2dd9812257dc3e0eca0024a5fa68540f95e2812; git clean -qfd
  bash -c "$edit"; git add -A; git -c user.email=v@example.invalid -c user.name=v commit -qm "mutant $name" >/dev/null 2>&1 || { echo "mutant $name: edit did not apply"; return; }
  out=$(bash $A/$check.sh 2>&1); rc=$?
  echo "mutant $name -> $check: $([ $rc -ne 0 ] && echo KILLED || echo SURVIVED) | $(echo "$out" | grep -E 'FAIL|PASS' | tail -1)"
}
W=$(git ls-files 'workflow-app/src/main/**/*.java' | tail -1)
S=$(git ls-files 'spark-job/src/main/**/*.scala' | head -1)
mutant workflow-main-line AC6_no_main_source_change "echo '// mutant' >> $W"
mutant scala-main-line    AC6_no_main_source_change "echo '// mutant' >> $S"
mutant new-main-file      AC6_no_main_source_change "mkdir -p common/src/main/java/x && echo 'class X {}' > common/src/main/java/x/X.java"
mutant ref-check-removed  AC4_earlier_checks_run_on_java17 "sed -i '/run: bash scripts\/reference\/acceptance\/AC4/d' .github/workflows/ci.yml"
mutant spark35-check-removed AC4_earlier_checks_run_on_java17 "sed -i '/run: bash scripts\/spark35\/acceptance\/AC3/d' .github/workflows/ci.yml"
git reset -q --hard d2dd9812257dc3e0eca0024a5fa68540f95e2812
