#!/usr/bin/env bash
# AC2 Every `uses:` in ci.yml names an action by a full 40-character commit hash, with its version tag in a comment on
# the same line.
# Static, on .github/workflows/ci.yml: at least one uses: line; every one is
# `uses: <owner>/<repo>[/<path>]@<40 lowercase hex> # v<version>`; and the comment is true: the tag v<version> of
# github.com/<owner>/<repo> points at that hash (git ls-remote, peeled when the tag is annotated). The comment names an
# exact release, not a moving major tag (docs/cards/SBJ17-22.md, Plan, Decisions taken).
set -euo pipefail
cd "$(dirname "$0")/../../.."
. scripts/hardening/acceptance/lib.sh

[ -f "$WORKFLOW" ] || fail "$WORKFLOW is missing"
lines=$(tr -d '\r' < "$WORKFLOW" | grep -nE '^[[:space:]]*(- )?uses:' || true)
n=$(printf '%s' "$lines" | grep -c . || true)
[ "$n" -gt 0 ] || fail "ci.yml has no uses: line"

pattern='^[0-9]+:[[:space:]]*(- )?uses:[[:space:]]*([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)(/[^@[:space:]]+)?@([0-9a-f]{40})[[:space:]]+#[[:space:]]*(v[0-9][^[:space:]]*)[[:space:]]*$'
bad=0
while IFS= read -r l; do
  if [[ ! "$l" =~ $pattern ]]; then
    echo "  line ${l%%:*}: not pinned to a 40-character hash with its version tag in a comment: ${l#*:}" >&2
    bad=$((bad + 1)); continue
  fi
  repo=${BASH_REMATCH[2]}; sha=${BASH_REMATCH[4]}; tag=${BASH_REMATCH[5]}
  refs=$(git ls-remote --tags "https://github.com/$repo" "refs/tags/$tag" "refs/tags/$tag^{}") \
    || fail "could not read the tags of github.com/$repo"
  peeled=$(echo "$refs" | awk -v t="refs/tags/$tag^{}" '$2 == t { print $1 }')
  plain=$(echo "$refs" | awk -v t="refs/tags/$tag" '$2 == t { print $1 }')
  target=${peeled:-$plain}
  if [ -z "$target" ]; then
    echo "  line ${l%%:*}: github.com/$repo has no tag $tag" >&2; bad=$((bad + 1))
  elif [ "$target" != "$sha" ]; then
    echo "  line ${l%%:*}: $repo tag $tag is $target, not $sha" >&2; bad=$((bad + 1))
  else
    echo "  line ${l%%:*}: $repo@$sha is $tag"
  fi
done <<< "$lines"
[ "$bad" -eq 0 ] || fail "$bad of $n uses: lines are not pinned to the commit their version tag names"
pass "AC2 all $n uses: lines name an action by a full commit hash, with the version tag that points at it"
