# Plan: QA-20261216-S2 add greeting file

## Context
The story asks for a new file `qa/qa-20261216-s2.txt` holding one greeting line. The attached `stories/b8503017/inputs/2ad35e0b-spec.txt` reads, in full:

> The greeting must be exactly "Hello from S2" (no other text on that line).

## Change
- Create `qa/qa-20261216-s2.txt`. The repo has no `qa/` folder yet, so this creates it too.
- Content: exactly the 13 bytes `Hello from S2`, with no trailing newline. That is the spec text and nothing else, and it matches the repo's existing `hello_world.txt`, which also ends without a newline.
- No other files change.

## Repo rules
- A search of the whole checkout found no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` contains only HTML pages and `docs/plans/`. No repo conventions apply beyond matching the existing text file's style.

## Verification
- `printf 'Hello from S2' | cmp - qa/qa-20261216-s2.txt` exits 0. This is a byte-exact check, so it catches an extra newline or extra text.
- `git status` shows only the new file.
