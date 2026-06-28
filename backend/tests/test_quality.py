import unittest
from decimal import Decimal

from app.services.quality import (
    validate_adr,
    validate_daily_balance,
    validate_occupancy,
    validate_ocr_confidence,
    validate_stay_length,
)


class QualityTests(unittest.TestCase):
    def test_low_ocr_confidence_creates_warning(self):
        events = validate_ocr_confidence(72.5)

        self.assertEqual(len(events), 1)
        self.assertEqual(events[0].event_type, "low_ocr_confidence")

    def test_balanced_daily_record_has_no_events(self):
        events = validate_daily_balance(Decimal("100.00"), Decimal("50.00"), Decimal("20.00"), Decimal("130.00"))

        self.assertEqual(events, [])

    def test_balance_mismatch_is_flagged(self):
        events = validate_daily_balance(Decimal("100.00"), Decimal("50.00"), Decimal("20.00"), Decimal("129.00"))

        self.assertEqual(events[0].event_type, "balance_mismatch")

    def test_occupancy_above_capacity_is_flagged(self):
        events = validate_occupancy(Decimal("1.0027"))

        self.assertEqual(events[0].event_type, "occupancy_anomaly")

    def test_adr_outside_range_is_flagged(self):
        events = validate_adr(Decimal("336.67"))

        self.assertEqual(events[0].event_type, "extreme_adr")

    def test_long_stay_is_flagged(self):
        events = validate_stay_length(47)

        self.assertEqual(events[0].event_type, "long_stay_outlier")


if __name__ == "__main__":
    unittest.main()
