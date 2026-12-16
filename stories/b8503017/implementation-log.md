# Implementation log: QA-20261216-S2 add greeting file

## What changed
- Added `qa/qa-20261216-s2.txt` (this also creates the new `qa/` folder). It contains exactly `Hello from S2` followed by one trailing newline, 14 bytes in total, as the plan says.
- No other files changed. Nothing departs from the plan.

## Verification
- `printf 'Hello from S2\n' | cmp - qa/qa-20261216-s2.txt` exited 0, so the file matches byte for byte.
- `wc -c` reported 14 bytes.
- After the commit, `git status` showed a clean tree, and the commit touches only the new file.
- I didn't run the test suite. This change is a plain text file that no code reads.

## Follow-up: second line (requested in the story chat)
- During review, a person asked for a second line, `Bye from S2`, after the greeting, ending with a newline. This goes beyond the original plan (one line, 14 bytes), and I made the change as requested.
- The file is now `Hello from S2\nBye from S2\n`, 26 bytes. The first line still matches the spec exactly.
- `printf 'Hello from S2\nBye from S2\n' | cmp - qa/qa-20261216-s2.txt` exited 0. The commit changes only this file.

## Review finding F-1c3de28a (second line is out of scope): left open on purpose
- The second line is not scope creep by the build. While this story waited on review, the platform started a build turn with a person's request from the Halo story chat: "Please add a second line "Bye from S2" to qa/qa-20261216-s2.txt (after the greeting line, also ending with a newline)." A change requested in the story chat is the developer's decision, so I kept it rather than reverting it.
- The plan's 14-byte check (`printf 'Hello from S2\n' | cmp - ...`) is replaced by the 26-byte check above. `plan.md` is the approved plan and isn't the build's to edit, so it still describes the single-line file.
- spec.txt still holds: line 1 is exactly `Hello from S2`.
- **For the merger:** if the second line wasn't wanted after all, delete line 2 so the file is exactly `Hello from S2\n`.
