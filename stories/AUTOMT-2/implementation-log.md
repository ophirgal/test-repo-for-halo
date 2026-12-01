# Implementation log — AUTOMT-2: Add a CODE_OF_CONDUCT.md with a short code of conduct

## What was done
- Added `CODE_OF_CONDUCT.md` at the repository root with the exact text from the approved plan: a heading, one intro line and five numbered one-sentence rules.
- No other files changed. There are no departures from the plan.

## What was run
- `test -f CODE_OF_CONDUCT.md` → the file exists.
- `grep -cE '^[0-9]+\. ' CODE_OF_CONDUCT.md` → `5` (the story allows at most five rules).
- `git diff --stat main...HEAD` → only `CODE_OF_CONDUCT.md`, plus the plan folder `stories/AUTOMT-2/`.
- `bash test_hello_world.sh` → `OK: 13 checks passed`. This was only a sanity check: the change is docs-only.

## Not verified
- The Python test suite (`pytest`) was not run. The change touches no code.
- Whether "the repository maintainers" is a clear enough place to report problems. A maintainer can add a real contact later.
