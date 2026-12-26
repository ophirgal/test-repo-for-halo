# Feature Specification Document — PLAY2-2: QA-20261130-S3 B: farewell script prints bye s3

## 1. Feature Overview

- **Summary:** add one Bash script, `qa/qa-20261130-s3-bye.sh`, that prints `bye s3` and exits 0.
- **Problem statement:** the QA run QA-20261130-S3 needs a second, dependent story to show that a story held by its blocker (PLAY2-1, "QA-20261130-S3 A: greeting script prints hello s3") is released and delivered once that blocker moves on.
- **Target users / actors:** a QA engineer running the factory's QA scenario, and the reviewer who checks the pull request.

## 2. Goals & Non-Goals

### Goals

- A QA engineer can run `bash qa/qa-20261130-s3-bye.sh` from the repository root and see `bye s3`, with exit status 0.
- The change is the smallest possible: one new file.

### Non-Goals

- No change to any existing file — including `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py`, and the Python packages and tests.
- No change to, or copy of, the sibling script `qa/qa-20261130-s3-hello.sh` from PLAY2-1.
- No new test file, CI workflow, documentation or README entry (the story allows only the one file).
- No arguments, options, environment variables or input handling.

## 3. Functional Requirements

- **FR1 — Location:** the script lives at `qa/qa-20261130-s3-bye.sh`, relative to the repository root.
- **FR2 — Output:** running `bash qa/qa-20261130-s3-bye.sh` writes exactly `bye s3` (lowercase, one space) followed by a single newline to standard output, and nothing to standard error.
- **FR3 — Exit status:** the run exits with status 0.
- **FR4 — No input:** the script reads no input; any arguments are ignored and the output is the same.
- **FR5 — Only Bash:** it needs nothing beyond Bash, like the existing `hello_world.sh` and the sibling PLAY2-1 script.
- **FR6 — One file:** the change adds this one file and modifies or removes no other repository file (the factory's own plan folder `stories/PLAY2-2/` aside — see Assumptions).

## 4. User Experience & Behavior

- **Flow:** from the repository root, the QA engineer runs `bash qa/qa-20261130-s3-bye.sh`; the terminal shows one line, `bye s3`, and the prompt returns with status 0.
- **States:** none — the script has no state, no input and no error path.
- **Look and feel:** none specified beyond the exact output text.

## 5. Acceptance Criteria

1. Running `bash qa/qa-20261130-s3-bye.sh` prints `bye s3` and exits 0.
2. Only this one file is added.

## 6. Dependencies & Constraints (product-level)

- **Blocker:** PLAY2-1 ("QA-20261130-S3 A: greeting script prints hello s3") is linked as this story's blocker; this story demonstrates release by that blocker. PLAY2-1's work (branch `halo/feat/play2-1-20261130-095857`, adding `qa/qa-20261130-s3-hello.sh`) is not on `main` yet. This story does not use anything PLAY2-1 delivers, so its content does not depend on it — only its scheduling does.
- **Repository rules:** the repository has no `CLAUDE.md`, `AGENTS.md`, `.factory/` gates or CI workflow on `main`; nothing collides with the one-file scope.
- **Merge:** a person merges the pull request after review; the factory never merges.

## 7. Technical Design (deferred to STRUCTURE)

Deferred to STRUCTURE. The product imposes only: Bash, one file at the stated path, the exact output above.

## 8. Open Questions

None blocking.

## 9. Assumptions

Decided in auto mode (not critical: none changes scope, data, security or anything others rely on):

- **Exact output:** `bye s3` followed by one newline, nothing else on stdout or stderr — matching the sibling PLAY2-1 spec.
- **Arguments:** ignored; output is always the same.
- **"Only this one file":** counts repository product files; the factory's plan folder `stories/PLAY2-2/` (spec, design, plan) is the platform's record, not part of the change, as in PLAY2-1.
- **`qa/` folder:** it does not exist on `main` today; if PLAY2-1 has not merged first, this file creates it. Either merge order works, as the two stories add different files.
- **Executable bit / shebang:** not required, since the criterion runs it through `bash`; a `#!/usr/bin/env bash` line like the sibling script is fine.
