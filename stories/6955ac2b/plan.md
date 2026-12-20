# Plan — 6955ac2b: greeting `--shout` (upper-case greeting)

## Context

Story: "As a user I can pass `--shout` to the greeting command to print the greeting in upper case. Done when: `hello --shout Maya` prints `HELLO, MAYA!` and the default output is unchanged."

`main` has no `hello` command. Its only greeting is `hello_world.sh` (HALO-128), which always prints `Hello, World!` and ignores its arguments. The developer ruled:
- `--shout` goes on `hello_world.sh`.
- A name argument is greeted (`Hello, Maya!`).

Repo: `ophirgal/test-repo-for-halo` (target branch `main`). It has no CLAUDE.md, AGENTS.md or `.factory/`. The conventions are written in the files themselves:
- `hello_world.sh` says "Needs nothing beyond Bash".
- The README says "needs nothing beyond Bash".
- `test_hello_world.sh` says "Bash 3.2 compatible, no framework" and already runs a case under `env -i`, where PATH is empty.

## The change

### `hello_world.sh`
- Usage: `hello_world.sh [--shout] [NAME]`.
- `--shout` is recognised only as the first argument. When present, it is shifted off.
- The next argument is NAME. Any argument after it is ignored.
- The greeting is built with `${1:-World}`:
  - `Hello, NAME!` when a name is given.
  - `Hello, World!` with no arguments, so the default output does not change.
- With `--shout`, the whole greeting is upper-cased:
  - `--shout Maya` → `HELLO, MAYA!`
  - `--shout` alone → `HELLO, WORLD!`
- The upper-casing is pure Bash, to keep "nothing beyond Bash":
  - `${s^^}` is Bash 4+, so it is out.
  - `tr` is an external tool, and it fails under the test's `env -i` run.
  - Instead, the script loops over `a–z` and applies `${s//x/X}` for each letter. Only ASCII letters change.
- Print with `printf '%s\n'`. Always exit 0 with an empty stderr, as today.
- Update the header comment to the new usage.

### `test_hello_world.sh`
- Generalize `run_case` to take each case's expected stdout. Today every case compares against one fixed `$EXPECTED` file holding `Hello, World!\n`.
- Unchanged cases, still expecting `Hello, World!\n`:
  - no arguments
  - `env -i` clean Bash
  - `./hello_world.sh`
  - the executable-bit check
- The existing case `foo bar` now expects `Hello, foo!\n` (see Decisions).
- New cases:
  - `Maya` → `Hello, Maya!` (the developer's ruling)
  - `--shout Maya` → `HELLO, MAYA!` (the story's acceptance case)
  - `--shout` → `HELLO, WORLD!`
  - `--shout Maya` under `env -i` clean Bash → `HELLO, MAYA!`. This proves the shout path still needs nothing beyond Bash, as the existing `env -i` case does for the default path.

### `README.md`
In the "Hello World script" section:
- Replace "arguments are ignored" with the usage `[--shout] [NAME]`.
- Add the `Maya` and `--shout Maya` examples.
- Update the stated `OK: 13 checks passed` to the new total.

## Decisions
- **Extra arguments:** only the first argument after an optional `--shout` is the name. The rest are ignored, as all arguments are today. So `foo bar` greets `foo`. This is the plan's choice; the developer ruled only that a name is greeted.
- **`--shout` position:** first argument only, as the story writes it. `Maya --shout` prints `Hello, Maya!`.
- **No usage errors:** there is no `--help` and no error for unknown options. The script always exits 0, as today.

## Departures from the story
- The command is `hello_world.sh`, not `hello` (developer's ruling): `bash hello_world.sh --shout Maya` prints `HELLO, MAYA!`.
- The default output with no arguments is unchanged. Passing arguments now changes the output, because a name is greeted (developer's ruling). This changes the existing `foo bar` test case.

## Left out
- A `hello` alias or wrapper.
- Non-ASCII upper-casing.
- `--shout` after the name.
- The `NAME` environment variable from the unmerged branch `halo/feat/3ccaae7b-…`.
- `--help`.

## Verification
- `bash test_hello_world.sh` prints `OK: <n> checks passed` and exits 0.
- By hand: `bash hello_world.sh` → `Hello, World!`; `bash hello_world.sh Maya` → `Hello, Maya!`; `bash hello_world.sh --shout Maya` → `HELLO, MAYA!`.
