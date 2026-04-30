from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.settings import SettingsResponse, SettingsUpdateRequest
from app.services.settings_service import settings_service


router = APIRouter(prefix="/api/v1/settings", tags=["settings"])


@router.get("", response_model=SettingsResponse)
def get_settings(current_user: CurrentUser = Depends(require_user)) -> SettingsResponse:
    try:
        return settings_service.get_settings(
            user_id=current_user.id,
            email=current_user.email,
            full_name=current_user.full_name,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("", response_model=SettingsResponse)
def update_settings(
    payload: SettingsUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SettingsResponse:
    try:
        return settings_service.update_settings(
            user_id=current_user.id,
            email=current_user.email,
            payload=payload,
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
