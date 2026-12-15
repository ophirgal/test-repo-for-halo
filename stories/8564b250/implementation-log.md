# 8564b250 — Implementation log: CSV export of the claims list

## What was built

A new stdlib-only package, `src/claims/`, which sits beside `src/ledger/`:

- `src/claims/model.py`: `Claim`, a frozen dataclass with `claim_id: str`, `amount_ils: Decimal` and `opened_at: datetime`.
- `src/claims/export.py`:
  - `COLUMNS = ("claim_id", "amount_ils", "opened_at_utc")`, the only source of the header.
  - `row(claim)` formats one claim.
  - `write_csv(claims, out)` writes to a text stream opened with `newline=""`.
  - `to_csv(claims) -> str`.
- `src/claims/__init__.py` re-exports `Claim`, `COLUMNS`, `write_csv` and `to_csv`.
- `tests/test_claims_export.py` has 17 tests.

The columns come from the attached `inputs/71b63d47-columns.png`. It lists `claim_id`, `amount_ils`, `opened_at_utc` and says "Order matters. Header row in English." The header line is exactly `claim_id,amount_ils,opened_at_utc\r\n`, and a test checks it byte for byte.

Value formats follow the plan's assumptions A-1 to A-5:
- **Amounts:** `Decimal` with 2 decimal places and never rounded. A float, more than 2 significant places, NaN or Infinity raises `ValueError`. `-0` is written as `0.00`.
- **Times:** must be timezone-aware. They are converted to UTC and written as `YYYY-MM-DDTHH:MM:SSZ`, with sub-seconds dropped.
- **Rows:** in the caller's order.
- **File:** RFC 4180 through `csv.writer`, with CRLF line ends. Every row is formatted before anything is written, so a bad claim leaves the output empty.

## Scope (as the plan decided)

The repository has no claims list, source, store or route. Following the plan, this story builds only the CSV format and its writer. It does **not** build a reader for any claims source, a command line, a download route or README text. **The claims team cannot run the export on its own until a follow-up story names the claims source and adds the reader and an entry point.**

## Small additions beyond the plan

- `claim_id` must be a `str`; any other type raises `ValueError`. Without this, `csv.writer` would write `None` as an empty field without complaint.
- `opened_at` must be a `datetime`. A plain `date` raises `ValueError`.
- An amount that is NaN or Infinity, or too large for the 28-digit `Decimal` context, raises `ValueError`.
- Wrong types raise `ValueError`, not `TypeError`, so a caller has one exception to catch, as the plan says. Ruff's TRY004 flags this, which is why it was ignored in the lint run below.

## What was run

Python 3.12.15, in the turn's virtualenv, after `pip install -e '.[test]'`:

- `python -m pytest tests/test_claims_export.py`: 16 passed.
- `python -m pytest`: 324 passed, 179 subtests passed.
- `python -m unittest discover -s tests`: 214 tests, OK. The new tests are `unittest.TestCase` classes, so the README's unittest gate runs them too.
- `python3 smoke_test.py`: OK, 87 checks passed.
- `ruff check --ignore TRY004` and `ruff format` on the new files: clean. The repository has no lint config of its own; the TRY004 choice is explained above.
- End to end: wrote a real file with `open(..., "w", newline="", encoding="utf-8")` and `write_csv`, and read it back with `od -c`. It showed the header, `CLM-1,1234.50,2026-03-01T08:15:00Z`, a quoted `"x,y"` id, `-0` written as `0.00` and a `+02:00` time converted to `08:00:00Z`, with CRLF line ends.

## Not verified

- Nothing was run against real claims data, because none exists in the repository.
- Opening the file in Excel or in the claims team's own tool was not tried.

## Round 2: fixes after the factory's checks

**Fixed**
- **F-048142b6** (no test for "amount too large"): added `AmountTest.test_too_large_is_refused`. It checks that `Decimal("1E+30")` raises `ValueError`, not `decimal.InvalidOperation`, and that nothing is written.
  - To confirm the test can fail, the `except InvalidOperation` was changed by hand to catch a different exception. The test then failed. The change was put back.
- **F-5570321b** (encoding not stated): the `write_csv` docstring now tells callers to open the file with `open(path, "w", newline="", encoding="utf-8")`, so the file is UTF-8 on every platform, as plan A-5 says.

**Left open, for the story owner to decide**
- **F-b8b80f9f** (blocker: nothing calls the export, so the claims team cannot produce a CSV): this is true, and it is the scope the approved plan chose. The repository has no claims list, source or store on any branch, so there is nothing to read claims from. The builder cannot invent a source. The story owner must do one of two things before this merges as "the claims export":
  - name the claims source, so the reader and an entry point (a command line or a route) can be added; or
  - accept this formatter-only change and open the follow-up story.
- **F-0d91e34d** (a `claim_id` starting with `=`, `+`, `-` or `@` can run as a formula when the CSV is opened in a spreadsheet, CWE-1236): this is a real risk. It was not fixed here for three reasons:
  - Plan A-1 decided that `claim_id` is written exactly as given.
  - Every way to neutralise it changes the exported ID or refuses rows: prefixing `'`, or rejecting such IDs.
  - Claim IDs may legitimately start with `-` or `+`, and the source that would tell us their real shape is unknown.

  The story owner should decide the policy when the source is named. If the claims team opens the file in Excel, the recommended policy is to reject IDs that start with `=`, `+`, `-`, `@`, a tab or a carriage return.

**Round 2 runs** (Python 3.12.15, the turn's virtualenv):
- `python -m pytest tests/test_claims_export.py`: 17 passed.
- `python -m unittest discover -s tests`: OK.
- `python3 smoke_test.py`: OK, 87 checks passed.
- `ruff check --ignore TRY004` and `ruff format --check` on the new files: clean.

## Round 3

The checks left only **F-b8b80f9f** and **F-0d91e34d** open. Both are left on purpose, for the reasons in "Left open, for the story owner to decide" above. Each needs a decision from the story owner, not a code change:

- **F-b8b80f9f:** name the claims source, or accept this formatter-only scope.
- **F-0d91e34d:** set the policy for `claim_id` values that start with a formula character.

There was no code change in this round.
