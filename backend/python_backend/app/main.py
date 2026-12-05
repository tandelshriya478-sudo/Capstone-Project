from __future__ import annotations

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.ai_ml.complaint_classifier import ComplaintClassifier
from app.ai_ml.priority_predictor import PriorityPredictor
from app.config import Settings, get_settings
from app.database.firebase_client import FirebaseService
from app.database.repository import build_repository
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
)
from app.services.analytics_service import SocietyAnalyticsService
from app.services.auth_service import AuthAndMemberService
from app.services.billing_service import BillingService
from app.services.complaint_service import ComplaintService
from app.services.notification_service import NotificationService
from app.services.society_service import SocietyOperationsService


def create_app(settings: Settings | None = None) -> FastAPI:
    cfg = settings or get_settings()
    app = FastAPI(
        title=cfg.app_name,
        version=cfg.app_version,
        description="Multi-society SocietyAI backend built with FastAPI, Firebase Admin SDK, Scikit-learn, and NLTK.",
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=cfg.cors_origins,
        allow_origin_regex=(
            None
            if cfg.is_production
            else r"^https?://(localhost|127\.0\.0\.1|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[0-1])\.\d+\.\d+)(:\d+)?$"
        ),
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

    app.include_router(auth.router)
    app.include_router(societies.router)
    app.include_router(announcements.router)
    app.include_router(complaints.router)
    app.include_router(billing.router)
    app.include_router(chat.router)
    app.include_router(events_documents.router)
    app.include_router(notifications.router)
    app.include_router(services_ops.router)
    app.include_router(ai_ml.router)
    app.include_router(ai_nlp.router)

    @app.get("/health", tags=["Health"])
    def health_check() -> dict:
        return {
            "status": "ok",
            "service": cfg.app_name,
            "version": cfg.app_version,
            "firebaseEnabled": firebase.enabled,
            "persistenceMode": "firestore" if firebase.enabled else "memory",
        }

    return app


app = create_app()
