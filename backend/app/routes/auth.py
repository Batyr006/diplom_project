from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.auth import (
    AuthEmailRequest,
    AuthMessageResponse,
    AuthSessionResponse,
    AuthUserResponse,
    RefreshSessionRequest,
    SignInRequest,
    SignUpRequest,
    UpdatePasswordRequest,
)
from app.services.auth_service import auth_service


router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


@router.post("/register", response_model=AuthSessionResponse)
def register(payload: SignUpRequest) -> AuthSessionResponse:
    try:
        return auth_service.sign_up(payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/login", response_model=AuthSessionResponse)
def login(payload: SignInRequest) -> AuthSessionResponse:
    try:
        return auth_service.sign_in(payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/refresh", response_model=AuthSessionResponse)
def refresh(payload: RefreshSessionRequest) -> AuthSessionResponse:
    try:
        return auth_service.refresh_session(payload)
    except ValueError as exc:
        raise HTTPException(status_code=401, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/me", response_model=AuthUserResponse)
def me(current_user: CurrentUser = Depends(require_user)) -> AuthUserResponse:
    return AuthUserResponse(
        id=current_user.id,
        email=current_user.email,
        full_name=current_user.full_name,
        email_confirmed=current_user.email_confirmed,
    )


@router.post("/logout", response_model=AuthMessageResponse)
def logout(current_user: CurrentUser = Depends(require_user)) -> AuthMessageResponse:
    try:
        return auth_service.sign_out(current_user.access_token)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/resend-confirmation", response_model=AuthMessageResponse)
def resend_confirmation(payload: AuthEmailRequest) -> AuthMessageResponse:
    try:
        return auth_service.resend_confirmation_email(payload.email)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/forgot-password", response_model=AuthMessageResponse)
def forgot_password(payload: AuthEmailRequest) -> AuthMessageResponse:
    try:
        return auth_service.send_password_reset_email(payload.email)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/update-password", response_model=AuthMessageResponse)
def update_password(
    payload: UpdatePasswordRequest,
    current_user: CurrentUser = Depends(require_user),
) -> AuthMessageResponse:
    try:
        return auth_service.update_password(
            access_token=current_user.access_token,
            password=payload.password,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
