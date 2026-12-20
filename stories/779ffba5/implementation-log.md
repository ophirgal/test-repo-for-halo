# Implementation log: e2e-v2 auto hello exclaim (779ffba5)

## What changed
- `hello_world.sh`: when `EXCLAIM` is exactly `1`, the greeting is `Hello, World!!!`; otherwise (unset, `0`, `true`, empty, …) it stays `Hello, World!`. Header comment unchanged.
- `test_hello_world.sh`: `unset EXCLAIM` at the top so the default cases ignore the caller's environment; the stdout check's message now reads `<name>: stdout matches expected` (the expected text now varies per case); three new cases: `EXCLAIM=1` → `Hello, World!!!`, `EXCLAIM=0` and `EXCLAIM=true` → `Hello, World!`. Each runs through `env` and checks stdout, empty stderr and exit 0.
- `README.md`: test count line `13` → `22`.

Built as the plan says; no departures.

## What I ran
- `bash test_hello_world.sh` → `OK: 22 checks passed`, exit 0. Also with `EXCLAIM=1` exported in the caller's shell → still `OK: 22 checks passed` (the `unset` works).
- By hand: `bash hello_world.sh` → `Hello, World!`; `EXCLAIM=1 ./hello_world.sh` → `Hello, World!!!`; `EXCLAIM=0` and `EXCLAIM=` → `Hello, World!`.
- Mutation check: with the `!!` removed from the script, the suite fails exactly one check (`EXCLAIM=1 bash hello_world.sh: stdout matches expected`), then the script was restored.

## Not verified
- `shellcheck` is not installed here, so no lint was run on the two shell scripts.
- Not run under an actual Bash 3.2; the new code uses only `[ ]`, `${VAR:-}` and `printf`, which 3.2 supports.
