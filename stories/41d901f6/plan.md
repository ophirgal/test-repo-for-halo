# Plan: QA-20261216-S6a — add s6 file

## Context
The story asks for a new file `qa/qa-20261216-s6.txt` in `ophirgal/test-repo-for-halo` with the single line `S6`. The `qa/` folder doesn't exist yet. The repo has no CLAUDE.md, AGENTS.md, CONTRIBUTING or `.factory/`, and `docs/` holds only HTML pages and an empty `plans/` placeholder. So there are no repo rules on commit messages or file format.

**Departure from the story (developer's request):** the developer asked for a comment line `# QA S6 file` above `S6`, so the file has two lines, not the story's "single line".

## Change
- Create `qa/qa-20261216-s6.txt` with exactly these two lines, each ending in a newline (`printf '# QA S6 file\nS6\n'`):
  ```
  # QA S6 file
  S6
  ```
- Commit it on the branch the checkout is on (`halo/feat/41d901f6-20261216-095322`, the story's work branch), citing the story title (`QA-20261216-S6a`) in the message. Don't push: the platform does that.
- Change nothing else.

## Verification
- `cat qa/qa-20261216-s6.txt` prints `# QA S6 file` then `S6`. `wc -l` returns 2.
- `git show --stat HEAD` lists only the new file.
