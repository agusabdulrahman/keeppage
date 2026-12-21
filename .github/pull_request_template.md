# AI Agent PR Verification Checklist

> Can be copied to `.github/pull_request_template.md` so it appears automatically on every PR.
> Goal: reviewers assess **verification artifacts** instead of reading code line by line.

## Deterministic (Required)
- [ ] `verify` is green in CI (lint, format, type check, tests, suppression check)
- [ ] No new suppression comments (`# noqa`, `# type: ignore`, `eslint-disable`, `@ts-ignore`, `// ignore:`)
- [ ] Guardrail configuration is unchanged, or the change was approved by a human and is explained below
- [ ] New tests cover the normal case and main edge cases; no tests were deleted or skipped

## Runtime Verification
- [ ] Affected flows in `FEATURE_MAP.md` were tried in the running app: _list the features_
- [ ] No errors in the browser console, server logs, or network requests

## Review Artifacts
- [ ] Screenshot or short video (for UI changes)
- [ ] State / flow diagram (if the logic or state transitions are complex)
- [ ] Summary: what changed, why, and known risks

## Notes for the Reviewer
<!-- Guardrail config changes, design decisions, or anything that needs manual checking. -->
