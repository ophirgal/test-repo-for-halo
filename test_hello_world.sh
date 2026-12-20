#!/usr/bin/env bash
# HALO-128: automated test for hello_world.sh. Bash 3.2 compatible, no framework.
# Covers both greetings: "Hello, World!" with NAME unset, "Hello, NAME!" with NAME set.
# Usage: bash test_hello_world.sh
# Exits 0 with "OK: <n> checks passed", or 1 naming every failing check.

DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SCRIPT="$DIR/hello_world.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/test_hello_world.XXXXXX") || {
  echo "FAIL: could not create a temp directory"; exit 1; }
trap 'rm -rf "$TMP"' EXIT

# A NAME exported in the caller's shell must not leak into the unset-NAME cases.
unset NAME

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
# exactly EXPECTED plus a newline, that stderr is empty and that the exit code is 0.
run_case() {
  name=$1; expected=$2; shift 2
  printf '%s\n' "$expected" > "$TMP/expected"
  ( cd "$DIR" && "$@" ) > "$TMP/out" 2> "$TMP/err"
  code=$?
  cmp -s "$TMP/expected" "$TMP/out"; check "$name: stdout is exactly '$expected\\n'" $?
  [ ! -s "$TMP/err" ]; check "$name: stderr is empty" $?
  [ "$code" -eq 0 ]; check "$name: exit code is 0 (got $code)" $?
}

run_case "bash hello_world.sh" 'Hello, World!' bash "$SCRIPT"
run_case "bash hello_world.sh foo bar" 'Hello, World!' bash "$SCRIPT" foo bar
run_case "env -i $CLEAN_BASH --noprofile --norc hello_world.sh" 'Hello, World!' \
  env -i "$CLEAN_BASH" --noprofile --norc "$SCRIPT"
[ -x "$SCRIPT" ]; check "hello_world.sh has the executable bit" $?
run_case "./hello_world.sh" 'Hello, World!' ./hello_world.sh
run_case "NAME=Alice bash hello_world.sh" 'Hello, Alice!' \
  env NAME=Alice bash "$SCRIPT"

if [ "$failed" -eq 0 ]; then
  echo "OK: $passed checks passed"
  exit 0
fi
printf '%s' "$failures"
echo "$failed check(s) failed, $passed passed"
exit 1
