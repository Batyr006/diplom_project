from fastapi import APIRouter, Depends, File, Form, HTTPException, Query, UploadFile

from app.core.auth import CurrentUser, require_user
from app.schemas.syllabus import (
    SyllabusAskRequest,
    SyllabusAskResponse,
    SyllabusDeleteResponse,
    SyllabusExtractTopicsRequest,
    SyllabusExtractTopicsResponse,
    SyllabusProcessResponse,
)
from app.services.ai_service import AIQuotaExceededError
from app.services.syllabus_service import syllabus_service


router = APIRouter(prefix="/api/v1/syllabus", tags=["syllabus"])


@router.post("/process", response_model=SyllabusProcessResponse)
async def process_syllabus(
    file: UploadFile = File(...),
    subject_title: str = Form(...),
    subject_id: str | None = Form(None),
    language: str = Form("ru"),
    current_user: CurrentUser = Depends(require_user),
) -> SyllabusProcessResponse:
    try:
        return await syllabus_service.process_upload(
            upload=file,
            subject_title=subject_title,
            subject_id=subject_id,
            user_id=current_user.id,
            language=language,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/ask", response_model=SyllabusAskResponse)
async def ask_about_syllabus(
    payload: SyllabusAskRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SyllabusAskResponse:
    try:
        return syllabus_service.ask_question(user_id=current_user.id, payload=payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/extract-topics", response_model=SyllabusExtractTopicsResponse)
async def extract_syllabus_topics(
    payload: SyllabusExtractTopicsRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SyllabusExtractTopicsResponse:
    try:
        return syllabus_service.extract_topics(
            user_id=current_user.id,
            payload=payload,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/all", response_model=list[SyllabusProcessResponse])
async def list_all_syllabus_records(
    current_user: CurrentUser = Depends(require_user),
) -> list[SyllabusProcessResponse]:
    try:
        return syllabus_service.list_all_records(user_id=current_user.id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/subject/{subject_id}", response_model=list[SyllabusProcessResponse])
async def list_syllabus_records(
    subject_id: str,
    current_user: CurrentUser = Depends(require_user),
) -> list[SyllabusProcessResponse]:
    try:
        return syllabus_service.list_records(user_id=current_user.id, subject_id=subject_id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/{record_id}", response_model=SyllabusProcessResponse)
async def get_syllabus_record(
    record_id: str,
    current_user: CurrentUser = Depends(require_user),
) -> SyllabusProcessResponse:
    try:
        return syllabus_service.get_record(user_id=current_user.id, record_id=record_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.delete("/{record_id}", response_model=SyllabusDeleteResponse)
async def delete_syllabus_record(
    record_id: str,
    delete_imported_topics: bool = Query(False),
    current_user: CurrentUser = Depends(require_user),
) -> SyllabusDeleteResponse:
    try:
        return syllabus_service.delete_record(
            user_id=current_user.id,
            record_id=record_id,
            delete_imported_topics=delete_imported_topics,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
