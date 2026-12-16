# OKB-20 — QA-20261216-S3: add s3 file

## Context
QA story: add a plain-text marker file to the target repo `ophirgal/test-repo-for-halo` so the factory pipeline opens a merge request against `main`. Nothing else changes.

## Change
- Create `qa/qa-20261216-s3.txt`. It holds exactly one line, `S3`, ending in a newline (bytes `S3\n`).
- `qa/` is not on `main` yet. Other branches put earlier QA files in this folder (e.g. `qa/qa-20261130-s3-hello.sh`), so the build creates `qa/` here.
- Commit it on `halo/feat/okb-20-20261216-095349` with the message `OKB-20: Add qa/qa-20261216-s3.txt with "S3"`, which matches the `<KEY>: <summary>` style of earlier QA commits.

## Assumptions (auto mode)
- The file ends in a newline (the POSIX text-file convention, and it avoids a "no newline at end of file" warning in the diff). It has no BOM and uses LF line endings.
- No README, docs or test changes. The story asks for none.

## Verification
- `cat -A qa/qa-20261216-s3.txt` shows exactly `S3$`.
- `wc -l` prints 1.
- `git show --stat HEAD` lists only that file (plus the plan folder, if the platform added it).
- No test suite run. Checked on this branch: the repo has no CI config (no `.github/`). Nothing outside `stories/` and `docs/` mentions `qa`, globs or `*.txt`. Pytest runs only `tests/` (`pyproject.toml` sets `testpaths = ["tests"]`). So nothing picks up files under `qa/`.
