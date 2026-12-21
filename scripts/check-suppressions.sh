#!/usr/bin/env bash
# Reject comments that silence the linter/type-checker in NEW code.
# Existing code is not checked, so it is safe to add to an existing repo.
#
# Comparison base: $GUARDRAIL_BASE, or the merge-base with origin/main / origin/master / main / master.
set -euo pipefail

PATTERN='#[[:space:]]*noqa|#[[:space:]]*type:[[:space:]]*ignore|#[[:space:]]*pyright:[[:space:]]*ignore|eslint-disable|oxlint-disable|@ts-ignore|@ts-nocheck|//[[:space:]]*ignore(_for_file)?:'
EXCLUDES=(':(exclude)*.md' ':(exclude)**/check-suppressions.sh')

base="${GUARDRAIL_BASE:-}"
if [ -z "$base" ]; then
  for ref in origin/main origin/master main master; do
    if git rev-parse --verify -q "$ref" >/dev/null; then
      base="$(git merge-base HEAD "$ref")"
      break
    fi
  done
fi
base="${base:-HEAD}"

# Lines added (commits + working tree) relative to the base.
hits="$(git diff --unified=0 --no-color "$base" -- . "${EXCLUDES[@]}" | awk -v pat="$PATTERN" '
  /^\+\+\+ b\// { file = substr($0, 7); next }
  /^@@/ { split($3, a, ","); line = substr(a[1], 2) + 0; next }
  /^\+/ { if ($0 ~ pat) print file ":" line ": " substr($0, 2); line++ }
')"

# New files not yet tracked by git.
while IFS= read -r -d '' f; do
  if found="$(grep -nE "$PATTERN" -- "$f")"; then
    hits+=$'\n'"$(printf '%s\n' "$found" | sed "s|^|$f:|")"
  fi
done < <(git ls-files -z --others --exclude-standard -- . "${EXCLUDES[@]}")

hits="$(printf '%s' "$hits" | sed '/^$/d')"
if [ -n "$hits" ]; then
  echo "✗ New suppression comments found (compared to ${base:0:12}):"
  echo "$hits"
  echo
  echo "Fix the root cause instead of silencing the error. If it truly cannot be avoided,"
  echo "get approval from a human reviewer and explain why in the PR description."
  exit 1
fi
echo "✓ No new suppression comments."
