from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import Settings

settings = Settings()

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="Fresh FastAPI + PostgreSQL backend skeleton.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health", tags=["Health"])
def health_check() -> dict:
    return {
        "status": "ok",
        "service": settings.app_name,
        "dbBackend": settings.db_backend,
    }
