#!/usr/bin/env bash
# Shared helpers for card SBJ17-22's acceptance checks (docs/cards/SBJ17-22.md). Sourced, not run.
# The checks run from the repository root. They reuse SBJ17-17's helpers (fail, pass, WORKFLOW, job_ids, job_block_of,
# merge_base, require_module_green), which are left unchanged.
. scripts/java17f/acceptance/lib.sh

DEPENDABOT=.github/dependabot.yml

# A workflow file on stdin, printed without the steps that run this card's own checks (scripts/hardening/). A step is
# read from the "      - " that opens it to the next one, or to the end of the job's steps.
drop_hardening_steps() {
  awk '
    function flush() { if (buf != "" && index(buf, "scripts/hardening/") == 0) printf "%s", buf; buf = "" }
    { match($0, /^ */); ind = RLENGTH }
    /^      - / { flush(); instep = 1 }
    instep && $0 !~ /^[[:space:]]*$/ && ind < 6 { flush(); instep = 0 }
    instep { buf = buf $0 "\n"; next }
    { print }
    END { flush() }
  '
}

# A workflow file on stdin, normalised for comparing steps: comment-only lines and the top-level permissions block
# dropped, the ref and any trailing comment cut from uses: lines, this card's own check steps dropped.
normalise_workflow() {
  tr -d '\r' \
    | grep -vE '^[[:space:]]*#' \
    | awk '/^permissions:/ { skip = 1; next } skip && /^[^ ]/ { skip = 0 } !skip' \
    | sed -E 's/^([[:space:]]*(- )?uses:[[:space:]]*[^@[:space:]]+)@.*$/\1/' \
    | drop_hardening_steps
}
