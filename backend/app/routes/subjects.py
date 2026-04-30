from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.subject import SubjectCreateRequest, SubjectResponse, SubjectUpdateRequest
from app.services.subject_service import subject_service


router = APIRouter(prefix="/api/v1/subjects", tags=["subjects"])


@router.get("", response_model=list[SubjectResponse])
def list_subjects(current_user: CurrentUser = Depends(require_user)) -> list[SubjectResponse]:
    try:
        return subject_service.list_subjects(current_user.id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("", response_model=SubjectResponse)
def create_subject(
    payload: SubjectCreateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SubjectResponse:
    try:
        return subject_service.create_subject(user_id=current_user.id, payload=payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/{subject_id}", response_model=SubjectResponse)
def update_subject(
    subject_id: str,
    payload: SubjectUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SubjectResponse:
    try:
        return subject_service.update_subject(
            user_id=current_user.id,
            subject_id=subject_id,
            payload=payload,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.delete("/{subject_id}", status_code=204)
def delete_subject(
    subject_id: str,
    current_user: CurrentUser = Depends(require_user),
) -> None:
    try:
        subject_service.delete_subject(user_id=current_user.id, subject_id=subject_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
