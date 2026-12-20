# Plan: test will be archived (f81990c8): add a QA marker file

## Context
The story has only a title, "test will be archived", and no description. When asked, the developer chose **trivial QA marker file**: a throwaway story to exercise the factory flow by adding one small file under `qa/`. It follows the earlier QA story b8503017, which added `qa/qa-20261216-s2.txt`.

## Change (ophirgal/test-repo-for-halo)
- Create `qa/qa-f81990c8.txt` with exactly one line, `QA marker for story f81990c8`, followed by a single trailing newline (`\n`).
- No other repo file changes.

## Decisions
- **File name: `qa/qa-f81990c8.txt`.** The earlier file's name, `qa-20261216-s2`, comes from that story's tracker key, QA-20261216-S2. This story is on Halo's built-in tracker and has no key: its whole ticket is the title. So the story id is the only identifier that ties the file back to this story. The `qa-<id>.txt` form keeps the earlier file's `qa-` prefix and `.txt` extension.
- **Content: one plain-text line ending in `\n`.** The existing `qa/qa-20261216-s2.txt` was checked byte by byte. It is plain text only: two lines, `Hello from S2\n` and `Bye from S2\n`, with no header and no date line, and it ends in a newline. The new file follows the same form.

## Repo rules
- A search of the whole checkout found no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` holds only HTML pages and `docs/plans/`. No conventions apply beyond the form of the existing `qa/` file.

## Tests / verification
- `printf 'QA marker for story f81990c8\n' | cmp - qa/qa-f81990c8.txt` exits 0. This is a byte-exact check.
- `git diff --stat main...HEAD` shows `qa/qa-f81990c8.txt` and the story's plan folder `stories/f81990c8/`, and nothing else. The platform writes `plan.md` and `implementation-log.md` there on every story; the earlier stories under `stories/` show the same. The build writes nothing under `docs/plans/`.
- No automated tests are added. The marker file has no behaviour to test.

## Left out / departures
- Nothing is archived, moved or deleted. The title could be read as "archive a test", but the developer chose a marker file instead.
