## Summary
- Adds `farewell.txt` at the repository root with the single line `Goodbye, everyone!` (with a trailing newline).
- The text was changed from the story's `Goodbye, world!` at the reviewer's request on the PR.
- No tests and no other changes, as the story asks.

## Build log
- Created `farewell.txt` as planned. No departures from the plan.
- Verified: `cat farewell.txt` prints `Goodbye, world!`; `wc -l farewell.txt` prints `1`.
- Nothing left unverified.

## PR feedback
- Reviewer asked (PR comment 8233873362) to change the text to `Goodbye, everyone!`. Done; this departs from the story and plan (`Goodbye, world!`) by the reviewer's decision.
- Verified: the file is exactly `Goodbye, everyone!` plus one newline (checked with `xxd`).
