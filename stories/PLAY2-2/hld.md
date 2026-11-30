# HLD — PLAY2-2: QA-20261130-S3 B: farewell script prints bye s3

## 1. System Overview

- **What:** one new Bash script, `qa/qa-20261130-s3-bye.sh`, that prints `bye s3` and exits 0 (spec FR1–FR6).
- **Why:** the QA-20261130-S3 run needs a second story, blocked by PLAY2-1, to show that a blocked story is released and delivered.
- **Responsibility:** print one fixed line. No input, no state, no error path.

## 2. Architecture Overview

- A single standalone script; no module, library or service is involved.
- It follows the existing pattern of `hello_world.sh` (repo root, lines 1–4): `#!/usr/bin/env bash` shebang, a comment naming the ticket and behavior, and one `printf '%s\n' '<text>'` line. The sibling PLAY2-1 script (`qa/qa-20261130-s3-hello.sh` on `origin/halo/feat/play2-1-20261130-095857`) uses the same shape, committed with mode `100755`.
- External dependency: Bash only (verified locally with GNU bash 5.3; `printf '%s\n' 'bye s3'` emits exactly the 7 bytes `b y e ␠ s 3 \n`).
- The `qa/` directory does not exist on `main` today; this change creates it if PLAY2-1 has not merged first.

## 3. Data Flow Design

- Synchronous, one step: `bash qa/qa-20261130-s3-bye.sh [any args]` → writes `bye s3\n` to stdout → exit 0.
- Arguments are never read; stdin is never read; nothing is written to stderr; no files or environment variables are touched.

## 4. Component Breakdown

| Component | Responsibility | Inputs / Outputs | Repository |
|---|---|---|---|
| `qa/qa-20261130-s3-bye.sh` | Print the farewell line and exit 0 | In: none (args ignored). Out: stdout `bye s3\n`, stderr empty, exit 0 | `ophirgal/test-repo-for-halo` |

## 5. Interface Contracts

- **CLI contract:** `bash qa/qa-20261130-s3-bye.sh` from the repository root → stdout is exactly `bye s3` plus one newline; stderr is empty; exit status 0. Same result with any arguments (e.g. `--help`, `x y`) and with stdin closed or redirected.
- No APIs, events or cross-repo contracts.

## 6. Key Technical Decisions

- **`printf '%s\n'` over `echo`:** matches `hello_world.sh` and the sibling script, and its output does not vary with shell options or arguments that look like `echo` flags.
- **Shebang + executable bit (mode 100755):** not required by the spec (it runs via `bash`), but adopted for consistency with `hello_world.sh` and the PLAY2-1 script; also lets `./qa/qa-20261130-s3-bye.sh` work.
- **No test file:** the spec forbids any file besides the script (FR6, Non-Goals); verification is done by running the script in the PR's checks, not by a committed test. Alternative (a `test_*.sh` like `test_hello_world.sh`) rejected as out of scope.
- **No dependency on PLAY2-1's content:** the script is written fresh; nothing is copied from or sourced from the sibling file.

## 7. Risks & Constraints

- **Repository gates:** `main` has no `CLAUDE.md`, `AGENTS.md`, `.factory/` directory or CI workflow (`.github/workflows` absent), so no gate beyond review applies.
- **Merge order with PLAY2-1:** both stories add different files under `qa/`; either merge order is conflict-free.
- **Scale / security / performance:** not applicable — a constant output with no input, no network and no file access.
- **Line endings:** the file must use LF line endings; CRLF would make Bash fail on the `\r`. The coding agent writes it with LF.

## 8. Assumptions

- The factory's plan folder `stories/PLAY2-2/` is the platform's record, not part of the one-file change (spec §9).
- Exact output is `bye s3` with one trailing newline, nothing else (spec §9).
