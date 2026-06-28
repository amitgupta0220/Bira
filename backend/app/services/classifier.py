from app.services.models import ClassificationResult

UNKNOWN_REPORT = "unknown"

REPORT_SIGNATURES: dict[str, tuple[str, ...]] = {
    "monthly_report": ("monthly report for", "month:", "month's charges"),
    "yearly_report": ("yearly report for", "year:", "year's charges"),
    "occupancy_report": ("occupancy report", "summary by room number"),
    "room_revenue_report": ("room revenue report", "room number:"),
    "tax_exempt_report": ("tax exempt report", "tax type"),
}


def classify_report(text: str) -> ClassificationResult:
    normalized = " ".join(text.lower().split())
    best_report = UNKNOWN_REPORT
    best_score = 0.0
    best_signals: tuple[str, ...] = ()

    for report_type, signals in REPORT_SIGNATURES.items():
        matches = tuple(signal for signal in signals if signal in normalized)
        score = len(matches) / len(signals)
        if score > best_score:
            best_report = report_type
            best_score = score
            best_signals = matches

    confidence = round(best_score * 100, 2)
    if confidence < 50:
        return ClassificationResult(UNKNOWN_REPORT, confidence, best_signals)
    return ClassificationResult(best_report, confidence, best_signals)
