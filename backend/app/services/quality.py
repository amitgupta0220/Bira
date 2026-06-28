from decimal import Decimal

from app.services.models import QualityEvent


def validate_ocr_confidence(confidence: float | None, threshold: float = 85.0) -> list[QualityEvent]:
    if confidence is None or confidence >= threshold:
        return []
    return [
        QualityEvent(
            severity="warning",
            event_type="low_ocr_confidence",
            entity_type="page",
            entity_key="ocr",
            message=f"OCR confidence {confidence:.1f} is below threshold {threshold:.1f}.",
            metadata={"ocr_confidence": confidence, "threshold": threshold},
        )
    ]


def validate_daily_balance(
    opening_balance: Decimal,
    total_charges: Decimal,
    total_payments: Decimal,
    closing_balance: Decimal,
    tolerance: Decimal = Decimal("0.05"),
) -> list[QualityEvent]:
    expected = opening_balance + total_charges - total_payments
    if abs(expected - closing_balance) <= tolerance:
        return []
    return [
        QualityEvent(
            severity="warning",
            event_type="balance_mismatch",
            entity_type="daily_financials",
            entity_key="balance",
            message="Opening balance plus charges minus payments does not match closing balance.",
            metadata={
                "expected": str(expected.quantize(Decimal("0.01"))),
                "actual": str(closing_balance),
            },
        )
    ]


def validate_occupancy(percent_occupied: Decimal) -> list[QualityEvent]:
    if percent_occupied <= Decimal("1.00"):
        return []
    return [
        QualityEvent(
            severity="warning",
            event_type="occupancy_anomaly",
            entity_type="room_occupancy",
            entity_key="percent_occupied",
            message="Occupancy is above 100%; verify available-room assumptions.",
            metadata={"percent_occupied": str(percent_occupied)},
        )
    ]


def validate_adr(average_daily_rate: Decimal, low: Decimal = Decimal("25.00"), high: Decimal = Decimal("250.00")) -> list[QualityEvent]:
    if low <= average_daily_rate <= high:
        return []
    return [
        QualityEvent(
            severity="warning",
            event_type="extreme_adr",
            entity_type="rate",
            entity_key="average_daily_rate",
            message="Average daily rate is outside the expected range.",
            metadata={"average_daily_rate": str(average_daily_rate), "low": str(low), "high": str(high)},
        )
    ]


def validate_stay_length(number_of_days: int, threshold: int = 30) -> list[QualityEvent]:
    if number_of_days <= threshold:
        return []
    return [
        QualityEvent(
            severity="info",
            event_type="long_stay_outlier",
            entity_type="room_revenue",
            entity_key="number_of_days",
            message="Stay length is above the long-stay review threshold.",
            metadata={"number_of_days": number_of_days, "threshold": threshold},
        )
    ]
