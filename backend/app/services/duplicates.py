import hashlib
from pathlib import Path
from typing import Iterable


def sha256_file(path: Path, chunk_size: int = 1024 * 1024) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(chunk_size), b""):
            digest.update(chunk)
    return digest.hexdigest()


def stable_hash(parts: Iterable[object]) -> str:
    normalized = "|".join("" if part is None else str(part).strip().lower() for part in parts)
    return hashlib.sha256(normalized.encode("utf-8")).hexdigest()


def report_fingerprint(hotel_key: str, report_type: str, period_start: str, period_end: str, page_count: int, parser_signature: str) -> str:
    return stable_hash((hotel_key, report_type, period_start, period_end, page_count, parser_signature))


def daily_financial_key(hotel_key: str, business_date: str) -> str:
    return stable_hash((hotel_key, "daily_financials", business_date))


def room_occupancy_key(hotel_key: str, period_start: str, period_end: str, room_number: str) -> str:
    return stable_hash((hotel_key, "room_occupancy", period_start, period_end, room_number))


def room_revenue_key(hotel_key: str, room_number: str, stay_date: str, guest_hash: str, number_of_days: int, revenue: str) -> str:
    return stable_hash((hotel_key, "room_revenue", room_number, stay_date, guest_hash, number_of_days, revenue))


def tax_exempt_key(hotel_key: str, tax_type: str, business_date: str, guest_hash: str, guest_number: str, revenue: str) -> str:
    return stable_hash((hotel_key, "tax_exempt", tax_type, business_date, guest_hash, guest_number, revenue))
