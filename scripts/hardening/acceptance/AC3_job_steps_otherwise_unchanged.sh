#!/usr/bin/env bash
# AC3 The "JDK 17" job on the pull request passes with its steps otherwise unchanged; the existing tests are unchanged
# and pass.
# In the job, after the build and tests: ci.yml at HEAD and at the merge base with origin/main are the same once both
# are normalised (comment lines, the top-level permissions block, uses: refs and their comments, and this card's own
# check steps left out); no file under any src/test/ and no existing file under scripts/ outside scripts/hardening/
# changed, deleted or renamed since the merge base; every module's tests pass, at least the counts of Assess (common
# 30, spark-job 8, workflow-app 30), none failed, in error or skipped. The job's own result on the pull request is the
# rest of the proof. This card's own check: on main after the merge it compares the file with itself.
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/hardening/acceptance/lib.sh

[ -f "$WORKFLOW" ] || fail "$WORKFLOW is missing"
base=$(merge_base)
short=$(git rev-parse --short "$base")
before=$(git show "$base:$WORKFLOW" | normalise_workflow)
after=$(normalise_workflow < "$WORKFLOW")
if [ "$before" != "$after" ]; then
  diff <(echo "$before") <(echo "$after") >&2 || true
  fail "the workflow's steps changed beyond permissions, pins and this card's checks since $short"
fi
echo "workflow: same steps as at $short, apart from permissions, pins and this card's checks"

changed=$(git diff --name-status --diff-filter=MDRT "$base" HEAD -- ':(glob)**/src/test/**' 'scripts/' \
  ':(exclude)scripts/hardening/')
if [ -n "$changed" ]; then
  echo "$changed" >&2
  fail "existing tests or checks changed since $short"
fi
echo "existing tests and checks: unchanged since $short"

require_module_green common 30
require_module_green spark-job 8
require_module_green workflow-app 30
pass "AC3 job steps otherwise unchanged since $short; existing tests unchanged and pass"
