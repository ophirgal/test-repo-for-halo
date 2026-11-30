# PLAY2-8 — QA-20261130-S3 C: script prints `c s3`

## 1. Your choice
None.

## 2. Decided differently from what was asked
None. The plan does what the story asks.

## 3. What changes for people
A QA engineer can run `bash qa/qa-20261130-s3-c.sh`. It prints `c s3` and exits 0. Users, operators and admins see no other change.

## 4. Decisions and assumptions
- **Decision:** the script is written in the same style as the repository's existing `hello_world.sh`: a Bash shebang, a one-line comment that names the ticket, and one `printf` that prints the text plus a newline. Not chosen: `echo`, because `printf` gives the same output in every shell.
- **Decision:** the file is marked executable, as `hello_world.sh` is. The acceptance check runs it with `bash`, so this only makes it easier to run directly.
- **Decision:** the script ignores any arguments.
- **Decision:** no tests, README entry or CI changes, because the story says only this one file is added.
- **Assumption, checked in the code:** there is no `qa/` folder yet, so the build creates it to hold the script. No other file is added to it.
- **Assumption, not checked:** "prints `c s3`" means exactly `c s3` followed by one newline. If PLAY2-9, the story this one blocks, expects no trailing newline, its comparison would fail.
- **Assumption:** the files the platform writes in `stories/PLAY2-8/` (the plan and this summary) don't count against "only this one file is added".

## 5. Removed or switched off
None.

## 6. Data, security and privacy
None. The script reads no input and stores no data. It needs no secrets, makes no network calls and adds no dependencies.

## 7. Between repositories
None. Only `ophirgal/test-repo-for-halo` changes, and the merge request targets `main`. PLAY2-9 is blocked by this story, so this change must land before PLAY2-9.

## 8. Risks, and what was not tried
- If PLAY2-9 relies on a different path or output, it breaks. The plan uses the path and text exactly as the story gives them.
- The script was not tried on systems without Bash. The story's own check runs it with `bash`.

## 9. Done when
| Check | Expected |
|---|---|
| `bash qa/qa-20261130-s3-c.sh` | prints `c s3` |
| Exit code of that run | `0` |
| Files the branch adds or changes compared with `main`, apart from `stories/PLAY2-8/` | only `qa/qa-20261130-s3-c.sh` |
