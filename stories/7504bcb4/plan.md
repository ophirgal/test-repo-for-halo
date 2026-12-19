# 7504bcb4 — Plan: save greetings from the Hello World CLI

## Context

The story ("e2e-v2 save greetings") reads in full: "Let users save greetings somewhere so they are kept." The developer settled the open points in chat:

1. **Custom greeting in the CLI.** The developer picked this option from the planner's questions card. The card described it as "hello_world.sh takes a greeting, saves it to a file and prints it on later runs."
2. **A local file whose path is set by an env var.**
3. **All greetings are kept, as a list.**

Together these mean `hello_world.sh` can save a greeting, and a later plain run prints every saved greeting.

The work lands in `ophirgal/test-repo-for-halo` on `halo/feat/7504bcb4-20261219-225132`, cut from `main`.

## Research findings (checked in the checkout)

- The repo has no `CLAUDE.md`, `AGENTS.md` or `.factory/`. `docs/` holds only HTML pages and `docs/plans/`.
- `hello_world.sh` (HALO-128) is one line, `printf '%s\n' 'Hello, World!'`, and it is committed as mode `100755`. The README documents it as "needs nothing beyond Bash; arguments are ignored" (`README.md:5`).
- `test_hello_world.sh`:
  - Its header says "Bash 3.2 compatible, no framework".
  - It runs the script from the repo root (`cd "$DIR"`) and asserts the exact stdout `Hello, World!\n`, an empty stderr and exit 0.
  - Its cases are `bash hello_world.sh`, `bash hello_world.sh foo bar`, `env -i "$CLEAN_BASH" --noprofile --norc hello_world.sh` and `./hello_world.sh`.
  - Running it today prints `OK: 13 checks passed`, which the README quotes at `README.md:16`.
- **Env-var file convention:** the README documents `GUESTBOOK_PATH` (default `./guestbook.jsonl`) and `KV_PATH` (default `./kv.log`). Both defaults are relative to the start directory and both are listed in `.gitignore`. Reading the guestbook never creates its file, and neither feature creates a missing directory.
- `smoke_test.py` refers only to `/hello_world.txt` (line 25), never to the shell script.
- `.gitignore` holds `kv.log` and `guestbook.jsonl`.
- `tests/` holds 14 Python test modules (`tests/test_*.py`). The README's gate for them is `python -m unittest discover -s tests`.

## Design (CLI contract)

| Command | stdout | exit |
| --- | --- | --- |
| `hello_world.sh save <text…>` | nothing; appends the greeting as one line to the file | 0 |
| `hello_world.sh save` with no non-space text | nothing; one usage line on stderr; the file is not touched | 2 |
| `hello_world.sh clear` (any further arguments ignored) | nothing; empties the file (truncates it to 0 bytes, keeps it); if the file is missing, does nothing and does not create it | 0 |
| `hello_world.sh` (any other arguments, or none), when the file holds greetings | every saved greeting, one per line, oldest first | 0 |
| `hello_world.sh` (any other arguments, or none), when the file is missing or empty | `Hello, World!` (as today) | 0 |

- **Greeting text:** the arguments after `save`, joined with single spaces. CR and LF become a space so that each greeting stays on one line. Nothing else changes: no trimming, and Unicode, `%`, `\` and a leading `-` are all kept as written. Output always uses `printf '%s\n'`, never `echo`.
- **File:** `GREETINGS_PATH`. The default is `./greetings.txt`, matching the `GUESTBOOK_PATH`/`KV_PATH` convention above, and `greetings.txt` goes into `.gitignore`. The file is plain UTF-8 with one greeting per line, and `save` appends to it (`>>`).
  - A plain run never creates the file.
  - Neither command creates a missing directory. A failed write or read surfaces Bash's own redirect error, and the script exits 1. There are no custom messages for these cases.
- **Reading:** `while IFS= read -r line || [ -n "$line" ]`. This stays Bash-only and keeps a last line that has no newline (for example after a hand edit).
- **Bash 3.2 compatible**, like the existing test: no `mapfile` and no associative arrays.

## Changes

1. **`hello_world.sh`** (keep mode `100755` and the shebang): a `save` branch, a `clear` branch (`[ -e "$path" ] && : > "$path"`, so a missing file stays missing) and a read-then-print default branch, implementing the contract above. Update the header comment.
2. **`test_hello_world.sh`**:
   - **Existing cases:** all four runs and all 13 checks keep their exact expectations (`Hello, World!\n`, empty stderr, exit 0, executable bit). With no `greetings.txt` in the repo root they would pass with no change at all.
     - The one change to them: every existing case runs with `GREETINGS_PATH` pointing at a missing file under `$TMP`. For the `env -i` case, the variable is passed inside `env -i`.
     - Why: the test runs from the repo root, so a `greetings.txt` saved there while trying the feature would make those checks fail.
   - Add these cases, each with its own file under `$TMP`:
     - `save A` then `save B`, then a plain run prints `A\nB\n`. This shows that saving appends, keeps the order and honours `GREETINGS_PATH`.
     - `save A`, `clear`, then a plain run prints `Hello, World!`, exits 0 and leaves the file at 0 bytes. A later `save B` then shows only `B`.
     - `clear` with no file exits 0, prints nothing and creates no file.
     - `save` with no text exits 2 and creates no file.
     - A plain run with no file prints `Hello, World!` and creates no file.
     - `save '%s -n שלום'` comes back byte-exact on a plain run. This guards the `printf '%s'`/no-`echo` rule.
3. **`.gitignore`**: add `greetings.txt`.
4. **`README.md`**:
   - Replace "arguments are ignored" with the `save` and `clear` usage and the plain-run behaviour.
   - Document `GREETINGS_PATH`, its default and the newline rule. Say that `clear` removes every greeting with no confirmation and no undo, and that a single greeting is deleted by editing the file.
   - Update the sample test output to the new check count.

## Departures from the story and the existing contract

- **`save` and `clear` are no longer ignored arguments.** HALO-128 said arguments are ignored. Every other argument still is.
- **`clear` was added at the developer's request.** The story didn't ask for it. It runs with no confirmation prompt, which keeps the script non-interactive like the rest of it.
- **The plain run changes:** once any greeting is saved, it prints the saved list instead of `Hello, World!`. This follows the option the developer chose.
- **Names chosen here,** because the story names none: `save`, `GREETINGS_PATH` and `greetings.txt`.

## Left out

- `serve.py`, `/guestbook`, `/kv/` and `smoke_test.py` are not changed.
- No command to delete a single greeting, length cap, timestamps, de-duplication or save confirmation.

## Verification

- `bash test_hello_world.sh` prints `OK: <n> checks passed` and exits 0.
- Regression: `python3 smoke_test.py` and `python -m unittest discover -s tests` still pass.
- `git ls-files -s hello_world.sh` still shows `100755`.
- `git status` shows only the four files above plus the plan folder.
