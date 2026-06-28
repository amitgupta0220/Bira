from pathlib import Path

from fastapi import APIRouter, File, HTTPException, UploadFile

from app.config import get_settings
from app.db import fetch_all, fetch_one
from app.services.ingestion import ingest_pdf

router = APIRouter()


@router.get("/dashboard/overview")
def dashboard_overview() -> dict:
    row = fetch_one("SELECT * FROM mart.v_dashboard_overview")
    return row or {
        "total_revenue": 0,
        "room_revenue": 0,
        "total_payments": 0,
        "total_tax": 0,
        "rooms_rented": 0,
        "occupancy_rate": 0,
        "average_daily_rate": 0,
        "data_quality_score": 100,
        "latest_report_month": None,
    }


@router.get("/revenue/daily")
def daily_revenue() -> list[dict]:
    return fetch_all("SELECT * FROM mart.v_daily_revenue")


@router.get("/occupancy")
def occupancy() -> list[dict]:
    return fetch_all("SELECT * FROM mart.v_occupancy")


@router.get("/rooms/performance")
def room_performance() -> list[dict]:
    return fetch_all("SELECT * FROM mart.v_room_performance")


@router.get("/tax-exempt")
def tax_exempt() -> list[dict]:
    return fetch_all("SELECT * FROM mart.v_tax_exempt")


@router.get("/data-quality")
def data_quality() -> list[dict]:
    return fetch_all("SELECT * FROM mart.v_data_quality LIMIT 200")


@router.get("/ingestion/runs")
def ingestion_runs() -> list[dict]:
    return fetch_all(
        """
        SELECT
          r.id,
          f.original_filename,
          f.sha256_hash,
          r.report_type,
          r.report_period_start,
          r.report_period_end,
          r.classification_confidence,
          r.status,
          r.message,
          r.started_at,
          r.completed_at,
          COUNT(p.id)::int AS pages_added,
          COUNT(s.id)::int AS staged_records_added
        FROM ingestion.ingestion_run r
        JOIN ingestion.ingestion_file f ON f.id = r.file_id
        LEFT JOIN ingestion.extraction_page p ON p.run_id = r.id
        LEFT JOIN staging.parsed_record s ON s.run_id = r.id
        GROUP BY r.id, f.original_filename, f.sha256_hash
        ORDER BY r.started_at DESC
        LIMIT 100
        """
    )


@router.post("/ingestion/upload")
async def upload_pdf(file: UploadFile = File(...)) -> dict:
    if not file.filename or not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Only PDF uploads are supported.")

    raw_dir = get_settings().data_dir / "raw" / "uploads"
    raw_dir.mkdir(parents=True, exist_ok=True)
    destination = raw_dir / Path(file.filename).name

    content = await file.read()
    destination.write_bytes(content)

    result = ingest_pdf(destination)
    return {
        "filename": file.filename,
        "status": result.status,
        "report_type": result.report_type,
        "confidence": result.confidence,
        "message": result.message,
        "file_id": result.file_id,
        "run_id": result.run_id,
        "pages_added": result.pages_added,
        "staged_records_added": result.staged_records_added,
        "final_records_added": result.final_records_added,
        "quality_events": [event.__dict__ for event in result.quality_events],
    }
