import tempfile
import unittest
from pathlib import Path

from app.services.duplicates import (
    daily_financial_key,
    report_fingerprint,
    room_revenue_key,
    sha256_file,
    stable_hash,
)


class DuplicateTests(unittest.TestCase):
    def test_file_hash_is_stable(self):
        with tempfile.TemporaryDirectory() as tmp_dir:
            path = Path(tmp_dir) / "sample.pdf"
            path.write_bytes(b"same bytes")

            self.assertEqual(sha256_file(path), sha256_file(path))

    def test_stable_hash_normalizes_case_and_spaces(self):
        self.assertEqual(stable_hash(["Hotel", "  Room 101 "]), stable_hash(["hotel", "room 101"]))

    def test_report_fingerprint_changes_when_period_changes(self):
        first = report_fingerprint("hotel", "monthly_report", "2025-06-01", "2025-06-30", 2, "v1")
        second = report_fingerprint("hotel", "monthly_report", "2025-07-01", "2025-07-31", 2, "v1")

        self.assertNotEqual(first, second)

    def test_business_record_keys_are_stable(self):
        self.assertEqual(
            daily_financial_key("hotel", "2025-06-01"),
            daily_financial_key("hotel", "2025-06-01"),
        )
        self.assertEqual(
            room_revenue_key("hotel", "101", "2025-06-01", "guest_a", 2, "120.00"),
            room_revenue_key("hotel", "101", "2025-06-01", "guest_a", 2, "120.00"),
        )


if __name__ == "__main__":
    unittest.main()
