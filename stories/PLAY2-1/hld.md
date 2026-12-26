# High-Level Design — PLAY2-1: QA-20261130-S3 A: greeting script prints hello s3

## 1. System Overview

- **What:** one new Bash script, `qa/qa-20261130-s3-hello.sh`, that writes `hello s3` plus one newline to stdout and exits 0.
- **Why:** QA run QA-20261130-S3 needs a harmless, easily verified change carried through the factory end to end.
- **Responsibility:** print a fixed line; nothing else. No input, no state, no side effects.

## 2. Architecture Overview

- **Component:** a single standalone script in a new top-level folder `qa/` (verified absent on `main` at `92ce761`; `ls qa` fails). It is not imported, sourced or called by anything.
- **Existing pattern followed:** `hello_world.sh` (repo root, mode `100755`): `#!/usr/bin/env bash` shebang, a short comment header naming the ticket, then one `printf '%s\n' '<text>'` line and implicit exit 0.
- **Boundaries:** no existing file changes — `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py`, the Python packages (`guestbook/`, `kvstore/`, `linkcheck/`, `src/ledger/`) and `tests/` stay untouched.
- **External dependencies:** Bash only (no coreutils call beyond the `printf` builtin).

## 3. Data Flow Design

- Synchronous, one step: `bash qa/qa-20261130-s3-hello.sh [any args]` → stdout `hello s3\n` → exit status 0. Stdin, arguments and environment are never read. No events, no async processing, no files written.

## 4. Component Breakdown

| Name | Responsibility | Inputs / Outputs | Repository |
|---|---|---|---|
| `qa/qa-20261130-s3-hello.sh` | Print the fixed greeting and exit 0 | In: none (args ignored). Out: stdout `hello s3\n`, stderr empty, exit 0 | `ophirgal/test-repo-for-halo` |

## 5. Interface Contracts

- **CLI contract:** invocation `bash qa/qa-20261130-s3-hello.sh` from the repo root (also `./qa/qa-20261130-s3-hello.sh`, file mode 755).
- **Output:** exactly the 9 bytes `hello s3\n` on stdout (lowercase, one space, one newline, no colour, no blank lines); 0 bytes on stderr.
- **Exit status:** 0, always — with no arguments, with arbitrary arguments (including option-like ones such as `-n`, `--x`, `foo`), and with stdin closed or empty.
- No APIs, events or cross-repo contracts. PLAY2-2 (blocked by this story) is not designed here.

## 6. Key Technical Decisions

- **`printf` with a fixed format, not `echo`:** a fixed `'%s\n'` format with a literal argument prints the same bytes on every Bash version; arguments never reach it. Verified in the shell: a script of this shape run as `bash t.sh foo -n --x` printed `hello s3\n` (9 bytes per `od -c`), 0 bytes to stderr, exit 0, on both GNU Bash 5.3.20 and macOS `/bin/bash` 3.2.57.
- **Mirror `hello_world.sh`:** same shebang, comment header naming the ticket (`PLAY2-1`), mode 755 — the repository's own convention for greeting scripts.
- **No test file:** the spec's acceptance criterion 2 allows exactly one added file, so verification is by running the script (in the implementer's run and in review), not a committed test. Alternative considered — a `qa/test_...sh` like `test_hello_world.sh` — rejected as it breaks FR6.
- **One work item:** the change is a single file; splitting it would be micro-fragmentation.

## 7. Risks & Constraints

- **Repo gates:** verified none on `main` — no `AGENTS.md`, `CLAUDE.md`, `.factory/` or `.github/workflows/`. The existing Python tests (`tests/`, `smoke_test.py`) and `test_hello_world.sh` are unaffected because no file they read changes; running them stays green.
- **Executable bit:** if mode 755 is lost, `bash qa/...` still works (the criterion's invocation); only `./qa/...` would fail. The work item requires mode 755 in git (`100755`).
- **Line endings:** a CRLF file would print `hello s3\r\n`; the file must use LF endings.
- **Scale / performance / security:** not applicable — constant output, no input, no network, no files written, no secrets.

## 8. Assumptions

- The plan folder `stories/PLAY2-1/` is the factory's and is outside the "one file" criterion (as the spec states); outside it, the diff against `main` holds only `qa/qa-20261130-s3-hello.sh`.
- Run from the repository root, as the spec's relative path implies. Risk if wrong: none for correctness of output; a run from elsewhere just needs the path adjusted.
