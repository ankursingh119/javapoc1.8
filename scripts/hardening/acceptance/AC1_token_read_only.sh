#!/usr/bin/env bash
# AC1 The workflow's token is read-only: ci.yml sets `permissions: contents: read` at the top, and no job or step asks
# for more.
# Static, on .github/workflows/ci.yml: exactly one permissions: key, at column 0 (the top level); its block is exactly
# `contents: read`; no permissions: key anywhere else (job or step); no write, write-all or read-all anywhere.
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/hardening/acceptance/lib.sh

[ -f "$WORKFLOW" ] || fail "$WORKFLOW is missing"
body=$(tr -d '\r' < "$WORKFLOW" | grep -vE '^[[:space:]]*#')

keys=$(echo "$body" | grep -nE '^[[:space:]]*permissions:' || true)
top=$(echo "$body" | grep -cE '^permissions:' || true)
all=$(printf '%s' "$keys" | grep -c . || true)
[ "$top" -eq 1 ] || fail "ci.yml has $top top-level permissions: keys, not one"
[ "$all" -eq 1 ] || fail "ci.yml has a permissions: key below the top level: $(echo "$keys" | grep -vE '^[0-9]+:permissions:' | head -3)"

inline=$(echo "$body" | sed -nE 's/^permissions:[[:space:]]*(.*)$/\1/p' | sed -E 's/[[:space:]]+$//')
[ -z "$inline" ] || fail "the top-level permissions are '$inline', not a block with contents: read"
block=$(echo "$body" | awk '/^permissions:/ { p = 1; next } p && /^[^ ]/ { p = 0 } p' | grep -vE '^[[:space:]]*$' \
  | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
[ "$block" = "contents: read" ] || fail "the top-level permissions block is '$(echo $block)', not exactly 'contents: read'"

if echo "$body" | grep -nE '(:[[:space:]]*|^[[:space:]]*)(write|write-all|read-all)[[:space:]]*$' > /dev/null; then
  fail "ci.yml asks for more than read: $(echo "$body" | grep -nE '(:[[:space:]]*|^[[:space:]]*)(write|write-all|read-all)[[:space:]]*$' | head -3)"
fi
pass "AC1 the workflow's token is read-only: top-level permissions contents: read, nothing asks for more"
