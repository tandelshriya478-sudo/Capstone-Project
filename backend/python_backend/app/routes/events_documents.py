from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, File, Request, UploadFile

from app.config import Settings, get_settings
from app.models.schemas import (
    DocumentCreate,
    DocumentOut,
    EventMeetingCreate,
    EventMeetingOut,
    EventMinutesUpdate,
    UserOut,
)
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user, require_committee

router = APIRouter(prefix="/api/v1", tags=["Events, Meetings & Documents"])


def _ops_service(request: Request) -> SocietyOperationsService:
    return request.app.state.ops_service


@router.get("/events", response_model=List[EventMeetingOut])
def list_events(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[EventMeetingOut]:
    return ops.list_events(actor)


@router.post("/events", response_model=EventMeetingOut, status_code=201)
def create_event(
    payload: EventMeetingCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> EventMeetingOut:
    return ops.create_event(actor, payload)


@router.patch("/events/{event_id}/minutes", response_model=EventMeetingOut)
def upload_event_minutes(
    event_id: str,
    payload: EventMinutesUpdate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> EventMeetingOut:
    return ops.update_event_minutes(actor, event_id, payload)


@router.get("/documents", response_model=List[DocumentOut])
def list_documents(
    actor: UserOut = Depends(get_approved_user),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> List[DocumentOut]:
    return ops.list_documents(actor)


@router.post("/documents", response_model=DocumentOut, status_code=201)
def create_document(
    payload: DocumentCreate,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> DocumentOut:
    return ops.create_document(actor, payload)


@router.post("/documents/{doc_id}/file", response_model=DocumentOut)
async def upload_document_file(
    doc_id: str,
    file: UploadFile = File(...),
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
    settings: Settings = Depends(get_settings),
) -> DocumentOut:
    content = await file.read()
    return ops.upload_document_file(
        actor,
        doc_id,
        filename=file.filename or "document.pdf",
        content=content,
        content_type=file.content_type or "application/pdf",
        max_bytes=settings.max_document_mb * 1024 * 1024,
    )


@router.delete("/documents/{doc_id}", status_code=204)
def delete_document(
    doc_id: str,
    actor: UserOut = Depends(require_committee()),
    ops: SocietyOperationsService = Depends(_ops_service),
) -> None:
    ops.delete_document(actor, doc_id)
