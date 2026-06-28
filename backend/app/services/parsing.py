import hashlib
import re
from datetime import date, datetime
from decimal import Decimal, InvalidOperation


MONEY_RE = re.compile(r"^\(?-?\$?[\d,]+(?:\.\d{1,2})?\)?$")


def parse_money(value: str) -> Decimal:
    cleaned = value.strip().replace("$", "").replace(",", "")
    if cleaned.startswith("(") and cleaned.endswith(")"):
        cleaned = "-" + cleaned[1:-1]
    if not MONEY_RE.match(value.strip()):
        raise ValueError(f"Invalid money value: {value}")
    try:
        return Decimal(cleaned).quantize(Decimal("0.01"))
    except InvalidOperation as exc:
        raise ValueError(f"Invalid money value: {value}") from exc


def parse_percent(value: str) -> Decimal:
    cleaned = value.strip().replace("%", "")
    try:
        number = Decimal(cleaned)
    except InvalidOperation as exc:
        raise ValueError(f"Invalid percent value: {value}") from exc
    if number > 1:
        number = number / Decimal("100")
    return number.quantize(Decimal("0.0001"))


def parse_date(value: str, default_year: int | None = None) -> date:
    cleaned = value.strip()
    formats = ("%m/%d/%Y", "%m/%d/%y")
    if default_year and re.match(r"^\d{1,2}/\d{1,2}$", cleaned):
        cleaned = f"{cleaned}/{default_year}"
    for fmt in formats:
        try:
            return datetime.strptime(cleaned, fmt).date()
        except ValueError:
            pass
    raise ValueError(f"Invalid date value: {value}")


def normalize_room_number(value: str) -> str:
    room = re.sub(r"\D", "", value.strip())
    if not room:
        raise ValueError(f"Invalid room number: {value}")
    return room


def anonymize_guest_name(name: str, salt: str) -> str:
    normalized = " ".join(name.upper().split())
    digest = hashlib.sha256(f"{salt}:{normalized}".encode("utf-8")).hexdigest()
    return f"guest_{digest[:12]}"


def clean_ocr_text(text: str) -> str:
    replacements = {
        "\u2013": "-",
        "\u2014": "-",
        "\u00a0": " ",
        "S0": "50",
    }
    cleaned = text
    for old, new in replacements.items():
        cleaned = cleaned.replace(old, new)
    return "\n".join(line.strip() for line in cleaned.splitlines() if line.strip())
