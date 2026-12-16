# Plan: QA-20261216-S2 add greeting file

## Context
The story asks for a new file `qa/qa-20261216-s2.txt` holding one greeting line. The attached `stories/b8503017/inputs/2ad35e0b-spec.txt` reads, in full:

> The greeting must be exactly "Hello from S2" (no other text on that line).

## Change
- Create `qa/qa-20261216-s2.txt`. The repo has no `qa/` folder yet, so this creates it too.
- Content: exactly 14 bytes, `Hello from S2` followed by a single trailing newline (`\n`), and nothing else. The developer asked for the trailing newline. The spec doesn't specify one, and the repo's `hello_world.txt` ends without one.
- No other files change.

## Repo rules
- A search of the whole checkout found no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` contains only HTML pages and `docs/plans/`. No repo conventions apply beyond matching the existing text file's style.

## Verification
- `printf 'Hello from S2\n' | cmp - qa/qa-20261216-s2.txt` exits 0. This is a byte-exact check, so it catches a missing newline, an extra one, or extra text.
- `git status` shows only the new file.
