from __future__ import annotations

from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.ai_ml.complaint_classifier import ComplaintClassifier
from app.ai_ml.priority_predictor import PriorityPredictor
from app.config import Settings, get_settings
from app.database.firebase_client import FirebaseService
from app.database.postgres_repository import PostgresRepository
from app.database.repository import LocalJsonRepository, build_repository
from app.nlp.chatbot import SocietyChatbot
from app.nlp.doc_search import NlpDocumentSearch
from app.nlp.preprocessor import NltkTextPreprocessor
from app.routes import (
    ai_ml,
    ai_nlp,
    announcements,
    auth,
    billing,
    chat,
    complaints,
    events_documents,
    notifications,
    services_ops,
    societies,
    support,
)
from app.services.analytics_service import SocietyAnalyticsService
from app.services.auth_service import AuthAndMemberService
from app.services.billing_service import BillingService
from app.services.complaint_service import ComplaintService
from app.services.notification_service import NotificationService
from app.services.society_service import SocietyOperationsService
from app.services.support_service import SupportService


def create_app(settings: Settings | None = None) -> FastAPI:
    cfg = settings or get_settings()
    app = FastAPI(
        title=cfg.app_name,
        version=cfg.app_version,
        description="Multi-society SocietyAI backend built with FastAPI, Firebase Admin SDK, Scikit-learn, and NLTK.",
    )

    default_dev_regex = (
        r"^https?://(localhost|127\.0\.0\.1|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+"
        r"|172\.(1[6-9]|2\d|3[0-1])\.\d+\.\d+|[\w-]+\.trycloudflare\.com"
        r"|[\w-]+\.onrender\.com|[\w-]+\.up\.railway\.app)(:\d+)?$"
    )
    app.add_middleware(
        CORSMiddleware,
        allow_origins=cfg.cors_origins,
        allow_origin_regex=cfg.cors_origin_regex
        or (None if cfg.is_production else default_dev_regex),
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    firebase = FirebaseService(cfg)
    repo = build_repository(firebase)
    notifications_service = NotificationService(repo, firebase)
    auth_service = AuthAndMemberService(repo, firebase, notifications_service)
    ops_service = SocietyOperationsService(repo, firebase, notifications_service)
    billing_service = BillingService(repo, notifications_service)
    analytics_service = SocietyAnalyticsService(repo)

    complaint_classifier = ComplaintClassifier()
    priority_predictor = PriorityPredictor()
    nlp_preprocessor = NltkTextPreprocessor()
    chatbot = SocietyChatbot(repo, nlp_preprocessor)
    doc_search = NlpDocumentSearch(nlp_preprocessor)
    complaint_service = ComplaintService(
        repo,
        firebase,
        notifications_service,
        classifier=complaint_classifier,
        priority_predictor=priority_predictor,
    )
    support_service = SupportService(
        repo,
        notifications_service,
        max_audio_mb=cfg.max_attachment_mb,
    )

    app.state.settings = cfg
    app.state.firebase = firebase
    app.state.repo = repo
    app.state.notifications_service = notifications_service
    app.state.auth_service = auth_service
    app.state.ops_service = ops_service
    app.state.billing_service = billing_service
    app.state.analytics_service = analytics_service
    app.state.complaint_classifier = complaint_classifier
    app.state.priority_predictor = priority_predictor
    app.state.chatbot = chatbot
    app.state.doc_search = doc_search
    app.state.complaint_service = complaint_service
    app.state.support_service = support_service

    app.include_router(auth.router)
    app.include_router(societies.router)
    app.include_router(announcements.router)
    app.include_router(complaints.router)
    app.include_router(billing.router)
    app.include_router(chat.router)
    app.include_router(events_documents.router)
    app.include_router(notifications.router)
    app.include_router(services_ops.router)
    app.include_router(support.router)
    app.include_router(ai_ml.router)
    app.include_router(ai_nlp.router)

    @app.get("/health", tags=["Health"])
    @app.get("/api/v1/health", tags=["Health"])
    def health_check() -> dict:
        if isinstance(repo, PostgresRepository):
            persistence_mode = "postgres"
            db_ok, db_error = repo.ping()
        elif firebase.enabled:
            persistence_mode = "firestore"
            db_ok, db_error = True, None
        elif isinstance(repo, LocalJsonRepository):
            persistence_mode = "local_json"
            db_ok, db_error = True, None
        else:
            persistence_mode = "memory"
            db_ok, db_error = True, None

        return {
            "status": "ok" if db_ok else "degraded",
            "service": cfg.app_name,
            "version": cfg.app_version,
            "firebaseEnabled": firebase.enabled,
            "persistenceMode": persistence_mode,
            "databaseConnected": db_ok,
            "databaseError": db_error,
        }

    # Optional unified web hosting: serve built Flutter web bundle (`build/web`)
    web_dir = cfg.serve_web_dir
    if web_dir == "auto":
        candidate = Path(__file__).resolve().parents[3] / "build" / "web"
        web_dir = str(candidate) if candidate.is_dir() else None
    if web_dir and Path(web_dir).is_dir():
        app.mount("/", StaticFiles(directory=web_dir, html=True), name="flutter_web")

    return app


app = create_app()
