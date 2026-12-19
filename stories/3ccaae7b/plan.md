# Plan: e2e-v2 auto greeting name (story 3ccaae7b)

## Context
Today `hello_world.sh` always prints `Hello, World!`. The story adds an optional `NAME`
environment variable: the script prints `Hello, NAME!` when `NAME` is set and
`Hello, World!` otherwise. The story is done when the tests cover both cases.

- Repository: `ophirgal/test-repo-for-halo`, branch `halo/feat/3ccaae7b-20261219-231209`,
  target `main`.
- Conventions: the repository has no CLAUDE.md, AGENTS.md or `.factory/` (checked with
  `ls -a`). The conventions therefore come from the existing script and its test, added by
  HALO-128: plain Bash, Bash 3.2 compatible, no test framework.

## Change (one repository: test-repo-for-halo)

1. **`hello_world.sh`**
   - Replace the fixed `printf 'Hello, World!\n'` with
     `printf 'Hello, %s!\n' "${NAME-World}"`.
   - Update the header comment: arguments are still ignored, and the optional `NAME`
     environment variable sets who is greeted.
   - The exit code stays 0 and stderr stays empty.
2. **`test_hello_world.sh`**
   - Add `unset NAME` near the top. Then a `NAME` exported in the developer's shell cannot
     break the existing World cases. This is plain Bash, with no dependency on `env -u`.
   - Change `run_case` to take the expected stdout as its second argument
     (`run_case NAME EXPECTED COMMAND...`). It writes that text to `$TMP/expected` before
     comparing, and the check label shows that text.
   - Keep the existing four World cases and the executable-bit check unchanged, apart from
     passing `'Hello, World!'`. The `env -i` case already runs with an empty environment
     (`env -i "$CLEAN_BASH" --noprofile --norc`).
   - Add one set case: `NAME=Alice bash "$SCRIPT"` must print `Hello, Alice!`, with empty
     stderr and exit 0. `run_case` runs its command as `"$@"`, so pass the variable as
     `env NAME=Alice bash "$SCRIPT"`. That is POSIX `env`, with no options. The case adds
     3 checks.
   - Update the header comment to mention the NAME case.
3. **`README.md`**
   - Change only the line `# OK: 13 checks passed` in the "Hello World script" section to
     the count the new test prints. That should be 16; use what the test actually prints.

## Decisions
- **Set means set, as the story says.** `${NAME-World}`: an unset `NAME` gives
  `Hello, World!`. A `NAME` that is set, even to an empty value, is printed as given, so
  `NAME=` gives `Hello, !`. This is the literal reading of "when it is set". The empty
  case is neither tested nor documented. Changing it later is a one-character edit
  (`-` to `:-`).
- **The name is printed literally** through `%s`, never used as a format string.
- **`NAME` is the only input.** Command-line arguments are still ignored, as HALO-128
  set.

## Tests / verification
- `bash test_hello_world.sh` prints `OK: 16 checks passed` and exits 0.
- `NAME=Bob bash test_hello_world.sh` also passes, which shows that `unset NAME` isolates
  the World cases.
- Manual: `bash hello_world.sh` prints `Hello, World!`, and `NAME=Alice bash hello_world.sh`
  prints `Hello, Alice!`.
- Not run: `smoke_test.py`. It tests the HTTP page `/hello_world.txt` (KAN-8), not the
  script, and that file does not change.

## Left out
- Extra test cases beyond one set case and the existing unset cases: names with spaces,
  format characters, an empty `NAME`. The story asks only for both cases.
- README usage text for `NAME`. The story asks for the script and its tests; only the
  stale check count is fixed.
- `hello_world.txt`, `docs/*.html` and `serve.py`: static greetings, not the script.
- CI wiring: the repository has no CI configuration (no `.github/` or other CI files),
  and the test is run by hand.

## Departures from the story
- None. The only file outside the story's code is the build's implementation log,
  `stories/3ccaae7b/implementation-log.md`. That is the platform's plan folder for this
  story, where every story in this repo keeps its documents (`stories/HALO-128/` and
  others). It is not part of the code change.
