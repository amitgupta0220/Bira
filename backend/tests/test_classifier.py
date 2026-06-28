import unittest

from app.services.classifier import classify_report


class ClassifierTests(unittest.TestCase):
    def test_monthly_report_classification(self):
        result = classify_report("Monthly Report For REGENCY INN Page 1 Month: 06/2025 Month's Charges")

        self.assertEqual(result.report_type, "monthly_report")
        self.assertGreaterEqual(result.confidence, 90)

    def test_tax_exempt_report_classification(self):
        result = classify_report("Tax Exempt Report Tax Type : State, 7.5% Date Name Guest Number")

        self.assertEqual(result.report_type, "tax_exempt_report")
        self.assertGreaterEqual(result.confidence, 90)

    def test_unknown_report_classification(self):
        result = classify_report("A random flyer with no hotel report structure")

        self.assertEqual(result.report_type, "unknown")
        self.assertLess(result.confidence, 50)


if __name__ == "__main__":
    unittest.main()
