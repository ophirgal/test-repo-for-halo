# 953f5a56 — Plan: time-of-day greeting in hello_world.sh

## Context

The story ("e2e-v2 ברכה לפי שעה") asks: "I want the script to greet according to the time of day." The planner put four questions to the developer in a card, and the developer picked an option for each:

1. **English.** The option listed `Good morning!` / `Good afternoon!` / `Good evening!` / `Good night!`.
2. **4 ranges.** The option listed morning 05–12, afternoon 12–17, evening 17–21, night 21–05.
3. **The time greeting replaces `Hello, World!`.**
4. **The test sets the hour through an environment variable.**

The script is `hello_world.sh` (HALO-128), and its test is `test_hello_world.sh`. The work lands in `ophirgal/test-repo-for-halo` on `halo/feat/953f5a56-20261219-230831`, cut from `main`.

## What is there today (checked in the checkout)

- The repo has no `CLAUDE.md`, `AGENTS.md` or `.factory/`.
- `hello_world.sh` is a single `printf '%s\n' 'Hello, World!'`, committed with mode `100755`.
- `test_hello_world.sh`:
  - Its header says "Bash 3.2 compatible, no framework".
  - `run_case` compares stdout with one fixed `$EXPECTED` file, then checks that stderr is empty and the exit code is 0.
  - It has 4 runs (plain, with arguments, `env -i`, `./`) and an executable-bit check, 13 checks in total.
- `README.md:3-17` documents the script ("needs nothing beyond Bash; arguments are ignored", `# Hello, World!`) and quotes `OK: 13 checks passed`.
- Nothing else runs the script:
  - `smoke_test.py` checks the HTML pages and `/hello_world.txt`. Its "Hello World" checks are on those pages, not on `hello_world.sh`.
  - Outside `stories/`, the only references to `hello_world.sh` are the script itself, its test and the README.
- The repo's existing environment variables are `GUESTBOOK_PATH` and `KV_PATH` (`README.md:53`, `:67`).

## Change: `ophirgal/test-repo-for-halo`

1. **`hello_world.sh`** (keep the shebang and mode `100755`; arguments are still ignored):
   - **Hour:**
     - When `GREETING_HOUR` is non-empty, the script uses it.
     - Otherwise it uses `date +%H`, the machine's local time.
     - Either value is converted with `$((10#$h))`, so that `08` and `09` are not read as octal.
   - **Mapping:**

     | Hour (`h`) | Greeting |
     | --- | --- |
     | 5 ≤ h < 12 | `Good morning!` |
     | 12 ≤ h < 17 | `Good afternoon!` |
     | 17 ≤ h < 21 | `Good evening!` |
     | anything else (21–23, 0–4) | `Good night!` |

   - **Output:** the greeting is printed with `printf '%s\n'`, and the script exits 0.
   - **Invalid value:** if `GREETING_HOUR` is not 1–2 digits with a value of 0–23, the script prints one line on stderr naming the variable and the value, and exits 2.
   - Update the header comment.
2. **`test_hello_world.sh`**:
   - **`run_case`** takes the expected stdout as a parameter instead of the fixed `$EXPECTED` file. Its three checks stay: stdout is byte-exact, stderr is empty, the exit code is 0.
   - **The 4 existing runs** keep their forms. Each run gets a fixed `GREETING_HOUR` (inside `env -i` for that case) and expects the matching greeting.
   - **New cases**, all through `GREETING_HOUR`, so nothing depends on the real clock:
     - The hours on each side of every boundary: `0`, `4`, `5`, `11`, `12`, `16`, `17`, `20`, `21`, `23`.
     - `09`, to guard against octal parsing.
     - `24`, which must give exit 2, an empty stdout and a non-empty stderr.
   - The test prints the new total in `OK: <n> checks passed`.
3. **`README.md`** (the "Hello World script" section):
   - Describe the 4 greetings and their hours, taken from the machine's local time.
   - Document `GREETING_HOUR` (0–23, overrides the clock).
   - Change "needs nothing beyond Bash" to "Bash and `date`".
   - Update the example output and the check count.

## Decisions (the planner's choices, for the developer to approve)

- **Boundaries:** each range includes its start hour and excludes its end hour. For example, 12:00 is afternoon. The chosen option gave the hours but not this rule.
- **Variable name:** `GREETING_HOUR`. It follows the repo's `UPPER_SNAKE` env vars (`GUESTBOOK_PATH`, `KV_PATH`) and names what it sets.
- **Empty `GREETING_HOUR`:** treated as not set (the usual `[ -n ]` test). There is no test case for it.
- **Invalid `GREETING_HOUR`:** exit 2 with one stderr line. The script has to do something with `24` or `abc`, and failing makes a typo visible. The alternative is silently using the clock, which would let a pinned test pass by chance.
- **Clock source:** `date +%H`, not Bash's `printf '%(%H)T'`. The `printf` form needs Bash 4.2, and the test file states Bash 3.2 compatibility. `date` is a POSIX utility. The tests always set `GREETING_HOUR`, so they never call `date`.

## Departures from the story and HALO-128

- **`Hello, World!` is no longer printed.** The developer chose this. It changes the HALO-128 output and its README example.
- **The invalid-value error (exit 2) is an addition.** It is not in the story or in the developer's answers. Its reason is above.
- **The script now needs `date`** as well as Bash. HALO-128 said it needs "nothing beyond Bash". The README wording changes to match.

## Left out

- **Testing the real-clock path.** The developer chose to pin the hour in the test. The clock path is checked by hand (see Verification).
- **Not offered:** Hebrew or other languages, configurable ranges, and any time zone other than the machine's.
- **Not changed:** `hello_world.txt`, `serve.py`, `docs/` and `smoke_test.py`.

## Verification

- `bash test_hello_world.sh` prints `OK: <n> checks passed` and exits 0.
- By hand:
  - `bash hello_world.sh` prints the greeting for the current local hour.
  - `GREETING_HOUR=7 bash hello_world.sh` prints `Good morning!`.
  - `GREETING_HOUR=24 bash hello_world.sh; echo $?` prints an error on stderr, then `2`.
- `git ls-files -s hello_world.sh` still shows `100755`.
- The code change touches only `hello_world.sh`, `test_hello_world.sh` and `README.md`.
