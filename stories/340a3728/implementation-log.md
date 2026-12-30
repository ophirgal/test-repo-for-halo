## Summary
- Adds `SUPPORT.md` at the repo root: one sentence giving the product owner's support rule — customer support answers in Hebrew and English only, Sunday to Thursday, 9:00-17:00 Israel time.
- Nothing else changes. `stories/340a3728/` is the platform's own story folder (plan and this log), not scope added by the story.

## What was done
- Created `SUPPORT.md` with exactly one line, the rule word for word with sentence case: `Customer support answers in Hebrew and English only, Sunday to Thursday, 9:00-17:00 Israel time.`
- Followed the plan without departures.

## Verification
- `printf '...\n' | cmp - SUPPORT.md` exits 0, so the content matches the planned line byte for byte.
- `git diff --stat main...HEAD` lists only `SUPPORT.md` and `stories/340a3728/`.
- No automated tests: a doc file has no behaviour to test. No screenshot: there is no UI change.
