#!/usr/bin/env bash
# AC4 .github/dependabot.yml asks for weekly GitHub Actions updates, so the pinned hashes are proposed for update.
# Static, on .github/dependabot.yml: it exists; version: 2; one update with package-ecosystem github-actions,
# directory / and schedule interval weekly; no other package-ecosystem (SBJ17-Q34 item 2: GitHub Actions only).
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/hardening/acceptance/lib.sh

[ -f "$DEPENDABOT" ] || fail "$DEPENDABOT is missing"
body=$(tr -d '\r' < "$DEPENDABOT" | grep -vE '^[[:space:]]*#' | sed -E "s/[\"']//g; s/[[:space:]]+$//")

echo "$body" | grep -qE '^version:[[:space:]]*2$' || fail "$DEPENDABOT does not say version: 2"
ecos=$(echo "$body" | sed -nE 's/^[[:space:]]*(- )?package-ecosystem:[[:space:]]*(.*)$/\2/p')
[ "$ecos" = "github-actions" ] || fail "$DEPENDABOT updates '$(echo $ecos)', not github-actions alone"
echo "$body" | grep -qE '^[[:space:]]*(- )?directory:[[:space:]]*/$' || fail "$DEPENDABOT does not read directory /"
echo "$body" | grep -qE '^[[:space:]]*interval:[[:space:]]*weekly$' || fail "$DEPENDABOT does not ask weekly"
pass "AC4 Dependabot asks weekly for GitHub Actions updates, and for nothing else"
