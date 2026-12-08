from __future__ import annotations

from functools import lru_cache
from pathlib import Path
from typing import List
from urllib.parse import quote_plus

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict

_BACKEND_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    """Application settings loaded from environment variables or .env file."""

    model_config = SettingsConfigDict(
        env_file=(".env", str(_BACKEND_DIR / ".env")),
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

    db_backend: str = Field(default="auto", alias="DB_BACKEND")
    database_url: str | None = Field(default=None, alias="DATABASE_URL")
    pg_host: str | None = Field(default=None, alias="PG_HOST")
    pg_port: int = Field(default=5432, alias="PG_PORT")
    pg_db: str | None = Field(default=None, alias="PG_DB")
    pg_user: str | None = Field(default=None, alias="PG_USER")
    pg_password: str | None = Field(default=None, alias="PG_PASSWORD")
    pg_sslmode: str = Field(default="prefer", alias="PG_SSLMODE")
    db_pool_size: int = Field(default=5, alias="DB_POOL_SIZE")
    db_max_overflow: int = Field(default=10, alias="DB_MAX_OVERFLOW")
    db_echo: bool = Field(default=False, alias="DB_ECHO")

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

    @property
    def has_postgres_config(self) -> bool:
        if self.database_url and self.database_url.strip():
            return True
        return bool(
            self.pg_host
            and self.pg_host.strip()
            and self.pg_db
            and self.pg_db.strip()
            and self.pg_user
            and self.pg_user.strip()
            and self.pg_password is not None
            and self.pg_password != ""
        )

    @property
    def effective_database_url(self) -> str | None:
        if self.database_url and self.database_url.strip():
            url = self.database_url.strip()
            if url.startswith("postgres://"):
                url = "postgresql+psycopg2://" + url[len("postgres://") :]
            elif url.startswith("postgresql://"):
                url = "postgresql+psycopg2://" + url[len("postgresql://") :]
            return url
        if self.pg_host and self.pg_db and self.pg_user:
            user = quote_plus(self.pg_user.strip())
            password = quote_plus(self.pg_password or "")
            host = self.pg_host.strip()
            db = quote_plus(self.pg_db.strip())
            sslmode = quote_plus((self.pg_sslmode or "prefer").strip())
            return (
                f"postgresql+psycopg2://{user}:{password}@{host}:{self.pg_port}/{db}"
                f"?sslmode={sslmode}"
            )
        return None


@lru_cache
def get_settings() -> Settings:
    return Settings()
