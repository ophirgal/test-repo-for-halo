"""CSV export of the claims list (story 8564b250).

The columns and their order come from the story's attached columns.png:
claim_id, amount_ils, opened_at_utc, with the header row in English.
"""

import csv
import datetime
import io
from decimal import Decimal, InvalidOperation

COLUMNS = ("claim_id", "amount_ils", "opened_at_utc")

_CENTS = Decimal("0.01")


def _format_id(claim_id):
    if not isinstance(claim_id, str):
        raise ValueError(f"claim_id must be a str, got {type(claim_id).__name__}")
    return claim_id


def _format_amount(amount, claim_id):
    if not isinstance(amount, Decimal):
        raise ValueError(
            f"claim {claim_id!r}: amount_ils must be a Decimal, got {type(amount).__name__}"
        )
    if not amount.is_finite():
        raise ValueError(
            f"claim {claim_id!r}: amount_ils is not a finite number: {amount}"
        )
    try:
        cents = amount.quantize(_CENTS)
    except InvalidOperation:
        raise ValueError(
            f"claim {claim_id!r}: amount_ils is too large: {amount}"
        ) from None
    if cents != amount:
        raise ValueError(
            f"claim {claim_id!r}: amount_ils has more than 2 decimal places: {amount}"
        )
    if cents == 0:
        cents = Decimal("0.00")  # never write "-0.00"
    return f"{cents:f}"


def _format_opened_at(opened_at, claim_id):
    if not isinstance(opened_at, datetime.datetime):
        raise ValueError(
            f"claim {claim_id!r}: opened_at must be a datetime, got {type(opened_at).__name__}"
        )
    if opened_at.tzinfo is None or opened_at.utcoffset() is None:
        raise ValueError(f"claim {claim_id!r}: opened_at has no timezone: {opened_at}")
    utc = opened_at.astimezone(datetime.timezone.utc).replace(
        microsecond=0, tzinfo=None
    )
    return utc.isoformat(timespec="seconds") + "Z"


def row(claim):
    """The CSV fields of one claim, in COLUMNS order; ValueError if it cannot be written."""
    claim_id = _format_id(claim.claim_id)
    return (
        claim_id,
        _format_amount(claim.amount_ils, claim_id),
        _format_opened_at(claim.opened_at, claim_id),
    )


def write_csv(claims, out):
    """Write the header and one row per claim, in the given order, to a text stream.

    For a file, open it with open(path, "w", newline="", encoding="utf-8"), so
    the file is UTF-8 on every platform, whatever its default encoding. Every
    claim is formatted first, so a claim that cannot be written raises
    ValueError and nothing is written.
    """
    rows = [row(claim) for claim in claims]
    writer = csv.writer(out, lineterminator="\r\n")
    writer.writerow(COLUMNS)
    writer.writerows(rows)


def to_csv(claims):
    """The claims as CSV text (header included)."""
    out = io.StringIO(newline="")
    write_csv(claims, out)
    return out.getvalue()
