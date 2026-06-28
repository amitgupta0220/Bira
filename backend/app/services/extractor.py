import shutil
import subprocess
import tempfile
from pathlib import Path

import pdfplumber
from PIL import Image

from app.config import get_settings
from app.services.models import ExtractionPage
from app.services.parsing import clean_ocr_text


def extract_pdf_text(path: Path, max_pages: int | None = None) -> list[ExtractionPage]:
    pages: list[ExtractionPage] = []
    with pdfplumber.open(path) as pdf:
        selected_pages = pdf.pages[:max_pages] if max_pages else pdf.pages
        for index, page in enumerate(selected_pages, start=1):
            text = page.extract_text() or ""
            pages.append(ExtractionPage(index, clean_ocr_text(text), None, None))

    if any(page.text for page in pages) or not get_settings().ocr_enabled:
        return pages

    return ocr_pdf(path, max_pages=max_pages)


def ocr_pdf(path: Path, max_pages: int | None = None) -> list[ExtractionPage]:
    if not shutil.which("pdftoppm"):
        return []
    try:
        import pytesseract
    except ImportError:
        return []

    pages: list[ExtractionPage] = []
    with tempfile.TemporaryDirectory(prefix="bira_ocr_") as tmp_dir:
        output_prefix = Path(tmp_dir) / "page"
        command = ["pdftoppm", "-png"]
        if max_pages:
            command.extend(["-f", "1", "-l", str(max_pages)])
        command.extend([str(path), str(output_prefix)])
        subprocess.run(command, check=True, capture_output=True)
        for index, image_path in enumerate(sorted(Path(tmp_dir).glob("page-*.png")), start=1):
            with Image.open(image_path) as image:
                text = pytesseract.image_to_string(image)
                pages.append(ExtractionPage(index, clean_ocr_text(text), None, image_path))
    return pages
