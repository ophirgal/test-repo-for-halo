# Plan: Add greeting.txt

## Context
The story asks for a new file `greeting.txt` at the repo root holding one line: `Good morning, world!`.

## The change
**Repo `test-repo-for-halo-7ad879b52d`**
- Create `greeting.txt` at the root. Its content is exactly `Good morning, world!` followed by one newline. Nothing else in it.

## Decisions
- End the file with a single trailing newline, the usual POSIX line ending. `hello_world.txt` has no trailing newline, but a "single line" is normally newline-terminated.

## Tests
- None, as the story says. Check by hand: `cat greeting.txt` prints `Good morning, world!`.

## Left out
- No tests, README changes or other files.
