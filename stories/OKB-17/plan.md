# OKB-17 — Test Comments & Files Read: plan

## Context
Story OKB-17 asks for a simple text file whose content matches the file attached to the story. A later Jira comment (2026-12-06 11:05 UTC, ophirgal2) adds one more step: append the full name "Ophir Gal Junior the 3rd" to the new file. The story tests whether the factory reads both attachments and comments.

The attachment `stories/OKB-17/inputs/be0c21f3-Screenshot-2026-12-06-at-13.04.39.png` is a PNG screenshot, 110 × 23 px. That is one line of text with no title bar or other UI. The only text in it is:

```
Mobile App Dev
```

The attachment is an image, so this plan reads "the same text content" as the text the image shows, transcribed exactly. The build session must open the PNG itself and confirm the transcription before writing the file. If the image shows any other text, or the text runs over several lines, copy it exactly with the same line breaks, and say so in the implementation log.

The repo has no CLAUDE.md, AGENTS.md or `.factory/`. Its closest precedent is `hello_world.txt` at the repo root: a plain text file with no build, test or lint wiring.

## Change (one new file, nothing else)
Create `mobile_app_dev.txt` at the repo root, next to `hello_world.txt`, with exactly these two lines and a trailing newline:

```
Mobile App Dev
Ophir Gal Junior the 3rd
```

- Line 1 is the attachment's text, copied exactly (same capitalisation and spacing, no punctuation added).
- Line 2 is the name from the comment, appended on its own line.
- The attachment under `stories/OKB-17/inputs/` is not edited. README, tests and other files are not touched.
- Commit on `halo/feat/okb-17-20261206-110810` with a message that starts with `OKB-17`. The platform handles the push and the merge request.

## Choices the reviewer may want to change
- **File name and location:** the story names neither. I chose `mobile_app_dev.txt` at the root, following `hello_world.txt`.
- **"Append" means a new line**, not the same line.

## Verification
- Open the PNG and compare it with line 1 of the file, character by character.
- `od -c mobile_app_dev.txt` shows exactly `Mobile App Dev\nOphir Gal Junior the 3rd\n`.
- `git status` / `git show --stat HEAD` list only the new file.
- The repo's existing checks still pass (`bash test_hello_world.sh`, `python3 smoke_test.py` if they're run). The change doesn't touch them.
