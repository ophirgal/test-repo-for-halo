# Feature Specification Document — PLAY2-1: QA-20261130-S3 A: greeting script prints hello s3

## 1. Feature Overview

- **Summary:** add one Bash script, `qa/qa-20261130-s3-hello.sh`, that prints `hello s3` and exits 0.
- **Problem statement:** the QA run QA-20261130-S3 needs one harmless, easily verified change to carry through the factory end to end (intake, design, implementation, pull request).
- **Target users / actors:** a QA engineer running the factory's QA scenario, and the reviewer who checks the pull request.

## 2. Goals & Non-Goals

### Goals

- A QA engineer can run `bash qa/qa-20261130-s3-hello.sh` from the repository root and see `hello s3`, with exit status 0.
- The change is the smallest possible: one new file.

### Non-Goals

- No change to any existing file — including `hello_world.sh`, `test_hello_world.sh`, `README.md`, `serve.py` and the Python packages and tests.
- No new test file, CI workflow, documentation or README entry (the story allows only the one file).
- No arguments, options, environment variables or input handling.
- Nothing from the blocked story PLAY2-2; that is its own story.

## 3. Functional Requirements

- **FR1 — Location:** the script lives at `qa/qa-20261130-s3-hello.sh`, relative to the repository root. The `qa/` folder does not exist on `main` today and comes into being with this file.
- **FR2 — Output:** running `bash qa/qa-20261130-s3-hello.sh` writes exactly `hello s3` (lowercase, one space) followed by a single newline to standard output, and nothing to standard error.
- **FR3 — Exit status:** the run exits with status 0.
- **FR4 — No input:** the script reads no input; any arguments are ignored and the output is the same.
- **FR5 — Only Bash:** it needs nothing beyond Bash, like the existing `hello_world.sh`.
- **FR6 — One file:** the change adds this one file and modifies or removes no other repository file (the factory's own plan folder `stories/PLAY2-1/` aside — see Assumptions).

## 4. User Experience & Behavior

- **Flow:** from the repository root, the QA engineer runs `bash qa/qa-20261130-s3-hello.sh`; the terminal shows one line, `hello s3`, and the prompt returns with exit status 0 (`echo $?` prints `0`).
- **States:** none — the script has no state and the same output every run.
- **Edge cases:** extra arguments (for example `bash qa/qa-20261130-s3-hello.sh foo`) change nothing: still `hello s3`, exit 0.
- **Look and feel:** plain text, no colour, no prefix or suffix, no blank lines.

## 5. Acceptance Criteria

1. Running `bash qa/qa-20261130-s3-hello.sh` prints `hello s3` and exits 0.
2. Only this one file is added.

## 6. Dependencies & Constraints (product-level)

- **Blocks PLAY2-2** (linked in the ticket): PLAY2-2 depends on this story, so this story goes first. This story depends on nothing.
- **Repository rules:** the target repository `ophirgal/test-repo-for-halo` has no `CLAUDE.md`, `AGENTS.md`, `.factory/` folder or CI workflow on `main`, so no gate collides with the story. Its existing convention for a greeting script is `hello_world.sh` (Bash, `printf` one line, exit 0) with a separate test script — this story deliberately adds no test file, because criterion 2 allows only one file.
- **Merge:** a person reviews and merges the pull request; the factory does not merge.

## 7. Technical Design (deferred to STRUCTURE)

Nothing to design beyond the one file. The only constraints the product sets are FR1–FR6: the path, the exact output, exit 0, and no other file changed.

## 8. Open Questions (if any remain)

None blocking.

## 9. Assumptions

Decided in auto mode; each one is the conservative reading of the story:

- **Does "Only this one file is added" cover the factory's plan folder?** No. It covers product files: the pull request also carries `stories/PLAY2-1/` (this spec and the later design and plan documents), which the platform commits on every story. Outside that folder, the diff against `main` holds only `qa/qa-20261130-s3-hello.sh`.
- **Is there a trailing newline after `hello s3`?** Yes, exactly one, as `hello_world.sh` does; no other output.
- **Should the file be executable?** Yes, mode 755 like `hello_world.sh`; the criterion runs it with `bash`, so it passes either way.
- **What about arguments?** Ignored, same output and exit 0.
- **Where is it run from?** The repository root, as the criterion's relative path implies.
- **Language of this document:** English, because the story and its criteria are written in English and the criteria are copied word for word.
