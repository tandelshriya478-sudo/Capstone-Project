from __future__ import annotations

from typing import List

from fastapi import APIRouter, Depends, Request

from app.models.schemas import (
    ChatbotQueryRequest,
    ChatbotQueryResponse,
    DocumentMatchOut,
    DocumentSearchRequest,
    UserOut,
)
from app.nlp.chatbot import SocietyChatbot
from app.nlp.doc_search import NlpDocumentSearch
from app.services.society_service import SocietyOperationsService
from app.utils.auth_deps import get_approved_user

router = APIRouter(prefix="/api/v1/ai", tags=["NLP Chatbot & Document Search"])


@router.post("/chat", response_model=ChatbotQueryResponse)
def chatbot_query(
    payload: ChatbotQueryRequest,
    request: Request,
    actor: UserOut = Depends(get_approved_user),
) -> ChatbotQueryResponse:
    chatbot: SocietyChatbot = request.app.state.chatbot
    result = chatbot.answer(actor, payload.message, language=payload.language)
    return ChatbotQueryResponse(**result)


@router.post("/documents/search", response_model=List[DocumentMatchOut])
def search_documents(
    payload: DocumentSearchRequest,
    request: Request,
    actor: UserOut = Depends(get_approved_user),
) -> List[DocumentMatchOut]:
    ops: SocietyOperationsService = request.app.state.ops_service
    doc_search: NlpDocumentSearch = request.app.state.doc_search
    docs = ops.list_documents(actor)
    return doc_search.search(payload.query, docs)
