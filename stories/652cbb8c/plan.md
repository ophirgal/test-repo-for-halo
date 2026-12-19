# Plan: export guestbook messages to a CSV file (story 652cbb8c)

## Context
The story asks for an export command that writes "the greetings list" to a file. The developer settled two points:
- the list is the guestbook messages (`guestbook.jsonl`)
- the command is a CLI that writes a CSV file

Today the messages can only be viewed on the `/guestbook` page, which shows the latest 20.

## Change: `ophirgal/test-repo-for-halo`
- **`guestbook/store.py`**
  - Move the line-reading loop out of `GuestbookStore._load` into a module function `read_all(path, strict=False)`. It returns every valid `Record`, oldest first:
    - `strict=False` (the page) keeps today's rule: an invalid line is skipped with a warning on stderr.
    - `strict=True` (the export) stops at the first invalid line and raises `InvalidLine`, a new `ValueError` subclass that carries the line number.
    - Either way, a missing file reads as empty, and any other read error raises `OSError`.
  - `_load` calls `read_all(path)` and keeps the last `LATEST` (20) records. Nothing changes for the page.
  - Existing tests already guard the `/guestbook` page: `tests/test_guestbook.py` covers `test_latest_20_newest_first`, `test_missing_file_empty_and_not_created`, `test_bad_lines_skipped_with_warning`, `test_unreadable_file_500_others_fine` and `test_bad_line_page_still_renders`.
- **`guestbook/export.py`** (new), modelled on the repo's existing claims export `src/claims/export.py`. That file stays under `src/`; the new one goes in the top-level `guestbook/` package, next to `store.py`.
  - `COLUMNS = ("sent_at", "message")`.
  - `write_csv(records, out)` writes the header, then one row per record, using `csv.writer(out, lineterminator="\r\n")`.
  - Times are written in the page's style: `record.time.astimezone().strftime("%Y-%m-%d %H:%M")`, the server's local time. This is the same format `guestbook/page.py:44-48` uses.
- **`guestbook/__main__.py`** (new) adds the command `python3 -m guestbook export OUT.csv`. `OUT` is a required argument. The command runs from the repo root like `serve.py`.
  - Source: `GUESTBOOK_PATH`, or `./guestbook.jsonl` if it is unset. This is the same rule `serve.py` uses (`DEFAULT_GUESTBOOK_PATH`, `serve.py:95` and `:386`). There is no `--source` flag. The developer chose "GUESTBOOK_PATH only", whose option read "the same setting the server uses, no new flag", so the server's fallback is kept.
  - The command calls `read_all(path, strict=True)` first. It opens `OUT` only after the read succeeds, with `open(OUT, "w", newline="", encoding="utf-8")` (plain UTF-8, no BOM). An existing `OUT` is overwritten. A failed read never touches an existing `OUT`.
  - Errors:
    - argparse handles usage errors, such as a missing `OUT` (exit 2).
    - `InvalidLine` prints `error: <source>: invalid line N` on stderr and exits 1. Nothing is written.
    - An `OSError` while reading the source or writing `OUT` prints `error: …` on stderr and exits 1. This follows the repo's other CLI (`src/ledger/cli.py:90`).
  - A missing source file is not an error: it writes a CSV with only the header row and exits 0.
- **`README.md`**: add a one-line "Exporting messages" bullet to the Guestbook section. It gives the command and says that an invalid line stops the export.

## Decisions (all confirmed by the developer)
- Columns `sent_at` and `message`. Times are in the page's style, `YYYY-MM-DD HH:MM` in the server's local time.
- All messages, not only the latest 20, written oldest first.
- Message text is written exactly as stored. Formula-like cells get no special handling.
- Plain UTF-8, with no BOM.
- An invalid line fails the export. The page still skips invalid lines.
- A missing source file gives a header-only CSV and exit 0.
- `OUT` is a required argument and is overwritten if it exists. The source comes from `GUESTBOOK_PATH` only.
- A shared `read_all()`, a short `error: …` message with exit 1, and a one-line README bullet.

## Tests: `tests/test_guestbook_export.py` (unittest, like `tests/test_guestbook.py`)
- `write_csv`:
  - the header and the rows
  - local-time `YYYY-MM-DD HH:MM` stamps, checked against `record.time.astimezone()`
  - commas, quotes and Hebrew text read back unchanged through `csv.reader`
- `read_all`: `strict=True` raises `InvalidLine` with the right line number. `strict=False` skips the line and warns.
- The command through `subprocess` (`[sys.executable, "-m", "guestbook", "export", out]`, `cwd=ROOT`, `GUESTBOOK_PATH` pointing to a temp file):
  - 25 messages are all exported, oldest first (the done-when)
  - a missing source writes a header-only file and exits 0
  - an invalid line exits 1 with `invalid line N` on stderr, and leaves an existing `OUT` unchanged
  - an `OUT` in a missing directory exits 1 with `error:` on stderr
  - an unreadable source (a directory given as `GUESTBOOK_PATH`) exits 1 and leaves an existing `OUT` unchanged
  - no `OUT` argument exits 2
- The existing `tests/test_guestbook.py` must still pass, which guards the `_load` change.

## Verification
- `python -m unittest tests.test_guestbook tests.test_guestbook_export`
- By hand: put two lines in `/tmp/gb.jsonl`, run `GUESTBOOK_PATH=/tmp/gb.jsonl python3 -m guestbook export /tmp/out.csv`, then open `/tmp/out.csv`.

## Left out
- No download endpoint and no button on `/guestbook`. The story asks for a command.
- No other formats, no filters, no `--source` flag and no stdout output.

## Departures from the story
- "Greetings list" means the guestbook messages, as the developer chose. No separate greetings list is added.
- The README bullet and the exit-1 error messages go a little beyond the done-when. The developer asked for both.
- Times follow the page style (local time, to the minute), as the developer chose most recently. The option they picked read "2026-11-24 08:00 in the server's local time, like the /guestbook page". This replaces the earlier "time (UTC)" column answer, so the column is named `sent_at` rather than `sent_at_utc`. The file loses seconds and the time zone.
