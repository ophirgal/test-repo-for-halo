# Implementation log — 6955ac2b: greeting `--shout`

## What changed
- `hello_world.sh`: usage is now `hello_world.sh [--shout] [NAME]`. `--shout` is recognised only as the first argument and shifted off; the next argument is the name (`${1:-World}`), any later argument is ignored. With `--shout` the whole greeting is upper-cased in pure Bash: a loop over two parallel alphabets (`abc…z` / `ABC…Z`) applies `${greeting//<lower>/<upper>}` per letter — no `${s^^}` (Bash 4+) and no `tr` (external, absent under `env -i`). Only ASCII letters change. Always exits 0 with empty stderr, as before. Header comment updated.
- `test_hello_world.sh`: `run_case` now takes each case's expected stdout (the fixed `$EXPECTED` file is gone). `foo bar` now expects `Hello, foo!`. New cases: `Maya` → `Hello, Maya!`, `--shout Maya` → `HELLO, MAYA!`, `--shout` → `HELLO, WORLD!`, and `--shout Maya` under `env -i` clean Bash → `HELLO, MAYA!`.
- `README.md`: "arguments are ignored" replaced by the `[--shout] [NAME]` usage, the `Maya` and `--shout Maya` examples added, check count 13 → 25.

## Departures
None from the plan. As the plan records, the story's `hello` command is `hello_world.sh` (developer's ruling), and passing a name now changes the output (`foo bar` greets `foo`); the no-argument output is unchanged.

## What I ran
- `bash test_hello_world.sh` → `OK: 25 checks passed`, exit 0 (GNU bash 5.1.8).
- The new test against `main`'s `hello_world.sh` → 5 checks fail (the name and `--shout` cases), so the new cases do catch the old behaviour.
- By hand: `bash hello_world.sh` → `Hello, World!`; `Maya` → `Hello, Maya!`; `--shout Maya` → `HELLO, MAYA!`; `--shout` → `HELLO, WORLD!`; `Maya --shout` → `Hello, Maya!`; `--shout 'Maya & co'` → `HELLO, MAYA & CO!`; `--shout 'a*b?[c]é'` → `HELLO, A*B?[C]é!` (glob characters kept, non-ASCII unchanged); `env -i /bin/bash --noprofile --norc hello_world.sh --shout Maya` → `HELLO, MAYA!`.
- `bash -n` on both scripts: OK. Executable bit on `hello_world.sh` kept.

## Not verified
- Bash 3.2 itself is not installed here; the script uses only 3.2-era features (`${s:i:1}`, `${s//p/r}`, `[ ]`, `$(( ))`), but it was run only on Bash 5.1.
- `shellcheck` is not installed here, so no lint run.

## Review findings (round 1) — left open, for the person merging
Both findings are notes on what the developer ruled during planning. They are not defects in the build, and changing the code would override the approved plan, so they are left for the merger to confirm.
- **F-4c8f895e — a name now changes the output (reverses HALO-128 FR3/AC2, "arguments ignored").** This is intended. The developer ruled that a name argument is greeted (`Hello, Maya!`). plan.md records it under "Departures from the story", together with the changed `foo bar` case. A run with no arguments still prints `Hello, World!`, which `test_hello_world.sh` checks. Any caller that passes arguments now gets `Hello, <first arg>!`. Please confirm the HALO-128 contract is meant to change. If it is not, the fix is to greet NAME only when `--shout` is given, or not at all. That would need a new ruling, so I did not make it here.
- **F-e21de75f — no `hello` command; the acceptance line works as `bash hello_world.sh --shout Maya`.** This is intended. The developer ruled that `--shout` goes on `hello_world.sh`, and plan.md lists the `hello` alias or wrapper under "Left out". The story's acceptance output `HELLO, MAYA!` is produced by `bash hello_world.sh --shout Maya`, which `test_hello_world.sh` covers. Adding a `hello` command would go beyond the approved scope.

No code changed in this round. Re-ran `bash test_hello_world.sh` → `OK: 25 checks passed`.
