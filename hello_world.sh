#!/usr/bin/env bash
# HALO-128: print the Hello World greeting to the terminal and exit 0.
# Usage: hello_world.sh [--shout] [NAME]
#   NAME     greet NAME instead of World; any later argument is ignored.
#   --shout  (first argument only) print the greeting in upper case.
# Needs nothing beyond Bash (Bash 3.2 compatible, no external tools).
shout=
if [ "${1-}" = "--shout" ]; then
  shout=1
  shift
fi
greeting="Hello, ${1:-World}!"
if [ -n "$shout" ]; then
  # Upper-case ASCII letters in pure Bash: ${s^^} needs Bash 4, tr is external.
  lower=abcdefghijklmnopqrstuvwxyz
  upper=ABCDEFGHIJKLMNOPQRSTUVWXYZ
  i=0
  while [ "$i" -lt 26 ]; do
    greeting=${greeting//${lower:i:1}/${upper:i:1}}
    i=$((i + 1))
  done
fi
printf '%s\n' "$greeting"
