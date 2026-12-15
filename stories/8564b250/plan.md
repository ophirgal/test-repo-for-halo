# 8564b250 — Plan: CSV export of the claims list

## Context

The claims team needs the claims list as a CSV file. The story says the exact columns and their order are in the attached `stories/8564b250/inputs/71b63d47-columns.png`, and that the export must follow it exactly. The image reads, verbatim:

> **Claims CSV export — required columns**
> 1. `claim_id`
> 2. `amount_ils`
> 3. `opened_at_utc`
>
> Order matters. Header row in English.

The work lands in `ophirgal/test-repo-for-halo` on `halo/feat/8564b250-20261215-183819`, cut from `main`.

## Research findings

- **The repository has no claims list.** I ran `git grep -i claim` over `main` and every remote branch. It matches only HTML design prototypes (`stories/HALO-100/design/prototype/*`) and the English word "claim" in two old plans. There is no claims model, data file, store, route or extract.
- Another story branch, `halo/feat/5f9a7e18-20261215-183821`, was cut one second later. It holds only the same `columns.png` and no other change. It may be a duplicate of this story.
- There is no `CLAUDE.md`, `AGENTS.md` or `.factory/`. The gate the README documents is `python -m unittest discover -s tests`, then `python3 smoke_test.py`.
- `pyproject.toml`:
  - declares the optional extra `test = ["pytest"]`, so `pip install -e '.[test]'` is the right install;
  - sets `testpaths = ["tests"]`;
  - has setuptools find packages under `src/`;
  - is standard library only, Python ≥ 3.9.
- **The closest pattern is `src/ledger/`.**
  - `model.py`: a frozen dataclass.
  - `report.py`: `Decimal` money and a `RATES` table in ILS.
  - Tests: `tests/test_ledger_*.py`, which are pytest and unittest compatible.

## Scope

**Departure from the story.** The story asks for an export of "the claims list". No claims list exists in the repository, and nothing here says where claims come from. This plan therefore builds only the part the story fixes: the CSV format, with its columns, order and header, exported from claim values passed in by the caller.

The plan does **not** build:
- a reader for any claims source;
- a command line;
- a download route;
- README text.

Each of those depends on the source, which the developer or the story owner has to name. A follow-up adds the reader and the entry point once the source is known. Until then, the claims team cannot run the export on its own.

## Locked decisions (from the image)

- The header row is exactly `claim_id,amount_ils,opened_at_utc`, in that order, in English. There are no other columns and no index column.
- One constant, `COLUMNS = ("claim_id", "amount_ils", "opened_at_utc")`, is the only source of the header. A test checks the header line byte for byte.

## Assumptions (value formats; the image specifies none)

- **A-1 `claim_id`:** written as given, as a string. `csv.writer` quotes it when needed (a comma, a quote, a line break). Nothing else is checked or changed.
- **A-2 `amount_ils`:** a `Decimal` written with exactly 2 decimal places. It uses `.` as the decimal separator, with no thousands separator and no currency sign. `1234.5` becomes `1234.50` and `-0` becomes `0.00`.
  - The amount is **never rounded**. An amount with more than 2 significant decimal places raises `ValueError`, so the export changes no amount.
  - A non-`Decimal` amount is refused too, so a binary float is never written.
- **A-3 `opened_at_utc`:** ISO 8601 in UTC, with seconds and `Z`, e.g. `2026-03-01T08:15:00Z`. The input must be a timezone-aware `datetime`, which is converted to UTC. A naive `datetime` raises `ValueError` rather than having its zone guessed. Sub-second parts are dropped, as the format has whole seconds only.
- **A-4 row order:** the order the caller gives. There is no sorting.
- **A-5 file:** UTF-8 without a BOM (the header is ASCII). It follows RFC 4180 through `csv.writer`, so lines end in CRLF and fields are quoted only when needed. With no claims, the file holds only the header.

## Solution

Create a new package `src/claims/`, a sibling of `src/ledger/`.

1. **`src/claims/model.py`**: `@dataclass(frozen=True) class Claim`, with fields `claim_id: str`, `amount_ils: Decimal` and `opened_at: datetime`.
2. **`src/claims/export.py`**:
   - `COLUMNS` (above).
   - `row(claim) -> tuple[str, str, str]`: formats one claim per A-1 to A-3, raising `ValueError` per A-2 and A-3.
   - `write_csv(claims, out)`: writes the header, then one row per claim, with `csv.writer(out, lineterminator="\r\n")`. `out` is a text stream opened with `newline=""`. Every row is formatted before anything is written, so a bad claim leaves `out` untouched.
   - `to_csv(claims) -> str`: a convenience wrapper over `io.StringIO`.
3. **`src/claims/__init__.py`**: re-exports `Claim`, `COLUMNS`, `write_csv` and `to_csv`.

Nothing else in the repository is touched.

## Tests

**`tests/test_claims_export.py`** checks:
- the first line is exactly `claim_id,amount_ils,opened_at_utc\r\n`, and `COLUMNS` has that order;
- `csv.DictReader` on the output gives exactly those three field names, in order;
- the expected CSV for 3 sample claims, byte for byte;
- an empty list gives the header only;
- a `claim_id` holding a comma or a quote is quoted, and reads back unchanged;
- amounts: `Decimal("1234.5")` becomes `1234.50`, `Decimal("7")` becomes `7.00`, and `Decimal("-0")` becomes `0.00`;
- `Decimal("1.005")` and a `float` raise `ValueError`, with nothing written;
- times: `+02:00` input becomes UTC with `Z`, and a naive `datetime` raises `ValueError`.

## Verification

```bash
pip install -e '.[test]'      # extra "test" from pyproject.toml
python -m pytest tests/test_claims_export.py
python -m unittest discover -s tests
python3 smoke_test.py
```

Check by eye that the header in `test_claims_export.py` matches the image, column for column and in order.
