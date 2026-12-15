"""Unit tests for the claims CSV export (story 8564b250).

The header must match stories/8564b250/inputs/71b63d47-columns.png exactly:
claim_id, amount_ils, opened_at_utc, in that order.
"""

import csv
import datetime
import io
import unittest
from decimal import Decimal

from claims import COLUMNS, Claim, to_csv, write_csv

D = Decimal
UTC = datetime.timezone.utc
PLUS2 = datetime.timezone(datetime.timedelta(hours=2))


def claim(claim_id="C-1", amount="100.00", opened_at=None):
    if opened_at is None:
        opened_at = datetime.datetime(2026, 3, 1, 8, 15, tzinfo=UTC)
    return Claim(claim_id, D(amount) if isinstance(amount, str) else amount, opened_at)


class HeaderTest(unittest.TestCase):
    def test_columns_constant(self):
        self.assertEqual(COLUMNS, ("claim_id", "amount_ils", "opened_at_utc"))

    def test_header_line_byte_for_byte(self):
        self.assertTrue(
            to_csv([claim()]).startswith("claim_id,amount_ils,opened_at_utc\r\n")
        )

    def test_dictreader_fieldnames(self):
        reader = csv.DictReader(io.StringIO(to_csv([claim()]), newline=""))
        self.assertEqual(reader.fieldnames, ["claim_id", "amount_ils", "opened_at_utc"])

    def test_empty_list_is_header_only(self):
        self.assertEqual(to_csv([]), "claim_id,amount_ils,opened_at_utc\r\n")


class RowsTest(unittest.TestCase):
    def test_three_claims_byte_for_byte_in_given_order(self):
        claims = [
            claim(
                "CLM-0003", "1234.5", datetime.datetime(2026, 3, 1, 8, 15, tzinfo=UTC)
            ),
            claim(
                "CLM-0001",
                "7",
                datetime.datetime(2026, 1, 31, 23, 59, 59, 999999, tzinfo=UTC),
            ),
            claim(
                "CLM-0002", "-250.75", datetime.datetime(2026, 6, 1, 1, 0, tzinfo=PLUS2)
            ),
        ]
        self.assertEqual(
            to_csv(claims),
            "claim_id,amount_ils,opened_at_utc\r\n"
            "CLM-0003,1234.50,2026-03-01T08:15:00Z\r\n"
            "CLM-0001,7.00,2026-01-31T23:59:59Z\r\n"
            "CLM-0002,-250.75,2026-05-31T23:00:00Z\r\n",
        )

    def test_claim_id_with_comma_and_quote_round_trips(self):
        ids = ["A,1", 'B "2"', "C\n3"]
        text = to_csv([claim(i) for i in ids])
        self.assertIn('"A,1",', text)
        self.assertIn('"B ""2""",', text)
        read = [r["claim_id"] for r in csv.DictReader(io.StringIO(text, newline=""))]
        self.assertEqual(read, ids)

    def test_write_csv_to_stream(self):
        out = io.StringIO(newline="")
        write_csv([claim()], out)
        self.assertEqual(out.getvalue(), to_csv([claim()]))


class AmountTest(unittest.TestCase):
    def amount(self, value):
        return to_csv([claim(amount=value)]).split("\r\n")[1].split(",")[1]

    def test_two_decimal_places(self):
        self.assertEqual(self.amount(D("1234.5")), "1234.50")
        self.assertEqual(self.amount(D("7")), "7.00")
        self.assertEqual(self.amount(D("1000000.00")), "1000000.00")
        self.assertEqual(self.amount(D("12.3400")), "12.34")
        self.assertEqual(self.amount(D("1E+3")), "1000.00")

    def test_negative_zero_is_zero(self):
        self.assertEqual(self.amount(D("-0")), "0.00")
        self.assertEqual(self.amount(D("-0.00")), "0.00")

    def assert_refused(self, value):
        out = io.StringIO(newline="")
        with self.assertRaises(ValueError):
            write_csv([claim("ok"), claim(amount=value)], out)
        self.assertEqual(out.getvalue(), "")

    def test_more_than_two_places_is_refused_not_rounded(self):
        self.assert_refused(D("1.005"))

    def test_float_is_refused(self):
        self.assert_refused(1.5)

    def test_too_large_is_refused(self):
        # Beyond the 28-digit Decimal context: InvalidOperation must surface as ValueError.
        self.assert_refused(D("1E+30"))

    def test_non_finite_is_refused(self):
        self.assert_refused(D("NaN"))
        self.assert_refused(D("Infinity"))


class OpenedAtTest(unittest.TestCase):
    def test_offset_converted_to_utc_with_z(self):
        opened = datetime.datetime(2026, 3, 1, 10, 15, 30, tzinfo=PLUS2)
        self.assertEqual(
            to_csv([claim(opened_at=opened)]).split("\r\n")[1],
            "C-1,100.00,2026-03-01T08:15:30Z",
        )

    def test_naive_datetime_is_refused(self):
        out = io.StringIO(newline="")
        with self.assertRaises(ValueError):
            write_csv([claim(opened_at=datetime.datetime(2026, 3, 1, 8, 15))], out)
        self.assertEqual(out.getvalue(), "")

    def test_date_is_refused(self):
        with self.assertRaises(ValueError):
            to_csv([claim(opened_at=datetime.date(2026, 3, 1))])


class ClaimIdTest(unittest.TestCase):
    def test_non_string_id_is_refused(self):
        with self.assertRaises(ValueError):
            to_csv([claim(claim_id=None)])


if __name__ == "__main__":
    unittest.main()
