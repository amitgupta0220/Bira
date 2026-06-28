from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str = "postgresql://bira:bira_dev_password@localhost:5432/bira"
    anonymization_salt: str = "replace-this-before-real-ingestion"
    ocr_enabled: bool = True
    data_dir: Path = Path("/app/data")

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8")


@lru_cache
def get_settings() -> Settings:
    return Settings()
