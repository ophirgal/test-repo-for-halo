# Plan — PLAY2-1: QA-20261130-S3 A: greeting script prints hello s3

## Context

PLAY2-1 adds one standalone Bash script, `qa/qa-20261130-s3-hello.sh`, which prints `hello s3` and exits 0. It is the harmless change that carries QA run QA-20261130-S3 through the factory. There are two acceptance criteria: AC1, running `bash qa/qa-20261130-s3-hello.sh` prints `hello s3` and exits 0; AC2, only this one file is added. The change lands in `ophirgal/test-repo-for-halo` on work branch `halo/feat/play2-1-20261130-095857`, which was cut from `main`. The approved requirement (`spec.md`), the design (`hld.md`) and the single work item `t1` (`work-items.md`) sit beside this file in `stories/PLAY2-1/`.

## Research findings

- **Pattern to mirror:** `hello_world.sh:1-4` is the repo's existing greeting script, committed with mode `100755`. It has the shebang `#!/usr/bin/env bash` (line 1), a two-line comment header that names the ticket and says arguments are ignored (lines 2–3), and a single `printf '%s\n' 'Hello, World!'` (line 4). It exits 0 implicitly.
- **Change surface:** one new file, `qa/qa-20261130-s3-hello.sh`. The `qa/` folder does not exist on the work branch (`ls qa` fails). Nothing imports, sources or calls the new script.
- **Contract (from `hld.md` §5):** stdout is exactly the 9 bytes `hello s3\n`, stderr is empty, and the exit status is 0. This holds for any arguments (`foo`, `-n`, `--x`) and with empty stdin. The file uses LF endings and mode `100755`.
- **Line endings:** there is no `.gitattributes`, so git applies no conversion. The file must be written with LF endings.
- **Repo gates:** the repo has no `CLAUDE.md`, `AGENTS.md`, `.factory/` (so no `testing.md`, `delivery-assets` or `local-test-gate:`) and no `.github/workflows/`, so no provider CI runs.
- **Existing test layers:**
  - `test_hello_world.sh`: a Bash test of `hello_world.sh` only, run with `bash test_hello_world.sh`.
  - `pytest` over `tests/`: configured in `pyproject.toml:18-19`.
  - `smoke_test.py`: an HTTP smoke test of `serve.py`, documented in `README.md:119`.
  - None of these reads anything under `qa/`.
- **Current diff:** `git diff --stat origin/main...HEAD` shows only `stories/PLAY2-1/` (spec, hld, work-items).
- **Unknowns remaining:** none.

## Locked decisions and assumptions

**Locked decisions**
- Path `qa/qa-20261130-s3-hello.sh`, relative to the repo root (spec FR1).
- Output exactly `hello s3` plus one newline on stdout and nothing on stderr (spec FR2; `hld.md` §5).
- Exit status 0 (spec FR3).
- Arguments, stdin and environment are ignored (spec FR4).
- Bash only (spec FR5).
- Only this one product file is added (spec FR6, AC2). That means no test file, no README entry and no CI.
- Use `printf` with the fixed format `'%s\n'`, not `echo` (`hld.md` §6).
- Mirror `hello_world.sh`: same shebang, a comment header naming `PLAY2-1`, mode 755 (`hld.md` §6, work item `t1`).
- The target branch is `main`.

**Assumptions**
- **The plan folder is outside AC2.** `stories/PLAY2-1/` is the factory's and does not count against "only one file". Evidence: spec §9 and `hld.md` §8. If wrong: the PR would fail AC2 because of platform-owned files, which the platform commits on every story. No product change could fix that.
- **Verification is by running the script, not a committed test.** Evidence: AC2 allows one file, and `hld.md` §6 rejects a `qa/test_…sh`. If wrong: a reviewer would want a test file, and adding one would need a spec change.

## Solution proposal

Create `qa/qa-20261130-s3-hello.sh` as a four-line copy of the `hello_world.sh` pattern:

- the shebang `#!/usr/bin/env bash`;
- a comment line naming `PLAY2-1` and saying the script prints `hello s3` and exits 0;
- a comment line saying arguments are ignored and nothing beyond Bash is needed;
- `printf '%s\n' 'hello s3'`.

Commit the file with the executable bit (`100755`) and LF endings. The script never reads `$@`, stdin or environment variables, so arguments cannot change its output.

Key decisions:
- A fixed `printf` format, because `echo` treats `-n`/`-e` differently across Bash builds. `hld.md` records a check on Bash 3.2.57 and 5.3.20.
- The implicit exit status of the final successful builtin, with no explicit `exit 0`. This matches `hello_world.sh`.
- No `set -euo pipefail`. The pattern script does not use it, and it adds nothing to a single builtin.

