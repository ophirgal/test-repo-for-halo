# Plan: Add farewell.txt

## Context
The story asks for a new file `farewell.txt` at the repository root holding one line: `Goodbye, world!`. No tests and no other changes.

## The change — `test-repo-for-halo-7ad879b52d`
- **Create** `farewell.txt` at the repo root. Its content is exactly `Goodbye, world!` followed by one trailing newline (a normal single-line text file).

## Decisions
- **Trailing newline:** add one, so it is a standard POSIX text line. (`hello_world.txt` has none, but the story says "line", and git flags a missing newline.)

## Tests
- None. The story says no tests.

## Left out
- No README mention, no script, no test like `test_hello_world.sh`.

## Verification
- `cat farewell.txt` prints `Goodbye, world!`; `wc -l farewell.txt` prints `1`.
