from dataclasses import dataclass

from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.services.auth_service import auth_service


security = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class CurrentUser:
    id: str
    email: str | None
    full_name: str | None
    email_confirmed: bool
    role: str
    access_token: str


def require_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(security),
) -> CurrentUser:
    token = credentials.credentials.strip() if credentials else ""
    if not token:
        raise HTTPException(status_code=401, detail="Authorization token is required.")

    try:
        user = auth_service.get_current_user(token)
    except ValueError as exc:
        raise HTTPException(status_code=401, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    return CurrentUser(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        email_confirmed=user.email_confirmed,
        role=user.role,
        access_token=token,
    )


def require_admin(user: CurrentUser = Depends(require_user)) -> CurrentUser:
    if user.role not in ("admin", "superadmin"):
        raise HTTPException(
            status_code=403, detail="Not enough privileges (admin required)."
        )
    return user


def require_superuser(user: CurrentUser = Depends(require_user)) -> CurrentUser:
    if user.role != "superadmin":
        raise HTTPException(
            status_code=403, detail="Not enough privileges (superadmin required)."
        )
    return user