Alternatives rejected:
- An accompanying `qa/test_qa-20261130-s3-hello.sh`, as with `test_hello_world.sh`. It breaks AC2/FR6.
- Extending `test_hello_world.sh` to cover the new script. It modifies an existing file, which FR6 forbids.
- A README entry. It is a non-goal in the spec.

## Ordered implementation steps

1. **Create `qa/qa-20261130-s3-hello.sh`** (new file, new folder `qa/`). Write the shebang, the two comment lines and `printf '%s\n' 'hello s3'`, with LF endings and no trailing blank lines. Advances AC1. Test layer: none committed (AC2 forbids a test file); the step 3 checks cover it.
2. **Set the executable bit:** run `chmod 755 qa/qa-20261130-s3-hello.sh`, then confirm `git ls-files -s qa/qa-20261130-s3-hello.sh` shows `100755` once the file is staged. Advances AC1 (the `./qa/...` invocation in work item `t1`). Test layer: none committed; checked in step 3.
3. **Verify the contract by running the script** from the repo root. These are the implementer's checks in the evidence, not committed files:
   - `bash qa/qa-20261130-s3-hello.sh` shows stdout bytes equal to `printf 'hello s3\n'` (`cmp`), empty stderr and exit 0;
   - the same holds with arguments `foo -n --x`;
   - the same holds for `./qa/qa-20261130-s3-hello.sh`;
   - the same holds with `env -i /bin/bash --noprofile --norc qa/qa-20261130-s3-hello.sh`;
   - `od -c` or `file` shows no `\r`.

   Advances AC1. Test layer: manual run. There is no layer that can hold it without breaking AC2.
4. **Confirm the diff scope:** `git diff --name-status origin/main...HEAD` lists `A qa/qa-20261130-s3-hello.sh` and, otherwise, only paths under `stories/PLAY2-1/`. Advances AC2. Test layer: diff inspection.

Implicit invariants: authorization, tenancy, concurrency, idempotency and input validation do not apply, because the script has no input, state, network or file writes. The step 3 argument cases cover the error-path invariant that "arguments never alter output". No dependencies are acquired. There are no generated deliverables and no binaries.

## Work-item mapping

| Step | Work item | Title |
|---|---|---|
| 1 | t1 | Add qa/qa-20261130-s3-hello.sh that prints hello s3 |
| 2 | t1 | Add qa/qa-20261130-s3-hello.sh that prints hello s3 |
| 3 | t1 | Add qa/qa-20261130-s3-hello.sh that prints hello s3 |
| 4 | t1 | Add qa/qa-20261130-s3-hello.sh that prints hello s3 |

## Verification and CI gate

- **Canonical gate:** the repo has no CI configuration and no `local-test-gate:`. The documented test commands, in README order, are `bash test_hello_world.sh`, then `python3 -m pytest` (over `tests/`, per `pyproject.toml:18-19`), then `python3 smoke_test.py`. All three run in a pod: Bash, Python ≥3.9 with `pytest`, and localhost only. None touches `qa/`.
- **The one local run:** the gate's own, `run-tests-gate.sh --run` on the committed SHA. Do not run the canonical commands by hand beside it.
- **What the gate must show:** every existing check stays green, and the run is recorded against the head SHA. The step 3 run shows exact 9-byte stdout, empty stderr and exit 0, both bare and with arguments. Step 4 shows a diff of exactly one product file, with mode `100755`.
- **Not required:** provider CI configuration (CI is not the deliverable). `.factory/testing.md` and `.factory/delivery-assets` obligations do not apply because those files do not exist.

## Risks and scope guards

**Risks**
- **CRLF endings would print `hello s3\r\n`.** Mitigation: the `od -c` / `cmp` check in step 3.
- **A lost executable bit would break `./qa/...`.** The AC1 `bash` invocation would still work. Mitigation: the `100755` check in step 2.
- **A reviewer might read AC2 as including `stories/PLAY2-1/`.** Mitigation: the assumption is stated in spec §9 and here.

**Scope guards (the implement phase must NOT):**
- modify or remove any existing file, including `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py`, `smoke_test.py`, `pyproject.toml`, `.gitignore`, `guestbook/`, `kvstore/`, `linkcheck/`, `src/ledger/` and `tests/`;
- add a test file, CI workflow, `.factory/` file, `.gitattributes`, documentation or README entry;
- add argument parsing, options, environment variables, colour or extra output;
- touch anything belonging to PLAY2-2;
- delete, skip, disable or weaken an existing check to make the gate green. A failing pre-existing check is reported as blocked.

## Clarification outcomes

None.
