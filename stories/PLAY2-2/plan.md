# Plan — PLAY2-2: QA-20261130-S3 B: farewell script prints bye s3

## Context

Add one Bash script, `qa/qa-20261130-s3-bye.sh`, that prints `bye s3` and exits 0, to `ophirgal/test-repo-for-halo` on the work branch `halo/feat/play2-2-20261130-101038` (target `main`). Acceptance criteria: (AC1) `bash qa/qa-20261130-s3-bye.sh` prints `bye s3` and exits 0; (AC2) only this one file is added. The story is the dependent half of QA run QA-20261130-S3 (blocked by PLAY2-1), but its content uses nothing from PLAY2-1. `spec.md`, `hld.md` and `work-items.md` sit beside this file in `stories/PLAY2-2/`.

## Research findings

- **Pattern to follow:** `hello_world.sh:1-4` — `#!/usr/bin/env bash` shebang, two comment lines naming the ticket and behavior ("Arguments are ignored. Needs nothing beyond Bash."), one `printf '%s\n' '<text>'` line. Tracked as mode `100755` (`git ls-files -s hello_world.sh`).
- **Sibling script:** `qa/qa-20261130-s3-hello.sh` on `origin/halo/feat/play2-1-20261130-095857` has the identical four-line shape for `hello s3`. Not on `main`; read only for consistency.
- **Change surface:** `qa/` does not exist in the checkout; the new file creates it. No existing file references the new path, so no caller, import, schema or shared constant is touched.
- **Contract:** CLI only — stdout exactly `bye s3\n` (7 bytes), stderr empty, exit 0, independent of arguments and stdin (`hld.md` §5).
- **Gate:** the repository has no `.github/` CI, no `.factory/` directory, no `CLAUDE.md`/`AGENTS.md`. Existing test layers are `bash test_hello_world.sh` (a script-specific shell test for `hello_world.sh` only, `README.md:12-15`) and the Python suites (`python -m unittest discover -s tests`, `python3 smoke_test.py`, `README.md:115-119`; `pyproject.toml` `testpaths = ["tests"]`). None covers the new script, and the spec forbids adding a test file.
- **Unknowns remaining:** none.

## Locked decisions and assumptions

**Locked decisions**
- Path `qa/qa-20261130-s3-bye.sh`; output exactly `bye s3` + one newline; exit 0; no stderr (spec FR1–FR3).
- Arguments and input ignored; Bash only (spec FR4–FR5).
- One file added, nothing else modified or removed; no test, CI or doc file (spec FR6, Non-Goals; `work-items.md` t1).
- `printf '%s\n'` over `echo`; `#!/usr/bin/env bash` shebang; LF line endings; mode `100755` (`hld.md` §6–7, `work-items.md` t1 criteria).

**Assumptions**
- The plan folder `stories/PLAY2-2/` is the platform's record and does not count against "only one file" (spec §9). If wrong, the reviewer must judge the diff on product files only.
- No committed test is expected; verification is by running the script (`hld.md` §6). If wrong, a test would breach AC2 — the spec wins.

## Solution proposal

Create a standalone four-line Bash script mirroring `hello_world.sh:1-4`: shebang, a comment line naming PLAY2-2 and the behavior, the line "Arguments are ignored. Needs nothing beyond Bash.", and `printf '%s\n' 'bye s3'`. Commit it executable (mode `100755`) with LF endings. No other file changes.

Key decisions: `printf` makes output byte-exact and immune to `echo` flag interpretation; the executable bit and shebang match repository convention and allow `./qa/qa-20261130-s3-bye.sh`. Alternatives rejected: `echo 'bye s3'` (inconsistent with the repo, flag-sensitive); a companion `test_*.sh` like `test_hello_world.sh` (breaks AC2); copying or sourcing the PLAY2-1 script (spec Non-Goals, and it is not on `main`).

## Ordered implementation steps

1. Create `qa/qa-20261130-s3-bye.sh` (new; creates `qa/`) with the four lines above, LF endings, and set it executable so git records mode `100755`. Advances AC1. Test layer: none existing covers it and none may be added (AC2); proof is a manual run in the implement evidence — `bash qa/qa-20261130-s3-bye.sh` stdout compared byte-for-byte to `bye s3\n`, empty stderr, exit 0, repeated with arguments (`--help`, `a b c`) and with `</dev/null`.
2. Confirm the diff against `main` lists exactly one added path, `qa/qa-20261130-s3-bye.sh` (plan folder aside), with mode `100755`. Advances AC2. Test layer: none; proof is `git diff --stat`/`git diff --summary` against `main` in the evidence.

Invariants: no authz, tenancy, concurrency or validation paths exist (constant output, no input). No dependencies to acquire. No generated deliverables.

## Work-item mapping

| Step | Work item |
|---|---|
| 1 | t1 — Add qa/qa-20261130-s3-bye.sh that prints "bye s3" |
| 2 | t1 — Add qa/qa-20261130-s3-bye.sh that prints "bye s3" |

## Verification and CI gate

- **Canonical gate:** the repository declares none in configuration (no CI, no `.factory/testing.md`). The documented suites are `bash test_hello_world.sh`, then `python -m unittest discover -s tests`, then `python3 smoke_test.py` (`README.md:12-15`, `115-119`); they must stay green, which they will since no file they read changes.
- **Local run:** the gate's own single run — `run-tests-gate.sh --run` on the committed SHA. Do not run the canonical commands by hand beside it.
- **Required layers:** all run in a pod (Bash and Python stdlib only). No provider CI configuration is needed. No `.factory/delivery-assets` obligation (a ~150-byte text file).
- **Done means:** gate green at the head; evidence shows AC1 (exact bytes `bye s3\n`, empty stderr, exit 0, same with arguments and closed stdin) and AC2 (one added file, mode `100755`).

## Risks and scope guards

- **CRLF line endings** would break Bash on `\r` — write with LF.
- **Missing executable bit** — not required by AC1, but breaks the convention in `hld.md`; verify mode `100755` in the diff.
- **Do NOT** modify `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py`, `pyproject.toml` or any Python package or test.
- **Do NOT** add a test, CI workflow, `.factory/` file or README entry; do not copy, create or edit `qa/qa-20261130-s3-hello.sh`.
- **Do NOT** merge or rebase PLAY2-1's branch into the work branch; base stays `main`.
- Existing checks may be reported blocked but never skipped, deleted or weakened.

## Clarification outcomes

None.
