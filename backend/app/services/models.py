from dataclasses import dataclass, field
from pathlib import Path


@dataclass(frozen=True)
class ClassificationResult:
    report_type: str
    confidence: float
    signals: tuple[str, ...] = ()


@dataclass(frozen=True)
class QualityEvent:
    severity: str
    event_type: str
    entity_type: str
    entity_key: str
    message: str
    metadata: dict = field(default_factory=dict)


@dataclass(frozen=True)
class ExtractionPage:
    page_number: int
    text: str
    confidence: float | None = None
    image_path: Path | None = None


@dataclass(frozen=True)
class IngestionResult:
    status: str
    report_type: str
    confidence: float
    message: str
    file_id: int | None = None
    run_id: int | None = None
    pages_added: int = 0
    staged_records_added: int = 0
    final_records_added: int = 0
    quality_events: tuple[QualityEvent, ...] = ()
