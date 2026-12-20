#!/usr/bin/env bash
# HALO-128: print the Hello World greeting to the terminal.
# Usage: hello_world.sh [--shout] [--] [NAME]
#   NAME     greet NAME instead of World; any later name is ignored.
#   --shout  print the greeting in upper case (anywhere in the arguments).
#   --       end of options: what follows is a name, even if it starts with "-".
# Exits 0, or 2 with a message on stderr for an unknown option.
# Needs nothing beyond Bash (Bash 3.2 compatible, no external tools).
usage='usage: hello_world.sh [--shout] [--] [NAME]'
shout=
name=
have_name=
options=1
for arg in "$@"; do
  if [ -n "$options" ]; then
    case $arg in
      --shout) shout=1; continue ;;
      --) options=; continue ;;
      -?*)
        printf 'hello_world.sh: unknown option: %s\n%s\n' "$arg" "$usage" >&2
        exit 2 ;;
    esac
  fi
  if [ -z "$have_name" ]; then
    name=$arg
    have_name=1
  fi
done
greeting="Hello, ${name:-World}!"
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
