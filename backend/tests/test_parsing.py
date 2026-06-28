import unittest
from decimal import Decimal

from app.services.parsing import anonymize_guest_name, parse_date, parse_money, parse_percent


class ParsingTests(unittest.TestCase):
    def test_parse_money_supports_commas_and_negative_parentheses(self):
        self.assertEqual(parse_money("$1,234.50"), Decimal("1234.50"))
        self.assertEqual(parse_money("(42.10)"), Decimal("-42.10"))

    def test_parse_money_rejects_bad_values(self):
        with self.assertRaises(ValueError):
            parse_money("12O.00")

    def test_parse_percent_normalizes_whole_percent(self):
        self.assertEqual(parse_percent("37.68%"), Decimal("0.3768"))
        self.assertEqual(parse_percent("0.3768"), Decimal("0.3768"))

    def test_parse_date_uses_default_year_for_month_day(self):
        self.assertEqual(parse_date("06/25", default_year=2026).isoformat(), "2026-06-25")

    def test_guest_hash_is_stable_and_private(self):
        first = anonymize_guest_name("Jane Example", "salt")
        second = anonymize_guest_name("  JANE   EXAMPLE ", "salt")

        self.assertEqual(first, second)
        self.assertTrue(first.startswith("guest_"))
        self.assertNotIn("JANE", first)


if __name__ == "__main__":
    unittest.main()
