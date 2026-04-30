from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.profile import (
    DeviceTokenRequest,
    ProfileDetailsUpdateRequest,
    ProfileNameUpdateRequest,
    ProfileResponse,
)
from app.services.profile_service import profile_service


router = APIRouter(prefix="/api/v1/profile", tags=["profile"])


@router.get("", response_model=ProfileResponse)
def get_profile(current_user: CurrentUser = Depends(require_user)) -> ProfileResponse:
    try:
        return profile_service.get_profile(
            user_id=current_user.id,
            email=current_user.email,
            full_name=current_user.full_name,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/ensure", response_model=ProfileResponse)
def ensure_profile(current_user: CurrentUser = Depends(require_user)) -> ProfileResponse:
    try:
        return profile_service.ensure_profile(
            user_id=current_user.id,
            email=current_user.email,
            full_name=current_user.full_name,
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/name", response_model=ProfileResponse)
def update_profile_name(
    payload: ProfileNameUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> ProfileResponse:
    try:
        return profile_service.update_full_name(
            user_id=current_user.id,
            email=current_user.email,
            payload=payload,
            access_token=current_user.access_token,
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/details", response_model=ProfileResponse)
def update_profile_details(
    payload: ProfileDetailsUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> ProfileResponse:
    try:
        return profile_service.update_details(
            user_id=current_user.id,
            email=current_user.email,
            payload=payload,
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/device-token")
def register_device_token(
    payload: DeviceTokenRequest,
    current_user: CurrentUser = Depends(require_user),
) -> dict:
    from app.services.supabase_service import supabase_service
    if not supabase_service.enabled:
        return {"status": "skipped"}
    client = supabase_service._get_client()
    try:
        client.table("user_devices").upsert({
            "user_id": current_user.id,
            "fcm_token": payload.fcm_token,
            "platform": payload.platform,
            "is_active": True,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }, on_conflict="user_id, fcm_token").execute()
        return {"status": "ok"}
    except Exception as exc:
        raise HTTPException(status_code=500, detail=str(exc))
