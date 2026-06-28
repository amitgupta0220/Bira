from pathlib import Path

import pdfplumber
from psycopg.types.json import Jsonb

from app.db import get_connection
from app.services.classifier import UNKNOWN_REPORT, classify_report
from app.services.duplicates import sha256_file, stable_hash
from app.services.extractor import extract_pdf_text
from app.services.models import IngestionResult, QualityEvent

TARGET_TABLES = {
    "monthly_report": "mart.fact_daily_financials,mart.fact_monthly_summary",
    "yearly_report": "mart.fact_yearly_summary",
    "occupancy_report": "mart.fact_room_occupancy",
    "room_revenue_report": "mart.fact_room_revenue",
    "tax_exempt_report": "mart.fact_tax_exempt_revenue",
}


def get_page_count(path: Path) -> int:
    with pdfplumber.open(path) as pdf:
        return len(pdf.pages)


def ingest_pdf(path: Path) -> IngestionResult:
    file_hash = sha256_file(path)
    page_count = get_page_count(path)
    file_size = path.stat().st_size
    quality_events: list[QualityEvent] = []

    pages = extract_pdf_text(path, max_pages=3)
    combined_text = "\n".join(page.text for page in pages)
    classification = classify_report(combined_text)

    with get_connection() as connection:
        with connection.cursor() as cursor:
            staged_records_added = 0
            cursor.execute(
                """
                SELECT id FROM ingestion.ingestion_file
                WHERE sha256_hash = %s
                """,
                (file_hash,),
            )
            existing = cursor.fetchone()
            if existing:
                file_id = existing["id"]
                quality_events.append(
                    QualityEvent(
                        severity="warning",
                        event_type="duplicate_file_hash",
                        entity_type="file",
                        entity_key=file_hash,
                        message="This PDF hash has already been registered. Final tables were not loaded again.",
                        metadata={"filename": path.name},
                    )
                )
                status = "duplicate"
            else:
                cursor.execute(
                    """
                    INSERT INTO ingestion.ingestion_file
                      (sha256_hash, original_filename, file_size_bytes, page_count, status)
                    VALUES (%s, %s, %s, %s, %s)
                    RETURNING id
                    """,
                    (file_hash, path.name, file_size, page_count, "registered"),
                )
                file_id = cursor.fetchone()["id"]
                status = "classified"

            if classification.report_type == UNKNOWN_REPORT:
                status = "quarantined"
                quality_events.append(
                    QualityEvent(
                        severity="error",
                        event_type="unknown_report_type",
                        entity_type="file",
                        entity_key=path.name,
                        message="PDF did not match any known Bira report template.",
                        metadata={"confidence": classification.confidence, "signals": classification.signals},
                    )
                )

            cursor.execute(
                """
                INSERT INTO ingestion.ingestion_run
                  (file_id, report_type, parser_version, parser_signature, classification_confidence, status, message, completed_at)
                VALUES (%s, %s, %s, %s, %s, %s, %s, now())
                RETURNING id
                """,
                (
                    file_id,
                    classification.report_type,
                    "v1" if classification.report_type != UNKNOWN_REPORT else "unassigned",
                    f"{classification.report_type}-v1",
                    classification.confidence,
                    status,
                    "Classified only; parser loading is template-gated for safe review." if status != "quarantined" else "Unknown report sent to quarantine.",
                ),
            )
            run_id = cursor.fetchone()["id"]

            for page in pages:
                cursor.execute(
                    """
                    INSERT INTO ingestion.extraction_page (run_id, page_number, ocr_text, ocr_confidence, image_path)
                    VALUES (%s, %s, %s, %s, %s)
                    ON CONFLICT (run_id, page_number) DO NOTHING
                    """,
                    (run_id, page.page_number, page.text, page.confidence, str(page.image_path) if page.image_path else None),
                )

                if status == "classified":
                    record_hash = stable_hash((file_hash, classification.report_type, page.page_number))
                    cursor.execute(
                        """
                        INSERT INTO staging.parsed_record
                          (run_id, report_type, target_table, source_page_number, natural_key, record_hash, payload, parse_confidence, validation_status)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
                        ON CONFLICT (run_id, record_hash) DO NOTHING
                        """,
                        (
                            run_id,
                            classification.report_type,
                            TARGET_TABLES.get(classification.report_type, "review"),
                            page.page_number,
                            f"{classification.report_type}:{file_hash}:{page.page_number}",
                            record_hash,
                            Jsonb(
                                {
                                    "source_filename": path.name,
                                    "signals": classification.signals,
                                    "text_preview": page.text[:500],
                                }
                            ),
                            classification.confidence,
                            "ready_for_template_review",
                        ),
                    )
                    if cursor.rowcount > 0:
                        staged_records_added += 1

            for event in quality_events:
                cursor.execute(
                    """
                    INSERT INTO mart.fact_data_quality_event
                      (source_run_id, severity, event_type, entity_type, entity_key, message, metadata)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    """,
                    (run_id, event.severity, event.event_type, event.entity_type, event.entity_key, event.message, Jsonb(event.metadata)),
                )

            if status == "quarantined":
                cursor.execute(
                    """
                    INSERT INTO ingestion.quarantine_record (run_id, reason_code, severity, payload)
                    VALUES (%s, %s, %s, %s)
                    """,
                    (run_id, "unknown_report_type", "error", Jsonb({"filename": path.name, "confidence": classification.confidence})),
                )

    return IngestionResult(
        status=status,
        report_type=classification.report_type,
        confidence=classification.confidence,
        message="PDF registered and classified. Template parser loading is intentionally gated for quality review.",
        file_id=file_id,
        run_id=run_id,
        pages_added=len(pages),
        staged_records_added=staged_records_added,
        final_records_added=0,
        quality_events=tuple(quality_events),
    )
