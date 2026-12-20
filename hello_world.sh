#!/usr/bin/env bash
# HALO-128: print the greeting to the terminal and exit 0.
# Arguments are ignored. The optional NAME environment variable sets who is
# greeted: "Hello, NAME!" when NAME is set, "Hello, World!" otherwise.
# Needs nothing beyond Bash.
printf 'Hello, %s!\n' "${NAME-World}"
