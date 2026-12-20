# Plan: e2e-v2 auto hello exclaim (779ffba5)

## Context
Story: when `EXCLAIM` is `1`, `hello_world.sh` prints `Hello, World!!!` (two extra `!`). Otherwise the output stays `Hello, World!`. The story runs in auto mode, so every decision is written here for the MR reviewer.

## Repo rules (checked in the checkout)
- The repo has no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` holds only HTML pages and `docs/plans/`.
- `hello_world.sh`'s header says "Needs nothing beyond Bash". `test_hello_world.sh`'s header says "Bash 3.2 compatible, no framework".
- `test_hello_world.sh` defines `CLEAN_BASH`. Its `run_case NAME COMMAND...` runs `( cd "$DIR" && "$@" )` and compares stdout with the file `$EXPECTED` (which holds `Hello, World!\n`). It also checks that stderr is empty and the exit code is 0.
- The README's Hello World section shows `# OK: 13 checks passed`.
- Nothing in `tests/` or `smoke_test.py` runs `hello_world.sh`. `smoke_test.py` refers only to `hello_world.txt`.

## Change (ophirgal/test-repo-for-halo)
1. **`hello_world.sh`**: replace only the `printf` line. The header comment stays as it is.
   ```bash
   greeting='Hello, World!'
   if [ "${EXCLAIM:-}" = "1" ]; then
     greeting="$greeting!!"
   fi
   printf '%s\n' "$greeting"
   ```
2. **`test_hello_world.sh`**:
   - Add `unset EXCLAIM` near the top, so the existing default cases don't depend on the caller's environment.
   - `run_case`'s signature and the existing calls stay unchanged. Make one edit inside it: the stdout check's message no longer hardcodes the text. It reads `$name: stdout matches expected`, because `$EXPECTED` now differs between cases.
   - After the existing cases, write `Hello, World!!!\n` into `$EXPECTED` and run `run_case "EXCLAIM=1 bash hello_world.sh" env EXCLAIM=1 bash "$SCRIPT"`. The command must go through `env`, because a bare `VAR=…` prefix does not work through `"$@"`.
   - Then write `Hello, World!\n` back into `$EXPECTED` and run two more cases the same way: `EXCLAIM=0` and `EXCLAIM=true`. Both must print the default greeting.
3. **`README.md`**: change only the count line, from `# OK: 13 checks passed` to `# OK: 22 checks passed` (13 + 3 cases × 3 checks). Use whatever number the test actually prints.

## Decisions
- **Only the exact string `1` turns it on.** This is the story's literal "set to 1". Any other value leaves the greeting unchanged, as does an unset variable. The tests sample `0` and `true` as values that are not `1`, and the existing cases cover the unset variable.
- **Reuse the existing Bash test script.** No new framework is added, and no pytest test.

## Tests / verification
- `bash test_hello_world.sh` prints `OK: 22 checks passed` and exits 0.
- Run by hand: `bash hello_world.sh` prints `Hello, World!`. `EXCLAIM=1 bash hello_world.sh` prints `Hello, World!!!`. `EXCLAIM=0 bash hello_world.sh` prints `Hello, World!`.
- `git diff --stat main...HEAD` lists only `hello_world.sh`, `test_hello_world.sh`, `README.md` and `stories/779ffba5/`.

## Left out / departures
- The story asks only for the script change. The plan also adds the three test cases above, and changes the README's count line because the new tests change the count. The README gets no usage example for `EXCLAIM`.
- `hello_world.txt`, `serve.py`, `docs/` and `smoke_test.py` stay unchanged.
