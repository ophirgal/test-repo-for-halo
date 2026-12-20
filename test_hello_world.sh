#!/usr/bin/env bash
# HALO-128, 6955ac2b: automated test for hello_world.sh. Bash 3.2 compatible, no framework.
# Usage: bash test_hello_world.sh
# Exits 0 with "OK: <n> checks passed", or 1 naming every failing check.

DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SCRIPT="$DIR/hello_world.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/test_hello_world.XXXXXX") || {
  echo "FAIL: could not create a temp directory"; exit 1; }
trap 'rm -rf "$TMP"' EXIT

# Bash for the empty-environment case: the system /bin/bash when present.
if [ -x /bin/bash ]; then CLEAN_BASH=/bin/bash; else CLEAN_BASH=$BASH; fi

passed=0
failed=0
failures=""

check() { # check NAME CONDITION-RESULT(0 = pass)
  if [ "$2" -eq 0 ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    failures="$failures  FAIL: $1
"
  fi
}

# run_case NAME EXPECTED COMMAND...: run the command, then check that stdout is
# exactly EXPECTED plus a newline, that stderr is empty and that it exits 0.
run_case() {
  name=$1; expected=$2; shift 2
  printf '%s\n' "$expected" > "$TMP/expected"
  ( cd "$DIR" && "$@" ) > "$TMP/out" 2> "$TMP/err"
  code=$?
  cmp -s "$TMP/expected" "$TMP/out"; check "$name: stdout is exactly '$expected\\n'" $?
  [ ! -s "$TMP/err" ]; check "$name: stderr is empty" $?
  [ "$code" -eq 0 ]; check "$name: exit code is 0 (got $code)" $?
}

# run_error_case NAME OPTION COMMAND...: run the command, then check that stdout
# is empty, that stderr names the unknown OPTION and the usage, and that it exits 2.
run_error_case() {
  name=$1; option=$2; shift 2
  printf 'hello_world.sh: unknown option: %s\nusage: hello_world.sh [--shout] [--] [NAME]\n' \
    "$option" > "$TMP/expected"
  ( cd "$DIR" && "$@" ) > "$TMP/out" 2> "$TMP/err"
  code=$?
  [ ! -s "$TMP/out" ]; check "$name: stdout is empty" $?
  cmp -s "$TMP/expected" "$TMP/err"; check "$name: stderr names $option and the usage" $?
  [ "$code" -eq 2 ]; check "$name: exit code is 2 (got $code)" $?
}

run_case "bash hello_world.sh" 'Hello, World!' bash "$SCRIPT"
run_case "bash hello_world.sh foo bar" 'Hello, foo!' bash "$SCRIPT" foo bar
run_case "env -i $CLEAN_BASH --noprofile --norc hello_world.sh" 'Hello, World!' \
  env -i "$CLEAN_BASH" --noprofile --norc "$SCRIPT"
[ -x "$SCRIPT" ]; check "hello_world.sh has the executable bit" $?
run_case "./hello_world.sh" 'Hello, World!' ./hello_world.sh
# 6955ac2b: a name is greeted, and --shout upper-cases the greeting.
run_case "bash hello_world.sh Maya" 'Hello, Maya!' bash "$SCRIPT" Maya
run_case "bash hello_world.sh --shout Maya" 'HELLO, MAYA!' bash "$SCRIPT" --shout Maya
run_case "bash hello_world.sh --shout" 'HELLO, WORLD!' bash "$SCRIPT" --shout
run_case "env -i $CLEAN_BASH --noprofile --norc hello_world.sh --shout Maya" 'HELLO, MAYA!' \
  env -i "$CLEAN_BASH" --noprofile --norc "$SCRIPT" --shout Maya
# --shout anywhere, unknown options rejected, -- ends options, later names ignored.
run_case "bash hello_world.sh Maya --shout" 'HELLO, MAYA!' bash "$SCRIPT" Maya --shout
run_case "bash hello_world.sh Maya Bob" 'Hello, Maya!' bash "$SCRIPT" Maya Bob
run_case "bash hello_world.sh -- -x" 'Hello, -x!' bash "$SCRIPT" -- -x
run_case "bash hello_world.sh --shout -- -x" 'HELLO, -X!' bash "$SCRIPT" --shout -- -x
run_case "bash hello_world.sh -- --shout" 'Hello, --shout!' bash "$SCRIPT" -- --shout
run_case "bash hello_world.sh -" 'Hello, -!' bash "$SCRIPT" -
run_error_case "bash hello_world.sh --loud" --loud bash "$SCRIPT" --loud
run_error_case "bash hello_world.sh Maya --loud" --loud bash "$SCRIPT" Maya --loud

if [ "$failed" -eq 0 ]; then
  echo "OK: $passed checks passed"
  exit 0
fi
printf '%s' "$failures"
echo "$failed check(s) failed, $passed passed"
exit 1
