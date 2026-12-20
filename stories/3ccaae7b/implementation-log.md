# Implementation log: e2e-v2 auto greeting name (story 3ccaae7b)

## What changed
- `hello_world.sh`: prints `Hello, %s!` with `"${NAME-World}"`, so `NAME` set gives
  `Hello, NAME!` and `NAME` unset gives `Hello, World!`. The name goes through `%s`, never
  used as a format string. Arguments are still ignored; exit code 0, stderr empty. Header
  comment documents `NAME`.
- `test_hello_world.sh`: `unset NAME` at the top so a caller's exported `NAME` cannot
  affect the World cases; `run_case NAME EXPECTED COMMAND...` now takes the expected
  stdout; the four existing World cases and the executable-bit check are unchanged apart
  from passing `'Hello, World!'`; new case `env NAME=Alice bash hello_world.sh` expects
  `Hello, Alice!` (3 checks).
- `README.md`: the test's documented output changed from `OK: 13 checks passed` to
  `OK: 16 checks passed`.

No departures from the plan.

## What I ran
- `bash test_hello_world.sh` → `OK: 16 checks passed`, exit 0.
- `NAME=Bob bash test_hello_world.sh` → `OK: 16 checks passed`, exit 0 (the `unset NAME`
  isolates the World cases).
- Against the old `hello_world.sh` (from `HEAD`), the new test fails exactly one check:
  `NAME=Alice ...: stdout is exactly 'Hello, Alice!\n'` — the new case really tests the
  change.
- Manual: `bash hello_world.sh` → `Hello, World!`; `NAME=Alice bash hello_world.sh` →
  `Hello, Alice!`; `NAME='%s x' ./hello_world.sh` → `Hello, %s x!` (printed literally).
- `bash -n` on both scripts: OK. The executable bit on `hello_world.sh` is kept.

## Not verified
- `shellcheck` is not installed here, so the scripts were not linted.
- Not tested on Bash 3.2 itself; the change uses only `${VAR-default}`, `shift 2` and
  `printf`, which Bash 3.2 has.
- An empty `NAME` (`NAME=`) prints `Hello, !` by design (plan: "set means set"); it is
  neither tested nor documented.
- `smoke_test.py` not run: it covers the HTTP page `/hello_world.txt`, which is unchanged.

## Review round 1
- Finding F-0838f623 (note: hosts such as WSL already export `NAME`, so plain
  `bash hello_world.sh` can greet the hostname, and the README did not mention `NAME`):
  fixed in the README. The "Hello World script" section now shows
  `NAME=Alice bash hello_world.sh` → `Hello, Alice!`, says `NAME` sets who is greeted,
  warns that some environments export it already, and gives
  `env -u NAME bash hello_world.sh` for `Hello, World!`. This departs from the plan,
  which left README usage text out; it is documentation only, and the script's behaviour
  is unchanged (the story asks for exactly this `NAME` variable).
- Ran: `NAME=Alice bash hello_world.sh` → `Hello, Alice!`;
  `NAME=HOST env -u NAME bash hello_world.sh` → `Hello, World!`;
  `bash test_hello_world.sh` → `OK: 16 checks passed`.

## Review round 2
- Finding F-39bbec6c: the README `NAME` usage text added in round 1 (f90dbb0) goes
  beyond the approved plan, which lists "README usage text for NAME" under "Left out".
  Fixed by a revert commit, so the plan holds. The README change is again only the check
  count (`OK: 16 checks passed`).
- That puts F-0838f623 back as a note for the person merging, which needs no code change:
  where the host already exports `NAME` (WSL sets it to the hostname), plain
  `bash hello_world.sh` greets that value rather than `World`. This is the behaviour the
  story asks for, and the README does not mention `NAME`. The test is unaffected
  (`unset NAME`). If wanted, a follow-up can document `NAME` in the README.
- Ran: `bash test_hello_world.sh` → `OK: 16 checks passed`.

## Review round 3
- Finding F-57edb640 (note: the README never mentions `NAME`, so on a host that already
  exports it, such as WSL, the documented `bash hello_world.sh` prints
  `Hello, <hostname>!`): left open on purpose, for the person merging. Adding `NAME`
  usage text to the README was tried in round 1 (f90dbb0) and reverted in round 2
  (finding F-39bbec6c), because the approved plan lists "README usage text for NAME"
  under "Left out". Re-adding it would break the plan again. Whether to document `NAME`
  is the plan owner's call: a follow-up, or a plan change, can add it.
- Also from the story chat: an empty `NAME` (`NAME=`) prints `Hello, !` with exit 0
  (checked with `NAME= bash hello_world.sh`), as the plan decided (`${NAME-World}`).
- No code change this round. `bash test_hello_world.sh` → `OK: 16 checks passed`.
