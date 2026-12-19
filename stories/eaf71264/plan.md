# Plan — eaf71264: export greetings (guestbook messages) to CSV

## Context
Story: "As a user I can export the greetings list to a file so I can share it. Done when: the export command writes the greetings to a file."
The developer settled: greetings = **guestbook messages** (`guestbook.jsonl`), run as a **Python CLI**, format **CSV**.
Today `guestbook/` (repo root package, stdlib only) only reads the latest 20 messages for the page; there is no CLI.

## The change — `ophirgal/test-repo-for-halo`
- `guestbook/store.py` — add `read_all(path)`: returns every valid `Record`, oldest first, reusing `_decode` and the same "skipped invalid line N" stderr warning as `GuestbookStore._load`. A missing file returns `[]`. `_load` is not changed.
- `guestbook/export.py` (new) — `write_csv(records, fh)`: `csv.writer`, header `time,message`, one row per record, oldest first; `time` is the stored UTC stamp `YYYY-MM-DDTHH:MM:SSZ`.
- `guestbook/cli.py` (new) — `main(argv=None)`, argparse, modelled on `src/ledger/cli.py`:
  `python -m guestbook export OUTPUT`
  - Source file: `GUESTBOOK_PATH` env, else `./guestbook.jsonl` — the same rule `serve.py` uses (`serve.py:95`, `:386`).
  - Opens `OUTPUT` as UTF-8 with `newline=""` and writes the CSV (overwrites an existing file).
  - Exit codes: `0` ok; `2` usage error, or source / output cannot be read / written (message on stderr).
- `guestbook/__main__.py` (new) — `raise SystemExit(main())`, like `src/ledger/__main__.py`.
- `README.md` — one short "Exporting messages" paragraph under the Guestbook section (the README documents each feature's usage).

## Decisions
- Exports **all** stored messages, not only the 20 the page shows. Departs from a literal "the list on the page" reading: sharing the list means sharing everything stored.
- No messages yet (missing or empty file) → a header-only CSV, exit 0.
- Times stay in the stored UTC form, so the file is unambiguous wherever it is shared.
- Messages are written exactly as stored; `csv` quoting handles commas, quotes and Hebrew.

## Tests — `tests/test_guestbook_export.py` (new, `unittest`, like `tests/test_guestbook.py`)
- `read_all`: all records oldest first (more than 20); invalid line skipped with warning; missing file → `[]`.
- CSV: header + rows; a message with `,`, `"` and Hebrew round-trips through `csv.reader`.
- CLI through `subprocess` (`python -m guestbook export OUT`, `cwd` = repo root, `GUESTBOOK_PATH` set to a temp file): writes the file, exit 0; with no source file, writes a header-only CSV.

## Left out
- No export button/URL on the `/guestbook` page (developer chose CLI).
- No `--source` flag, stdout mode, Excel BOM, filters or other formats.
