from __future__ import annotations

from functools import lru_cache
from typing import List

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables or .env file."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        populate_by_name=True,
    )

    app_name: str = "SocietyAI Backend API"
    app_version: str = "1.0.0"
    app_env: str = "development"
    api_host: str = "0.0.0.0"
    api_port: int = 8000

    cors_origins_raw: str = Field(
        default="http://localhost:3000,http://localhost:8080,http://localhost:5000,http://127.0.0.1:8000",
        alias="CORS_ORIGINS",
    )
    cors_origin_regex: str | None = Field(default=None, alias="CORS_ORIGIN_REGEX")
    serve_web_dir: str | None = Field(default=None, alias="SERVE_WEB_DIR")

    firebase_backend_mode: str = Field(default="auto", alias="FIREBASE_BACKEND_MODE")
    firebase_service_account_path: str | None = Field(
        default=None, alias="FIREBASE_SERVICE_ACCOUNT_PATH"
    )
    firebase_service_account_json: str | None = Field(
        default=None, alias="FIREBASE_SERVICE_ACCOUNT_JSON"
    )
    firebase_storage_bucket: str | None = Field(
        default=None, alias="FIREBASE_STORAGE_BUCKET"
    )
    firebase_project_id: str | None = Field(
        default=None, alias="FIREBASE_PROJECT_ID"
    )
    local_db_path: str = Field(default=".local_db.json", alias="LOCAL_DB_PATH")
    local_jwt_secret: str | None = Field(default=None, alias="LOCAL_JWT_SECRET")

    max_attachment_mb: int = Field(default=5, alias="MAX_ATTACHMENT_MB")
    max_document_mb: int = Field(default=15, alias="MAX_DOCUMENT_MB")
    nltk_data_dir: str | None = Field(default=None, alias="NLTK_DATA_DIR")

    @property
    def cors_origins(self) -> List[str]:
        return [o.strip() for o in self.cors_origins_raw.split(",") if o.strip()]

    @property
    def is_production(self) -> bool:
        return self.app_env.strip().lower() == "production"


@lru_cache
def get_settings() -> Settings:
    return Settings()
