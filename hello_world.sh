#!/usr/bin/env bash
# HALO-128: print the Hello World greeting to the terminal and exit 0.
# Arguments are ignored. Needs nothing beyond Bash.
greeting='Hello, World!'
if [ "${EXCLAIM:-}" = "1" ]; then
  greeting="$greeting!!"
fi
printf '%s\n' "$greeting"
