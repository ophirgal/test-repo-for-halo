# Plan: export guestbook messages to a CSV file (story 652cbb8c)

## Context
The story asks for an export command that writes "the greetings list" to a file. The developer settled two points:
- the list is the guestbook messages (`guestbook.jsonl`)
- the command is a CLI that writes a CSV file

Today the messages can only be viewed on the `/guestbook` page, which shows the latest 20.

## Change: `ophirgal/test-repo-for-halo`
- **`guestbook/store.py`**
  - Move the line-reading loop out of `GuestbookStore._load` into a module function `read_all(path)`. It returns every valid `Record`, oldest first, keeping today's rules:
    - an invalid line is skipped with a warning on stderr
    - a missing file reads as empty
    - any other read error raises `OSError`
  - `_load` calls `read_all` and keeps the last `LATEST` (20) records. This reuses the loop instead of copying it.
  - Existing tests already guard the `/guestbook` page: `tests/test_guestbook.py` covers `test_latest_20_newest_first`, `test_missing_file_empty_and_not_created`, `test_bad_lines_skipped_with_warning`, `test_unreadable_file_500_others_fine` and `test_bad_line_page_still_renders`.
- **`guestbook/export.py`** (new), modelled on the repo's existing claims export `src/claims/export.py`. That file stays under `src/`; the new one goes in the top-level `guestbook/` package, next to `store.py`.
  - `COLUMNS = ("sent_at_utc", "message")`.
  - `write_csv(records, out)` writes the header, then one row per record, using `csv.writer(out, lineterminator="\r\n")`.
  - The time is written with `store.TIME_FORMAT` (`%Y-%m-%dT%H:%M:%SZ`, defined in `guestbook/store.py`).
- **`guestbook/__main__.py`** (new) adds the command `python3 -m guestbook export OUT.csv`, run from the repo root like `serve.py`.
  - Source: `GUESTBOOK_PATH`, or `./guestbook.jsonl` if it is unset. This is the same rule `serve.py` uses (`DEFAULT_GUESTBOOK_PATH`, `serve.py:95` and `:386`).
  - Writes every message, oldest first, to `OUT`, opened with `open(OUT, "w", newline="", encoding="utf-8")`. An existing `OUT` is overwritten. The command calls `read_all` first and opens `OUT` only after the read succeeds, so a failed read never empties an existing `OUT`.
  - Errors:
    - argparse handles usage errors (exit 2).
    - An `OSError` while reading the source or writing `OUT` prints `error: …` on stderr and exits 1. This follows the repo's other CLI (`src/ledger/cli.py:90`); without it the user would see a Python traceback.
  - A missing source file is not an error: it writes a CSV with only the header row and exits 0. This matches how the store and the page treat a missing file, as "no messages yet".
- **`README.md`**: add one "Exporting messages" bullet with the command to the Guestbook section. The README documents every feature this way.

## Decisions
- **Columns `sent_at_utc`, `message`.** These are the two fields of each stored record (`t`, `m`). The developer chose "time (UTC) + message" for the columns.
- **All messages, not only the latest 20.** The goal is sharing the list. The 20-message limit belongs to the page.
- **Oldest first**, the order the file already has. The developer confirmed this.
- **Message text is written exactly as stored.** Formula-like cells (`=`, `+`, `-`, `@`) get no special handling, the same as the claims export. The developer confirmed this.
- **A missing source file gives a header-only CSV and exit 0.** The developer confirmed this.
- **The developer also confirmed:**
  - the shared `read_all()` refactor of `_load`
  - the short `error: …` message with exit 1
  - the one-line README bullet
  - the `sent_at_utc` (UTC) and `message` columns
  - overwriting an existing `OUT`

## Tests: `tests/test_guestbook_export.py` (unittest, like `tests/test_guestbook.py`)
- `write_csv`: the header, rows, UTC `Z` times, and commas, quotes and Hebrew text that read back unchanged through `csv.reader`.
- The command through `subprocess` (`[sys.executable, "-m", "guestbook", "export", out]`, `cwd=ROOT`, `GUESTBOOK_PATH` pointing to a temp file):
  - 25 messages are all exported, oldest first (the done-when)
  - a missing source writes a header-only file and exits 0
  - an invalid line is skipped with a warning on stderr
  - an `OUT` in a missing directory exits 1 with `error:` on stderr
  - an unreadable source (a directory given as `GUESTBOOK_PATH`) exits 1 and leaves an existing `OUT` unchanged
- The existing `tests/test_guestbook.py` must still pass, which guards the `_load` change.

## Verification
- `python -m unittest tests.test_guestbook tests.test_guestbook_export`
- By hand: put two lines in `/tmp/gb.jsonl`, run `GUESTBOOK_PATH=/tmp/gb.jsonl python3 -m guestbook export /tmp/out.csv`, then open `/tmp/out.csv`.

## Left out
- No download endpoint and no button on `/guestbook`. The story asks for a command.
- No other formats and no filters.

## Departures from the story
- "Greetings list" means the guestbook messages, as the developer chose. No separate greetings list is added.
- The README bullet and the exit-1 error message go a little beyond the done-when. The developer asked for both.
