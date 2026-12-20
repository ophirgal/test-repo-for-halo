# Plan: OKB-23 — empty `hello.txt` at the repo root

## Context
Epic OKB-5: the PO asked for an empty file named `hello.txt` in the repo root, "nothing more" (PRD R1, R2; risk RK1). The repo has no `hello.txt` today; it does have `hello_world.txt` ("Hello World"), which must stay untouched.

## Change (ophirgal/test-repo-for-halo, branch `halo/feat/okb-23-20261220-175849`)
- Create `hello.txt` in the repo root, 0 bytes (no content, no trailing newline), e.g. `: > hello.txt`.
- Commit it alone, e.g. `OKB-23: add empty hello.txt`.
- No other repo file changes: `hello_world.txt`, `hello_world.sh`, `test_hello_world.sh`, `.gitignore`, docs and tests stay as they are. No tests or docs added (out of scope per the story).

## Repo rules
- No `CLAUDE.md`, `AGENTS.md` or `.factory/` in the checkout; `docs/` holds only HTML pages and `docs/plans/`. `.gitignore` holds only `kv.log` and `guestbook.jsonl`; `git check-ignore -v --no-index hello.txt` exits 1 (not ignored). If the build finds it ignored anyway (e.g. a global excludes file), stage with `git add -f hello.txt` — never edit `.gitignore` (R2).

## Verification
- `test -f hello.txt && test ! -s hello.txt` → file exists and is 0 bytes (`wc -c < hello.txt` prints `0`).
- `git diff --stat main...HEAD` lists only `hello.txt` (added, 0 lines) plus the platform's `stories/OKB-23/` plan folder.
- `git diff main...HEAD -- hello_world.txt` is empty (RK1).

## Departures
- None.
