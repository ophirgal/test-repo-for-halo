"""The claim value the CSV export reads."""

import datetime
from dataclasses import dataclass
from decimal import Decimal


@dataclass(frozen=True)
class Claim:
    """One claim of the claims list, as the export needs it."""

    claim_id: str
    amount_ils: Decimal
    opened_at: datetime.datetime
