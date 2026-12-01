# Plan — AUTOMT-1: Add CONTRIBUTING.md with three short guidelines

## Context
Contributors have no guidance on how to contribute to `ophirgal/test-repo-for-halo`. The story asks for a `CONTRIBUTING.md` at the repo root with a heading and exactly three short bullet guidelines. There is currently no `CONTRIBUTING.md`, and `README.md` does not mention contributing. No `AGENTS.md`, `CLAUDE.md` or `.factory/memory/` exists in the repo.

## Change (single new file)
Create `/CONTRIBUTING.md` (repo root, branch `halo/feat/automt-1-20261201-102936`) with exactly this content:

```markdown
# Contributing

- Open an issue first to discuss the change you want to make.
- Keep pull requests small and focused on a single change.
- Describe your changes clearly in the pull request description.
```

- One `#` heading, then exactly three `- ` bullets, one sentence each, with a trailing newline.
- Do not edit `README.md` or any other file (AC 3). Do not add a link from the README.
- The build adds nothing besides `CONTRIBUTING.md` and the build log `stories/AUTOMT-1/implementation-log.md`, which the build is required to keep.

## Open decision for the developer: AC 3 and the plan folder
This repository is also the factory's artifacts repo. The platform commits the story's plan folder (`stories/AUTOMT-1/`: plan.md, summary.md, approval record, implementation-log.md) to this same work branch. Those files land in the merge request and get merged.

Git history shows this. The SCRUM-126 merge (`f877387`) brought `stories/SCRUM-126/*` into `main` along with the code.

So the branch will change `CONTRIBUTING.md` plus `stories/AUTOMT-1/*`. Read literally, AC 3 ("No other files are changed") is not met. The build cannot remove these records: the platform writes and pushes them, and deleting them would break the factory's traceability.

Before approving, the developer must choose one:
1. **Accept the exception.** The `stories/AUTOMT-1/` plan folder is allowed alongside `CONTRIBUTING.md`, and no other file may change. This is the recommended option and matches how earlier stories shipped.
2. **Keep the records out of `main`.** Remove `stories/AUTOMT-1/` from the branch by hand before merging. This is the developer's action, not the build's.

## Commit
One commit on the work branch, e.g. `AUTOMT-1: add CONTRIBUTING.md with three contribution guidelines`. Don't push and don't open an MR. The platform does both.

## Verification
- `test -f CONTRIBUTING.md` succeeds (AC 1).
- `grep -c '^# ' CONTRIBUTING.md` → `1` and `grep -c '^- ' CONTRIBUTING.md` → `3` (AC 2).
- `git diff --name-only main...HEAD` with no exclusions (AC 3). The output must be exactly `CONTRIBUTING.md` plus files under `stories/AUTOMT-1/`. Report the full list in the implementation log and the MR summary so the reviewer sees every changed file. Any other path is a failure.
- Optional sanity check: `python -m pytest -q` and `./test_hello_world.sh` still pass. Nothing they cover is touched.
