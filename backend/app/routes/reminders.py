from fastapi import APIRouter, Depends, Header, HTTPException

from app.core.config import settings
from app.core.auth import CurrentUser, require_user
from app.schemas.reminder import (
    ReminderCreateRequest,
    ReminderDispatchResponse,
    ReminderPreferencesResponse,
    ReminderPreferencesUpdateRequest,
    ReminderResponse,
    ReminderUpdateRequest,
)
from app.services.reminder_service import reminder_service


router = APIRouter(prefix="/api/v1/reminders", tags=["reminders"])


@router.get("", response_model=list[ReminderResponse])
def list_reminders(
    current_user: CurrentUser = Depends(require_user),
) -> list[ReminderResponse]:
    try:
        return reminder_service.list_reminders(current_user.id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/preferences", response_model=ReminderPreferencesResponse)
def get_reminder_preferences(
    current_user: CurrentUser = Depends(require_user),
) -> ReminderPreferencesResponse:
    try:
        return reminder_service.get_preferences(current_user.id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/preferences", response_model=ReminderPreferencesResponse)
def update_reminder_preferences(
    payload: ReminderPreferencesUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> ReminderPreferencesResponse:
    try:
        return reminder_service.update_preferences(
            user_id=current_user.id,
            payload=payload,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("", response_model=ReminderResponse)
def create_reminder(
    payload: ReminderCreateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> ReminderResponse:
    try:
        return reminder_service.create_reminder(user_id=current_user.id, payload=payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/dispatch-due", response_model=ReminderDispatchResponse)
def dispatch_due_reminders(
    x_reminder_dispatch_token: str | None = Header(default=None),
) -> ReminderDispatchResponse:
    if not settings.reminder_dispatch_token:
        raise HTTPException(
            status_code=503,
            detail="Reminder dispatch is disabled. Set REMINDER_DISPATCH_TOKEN.",
        )
    if x_reminder_dispatch_token != settings.reminder_dispatch_token:
        raise HTTPException(status_code=401, detail="Invalid reminder dispatch token.")
    try:
        return reminder_service.dispatch_due_reminders()
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/{reminder_id}", response_model=ReminderResponse)
def update_reminder(
    reminder_id: str,
    payload: ReminderUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> ReminderResponse:
    try:
        return reminder_service.update_reminder(
            user_id=current_user.id,
            reminder_id=reminder_id,
            payload=payload,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
