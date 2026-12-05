from __future__ import annotations

from fastapi import APIRouter, Depends, Request

from app.models.schemas import (
    ComplaintCategory,
    ComplaintClassifyRequest,
    ComplaintClassifyResponse,
    ComplaintFeedbackRequest,
    ComplaintPriority,
    UserOut,
)
from app.services.analytics_service import SocietyAnalyticsService
from app.services.complaint_service import ComplaintService
from app.utils.auth_deps import get_approved_user, require_committee
from app.utils.exceptions import ForbiddenError, NotFoundError

router = APIRouter(prefix="/api/v1", tags=["AI/ML & Analytics"])


@router.post("/ml/complaints/classify", response_model=ComplaintClassifyResponse)
def classify_complaint(
    payload: ComplaintClassifyRequest,
    request: Request,
    _: UserOut = Depends(get_approved_user),
) -> ComplaintClassifyResponse:
    classifier = request.app.state.complaint_classifier
    predictor = request.app.state.priority_predictor
    cat_pred = classifier.predict(payload.title, payload.description)
    prio_pred = predictor.predict(payload.title, payload.description, cat_pred["category"])
    return ComplaintClassifyResponse(
        predictedCategory=ComplaintCategory(cat_pred["category"]),
        standardCategory=cat_pred["standardCategory"],
        categoryConfidence=cat_pred["confidence"],
        predictedPriority=ComplaintPriority(prio_pred["priority"]),
        priorityConfidence=prio_pred["confidence"],
        modelNotice=classifier.metrics.get(
            "evaluationDisclaimer",
            "Trained on synthetic bootstrap dataset.",
        ),
    )


@router.post("/ml/complaints/feedback", status_code=201)
def submit_complaint_feedback(
    payload: ComplaintFeedbackRequest,
    request: Request,
    actor: UserOut = Depends(require_committee()),
) -> dict:
    repo = request.app.state.repo
    complaint_service: ComplaintService = request.app.state.complaint_service
    doc = repo.get_doc("complaints", payload.complaintId)
    if doc is None:
        raise NotFoundError("Complaint not found.")
    if doc["societyId"] != actor.societyId:
        raise ForbiddenError("Cross-society access denied.")

    fb = complaint_service.record_feedback(
        society_id=actor.societyId,
        complaint_id=payload.complaintId,
        text=f"{doc.get('title', '')} {doc.get('description', '')}".strip(),
        predicted_category=doc.get("predictedCategory"),
        corrected_category=payload.correctedCategory.value,
        corrected_priority=(
            payload.correctedPriority.value if payload.correctedPriority else None
        ),
        reviewer_id=actor.id,
    )
    repo.update_doc(
        "complaints",
        payload.complaintId,
        {
            "category": payload.correctedCategory.value,
            "committeeCorrectedCategory": payload.correctedCategory.value,
            **(
                {"priority": payload.correctedPriority.value}
                if payload.correctedPriority
                else {}
            ),
        },
    )
    return {"status": "feedback_recorded", "feedbackId": fb["id"]}


@router.post("/ml/retrain")
def retrain_models(
    request: Request,
    actor: UserOut = Depends(require_committee()),
) -> dict:
    repo = request.app.state.repo
    feedback = repo.list_by_society("ml_feedback", actor.societyId)
    cat_metrics = request.app.state.complaint_classifier.train(feedback)
    prio_metrics = request.app.state.priority_predictor.train(feedback)
    return {
        "status": "retrained",
        "categoryModel": cat_metrics,
        "priorityModel": prio_metrics,
    }


@router.get("/ml/metrics")
def get_ml_metrics(
    request: Request,
    _: UserOut = Depends(require_committee()),
) -> dict:
    return {
        "categoryClassifier": request.app.state.complaint_classifier.metrics,
        "priorityPredictor": request.app.state.priority_predictor.metrics,
    }


@router.get("/analytics/summary")
def get_analytics_summary(
    request: Request,
    actor: UserOut = Depends(get_approved_user),
) -> dict:
    analytics: SocietyAnalyticsService = request.app.state.analytics_service
    return analytics.get_society_summary(actor.societyId)
