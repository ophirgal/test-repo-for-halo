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

## Build chat: `--shout` anywhere, unknown options rejected, `--`
The developer's rulings in the story chat (a question card) change the plan's argument handling:
- `--shout` is recognised anywhere in the arguments, not only first. The plan had "first argument only", and `Maya --shout` printed `Hello, Maya!`.
- An unknown option (any argument that starts with `-` and has more after it, before `--`) prints `hello_world.sh: unknown option: <opt>` and the usage line to stderr, prints nothing on stdout, and exits 2. The plan had "no usage errors, always exit 0", and `--loud` printed `Hello, --loud!`.
- `--` ends option parsing: `-- -x` → `Hello, -x!`, and `-- --shout` greets `--shout`.
- Extra names are still ignored: `Maya Bob` → `Hello, Maya!`.
- My choice: a lone `-` is a name, not an option (`-` → `Hello, -!`), as is usual for Unix tools.

What changed:
- `hello_world.sh`: one loop over the arguments replaces the first-argument check. The header comment and usage are updated. The upper-casing is unchanged.
- `test_hello_world.sh`: a new `run_error_case` helper checks that stdout is empty, stderr is exact and the exit code is 2. New cases: `Maya --shout`, `Maya Bob`, `-- -x`, `--shout -- -x`, `-- --shout`, plus the error cases `--loud` and `Maya --loud`.
- `README.md`: the usage is now `[--shout] [--] [NAME]`, with the unknown-option behaviour and a `Maya --shout` example. The check count is now 46.

What I ran:
- `bash test_hello_world.sh` → `OK: 46 checks passed`.
- The same tests against the previous commit's script → 10 checks fail, so the new cases catch the old behaviour.
- By hand: every case above, plus `env -i /bin/bash --noprofile --norc hello_world.sh Maya --shout` → `HELLO, MAYA!` and `""` → `Hello, World!`. `bash -n` passes, and the executable bit is kept.
- Not verified: Bash 3.2 and `shellcheck` are still not available here.

## Review findings (round 2)
- **F-4a670a46 — no test for a lone `-` — fixed.** Added the case `bash hello_world.sh -` → `Hello, -!` (empty stderr, exit 0) to `test_hello_world.sh`, and updated the README count to 49. To check the test, I changed the option pattern from `-?*` to `-*`: the 3 checks for `-` then failed. `bash test_hello_world.sh` → `OK: 49 checks passed`.
- **F-5e51517e — unknown options now exit 2, and `--shout` works after the name, while plan.md and HALO-128 say otherwise — left open, intended.** The developer ruled this in the build chat through a question card: `--shout` anywhere, unknown option → error and exit 2, `--` supported, extra names ignored. The section "Build chat: `--shout` anywhere, unknown options rejected, `--`" above records it. plan.md is the approved plan, and editing it is not the build's to do. **For the script's argument rules, read this log, not plan.md.** The person merging should confirm the new exit-code contract: a caller that passes an option-like argument such as `-v` now gets exit code 2 instead of `Hello, World!` with exit code 0.
- **F-4c8f895e and F-e21de75f — left open,** for the reasons given in round 1 above: both follow the developer's planning rulings (a name is greeted; the command is `hello_world.sh`, not `hello`).

## Review findings (round 3)
The three findings still open (F-4c8f895e, F-e21de75f, F-5e51517e) are the same notes as in rounds 1 and 2. Each one records a behaviour the developer ruled on: a name is greeted; the command is `hello_world.sh`, not `hello`; `--shout` works anywhere, unknown options exit 2, and `--` ends the options. None is a defect the build can fix without overriding those rulings, so I changed no code. They are left for the person merging to confirm. The reasons are in the round 1 and round 2 sections above, and the argument rules are in the "Build chat" section, which supersedes plan.md. Re-ran `bash test_hello_world.sh` → `OK: 49 checks passed`.
