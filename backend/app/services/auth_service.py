from __future__ import annotations

from dataclasses import dataclass
import json
import logging
from typing import Any
from urllib import error, request

from app.core.config import settings
from app.schemas.auth import (
    AuthMessageResponse,
    AuthSessionResponse,
    AuthUserResponse,
    RefreshSessionRequest,
    SignInRequest,
    SignUpRequest,
)
from app.services.supabase_service import supabase_service
from app.services.email_service import email_service

logger = logging.getLogger(__name__)

VALID_ROLES = {"user", "admin", "superadmin"}


@dataclass(frozen=True)
class AuthenticatedUser:
    id: str
    email: str | None
    full_name: str | None
    email_confirmed: bool
    role: str = "user"


class AuthService:
    def sign_up(self, payload: SignUpRequest) -> AuthSessionResponse:
        email = payload.email.strip().lower()
        logger.info("Attempting signup for email: %s", email)
        
        # Pre-check in our database (best-effort — don't crash if admin API is unavailable)
        if supabase_service.enabled:
            try:
                if self._email_is_registered(email):
                    raise ValueError("Email already registered")
            except ValueError:
                raise  # re-raise our own ValueError
            except Exception as exc:
                logger.warning(
                    "Email pre-check failed for %s (will let Supabase decide): %s",
                    email, exc,
                )

        try:
            response = self._request_json(
                method="POST",
                path="/auth/v1/signup",
                body={
                    "email": payload.email.strip(),
                    "password": payload.password,
                    "data": {
                        "full_name": (payload.full_name or "").strip() or None,
                        "language_code": (payload.language_code or "").strip().lower() or None,
                    },
                },
            )
            return self._build_session_response(response)
        except ValueError as exc:
            if self._is_email_delivery_error(str(exc)):
                logger.warning(
                    "Signup confirmation email failed for %s; trying custom SMTP then admin API fallback.",
                    email,
                )
                # Try sending confirmation via our own SMTP (like Django)
                return self._sign_up_with_custom_smtp_or_admin(payload)
            raise  # already-formatted error from Supabase (e.g. "User already registered")
        except Exception as e:
            logger.error("Signup failed for %s: %s", payload.email, str(e), exc_info=True)
            raise

    def _is_email_delivery_error(self, message: str) -> bool:
        lowered = message.lower()
        return any(
            marker in lowered
            for marker in (
                "error sending confirmation email",
                "error sending email",
                "smtp",
                "email provider",
                "confirmation email",
            )
        )

    def _sign_up_with_custom_smtp_or_admin(
        self,
        payload: SignUpRequest,
    ) -> AuthSessionResponse:
        """When Supabase SMTP fails, try our custom SMTP (like Django).
        If custom SMTP is also not configured, fall back to admin API."""
        if not supabase_service.enabled:
            raise RuntimeError(
                "Email confirmation failed and Supabase service role is not configured."
            )

        email = payload.email.strip().lower()
        client = supabase_service._get_client()

        # If custom SMTP is configured, create user without confirmation,
        # then send our own styled confirmation email
        if email_service.enabled:
            try:
                client.auth.admin.create_user(
                    {
                        "email": email,
                        "password": payload.password,
                        "email_confirm": True,  # Auto-confirm since we handle email ourselves
                        "user_metadata": {
                            "full_name": (payload.full_name or "").strip() or None,
                            "language_code": (payload.language_code or "").strip().lower() or None,
                        },
                    }
                )
                # Send our own welcome/confirmation email
                confirmation_url = settings.auth_redirect_url or "http://127.0.0.1:8000/auth/callback"
                email_service.send_confirmation_email(
                    to_email=email,
                    confirmation_url=confirmation_url,
                )
                logger.info("Sent custom SMTP confirmation email to %s", email)
            except Exception as exc:
                logger.error("Custom SMTP signup fallback failed for %s: %s", email, exc, exc_info=True)
                raise RuntimeError("Could not create user after email delivery failure.") from exc

            return self.sign_in(SignInRequest(email=email, password=payload.password))

        # Fallback: create confirmed user via admin API without email
        return self._sign_up_without_email_confirmation(payload)

    def _sign_up_without_email_confirmation(
        self,
        payload: SignUpRequest,
    ) -> AuthSessionResponse:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Email confirmation failed and Supabase service role is not configured."
            )

        email = payload.email.strip().lower()
        client = supabase_service._get_client()
        try:
            client.auth.admin.create_user(
                {
                    "email": email,
                    "password": payload.password,
                    "email_confirm": True,
                    "user_metadata": {
                        "full_name": (payload.full_name or "").strip() or None,
                        "language_code": (payload.language_code or "").strip().lower()
                        or None,
                    },
                }
            )
        except Exception as exc:
            logger.error("Admin signup fallback failed for %s: %s", email, exc, exc_info=True)
            raise RuntimeError("Could not create user after email delivery failure.") from exc

        return self.sign_in(SignInRequest(email=email, password=payload.password))

    def _email_is_registered(self, email: str) -> bool:
        existing_profile = supabase_service.get_profile_by_email(email)
        if existing_profile:
            return True
        return supabase_service.auth_user_exists_by_email(email)

    def sign_in(self, payload: SignInRequest) -> AuthSessionResponse:
        response = self._request_json(
            method="POST",
            path="/auth/v1/token?grant_type=password",
            body={
                "email": payload.email.strip(),
                "password": payload.password,
            },
        )
        return self._build_session_response(response)

    def refresh_session(self, payload: RefreshSessionRequest) -> AuthSessionResponse:
        response = self._request_json(
            method="POST",
            path="/auth/v1/token?grant_type=refresh_token",
            body={"refresh_token": payload.refresh_token.strip()},
        )
        return self._build_session_response(response)

    def get_current_user(self, access_token: str) -> AuthenticatedUser:
        response = self._request_json(
            method="GET",
            path="/auth/v1/user",
            access_token=access_token,
        )
        user = self._map_authenticated_user(response)
        user = self._apply_persisted_role(user)
        self._safe_sync_profile(user=user)
        return user

    def sign_out(self, access_token: str) -> AuthMessageResponse:
        self._request_json(
            method="POST",
            path="/auth/v1/logout",
            access_token=access_token,
        )
        return AuthMessageResponse(message="Signed out.")

    def resend_confirmation_email(self, email: str) -> AuthMessageResponse:
        self._request_json(
            method="POST",
            path="/auth/v1/resend",
            body={
                "type": "signup",
                "email": email.strip(),
                "email_redirect_to": settings.auth_redirect_url,
            },
        )
        return AuthMessageResponse(message="Confirmation email sent.")

    def send_password_reset_email(self, email: str) -> AuthMessageResponse:
        # Note: redirect_to is intentionally omitted here.
        # Supabase rejects localhost/local IP redirect URLs.
        # The Supabase Dashboard "Redirect URLs" setting controls where the
        # password-reset link sends the user after clicking.
        body: dict[str, Any] = {"email": email.strip()}
        redirect_url = (settings.auth_redirect_url or "").strip()
        if redirect_url:
            body["redirect_to"] = redirect_url
        try:
            self._request_json(
                method="POST",
                path="/auth/v1/recover",
                body=body,
            )
        except (ValueError, Exception) as exc:
            logger.warning("Password reset via Supabase failed for %s: %s", email, exc)
            # Try sending via our custom SMTP (like Django)
            if email_service.enabled:
                reset_url = redirect_url or "http://127.0.0.1:8000/auth/callback"
                sent = email_service.send_password_reset_email(
                    to_email=email.strip(),
                    reset_url=reset_url,
                )
                if sent:
                    logger.info("Password reset email sent via custom SMTP to %s", email)
                    return AuthMessageResponse(message="Password reset email sent.")
            if isinstance(exc, ValueError):
                raise
            raise RuntimeError("Error sending recovery email") from exc
        return AuthMessageResponse(message="Password reset email sent.")

    def update_password(self, access_token: str, password: str) -> AuthMessageResponse:
        self._request_json(
            method="PUT",
            path="/auth/v1/user",
            access_token=access_token,
            body={"password": password},
        )
        return AuthMessageResponse(message="Password updated.")

    def update_user_metadata(self, access_token: str, data: dict[str, Any]) -> AuthUserResponse:
        response = self._request_json(
            method="PUT",
            path="/auth/v1/user",
            access_token=access_token,
            body={"data": data},
        )
        user = self._map_authenticated_user(response)
        user = self._apply_persisted_role(user)
        self._safe_sync_profile(user=user)
        return AuthUserResponse(
            id=user.id,
            email=user.email,
            full_name=user.full_name,
            email_confirmed=user.email_confirmed,
            role=user.role,
        )

    def _build_session_response(self, data: dict[str, Any]) -> AuthSessionResponse:
        user_payload = data.get("user")
        user: AuthenticatedUser | None = None
        
        if isinstance(user_payload, dict):
            user = self._map_authenticated_user(user_payload)
            user = self._apply_persisted_role(user)
            self._safe_sync_profile(user=user)

        requires_email_confirmation = data.get("requires_email_confirmation") == True
        if user and not user.email_confirmed:
            requires_email_confirmation = True
            
        access_token = self._string_or_none(data.get("access_token"))
        refresh_token = self._string_or_none(data.get("refresh_token"))
        token_type = self._string_or_none(data.get("token_type"))
        expires_in = self._int_or_none(data.get("expires_in"))

        if requires_email_confirmation:
            access_token = None
            refresh_token = None
            token_type = None
            expires_in = None

        return AuthSessionResponse(
            access_token=access_token,
            refresh_token=refresh_token,
            expires_in=expires_in,
            token_type=token_type,
            user=AuthUserResponse(
                id=user.id,
                email=user.email,
                full_name=user.full_name,
                email_confirmed=user.email_confirmed,
                role=user.role,
            ) if user else None,
            requires_email_confirmation=requires_email_confirmation,
        )

    def _map_authenticated_user(self, data: dict[str, Any]) -> AuthenticatedUser:
        metadata = data.get("user_metadata")
        if not isinstance(metadata, dict):
            metadata = data.get("raw_user_meta_data")
        if not isinstance(metadata, dict):
            metadata = {}

        user_id = self._string_or_none(data.get("id"))
        if user_id is None:
            raise RuntimeError("Supabase auth returned a user without an id.")

        return AuthenticatedUser(
            id=user_id,
            email=self._string_or_none(data.get("email")),
            full_name=str(metadata.get("full_name") or "").strip() or None,
            email_confirmed=self._string_or_none(data.get("email_confirmed_at")) is not None,
            role=self._normalize_role(metadata.get("role")),
        )

    def _normalize_role(self, value: Any) -> str:
        role = str(value or "user").strip().lower()
        return role if role in VALID_ROLES else "user"

    def _apply_persisted_role(self, user: AuthenticatedUser) -> AuthenticatedUser:
        role = self._normalize_role(user.role)

        if user.email and settings.superadmin_emails:
            superadmin_list = [
                e.strip().lower()
                for e in settings.superadmin_emails.split(",")
                if e.strip()
            ]
            if user.email.strip().lower() in superadmin_list:
                role = "superadmin"
                return AuthenticatedUser(
                    id=user.id,
                    email=user.email,
                    full_name=user.full_name,
                    email_confirmed=user.email_confirmed,
                    role=role,
                )

        if supabase_service.enabled:
            try:
                profile = supabase_service.get_profile(user_id=user.id)
                role = self._normalize_role(profile.get("role"))
            except Exception as exc:
                logger.debug("Could not read profile role for %s: %s", user.id, exc)

        return AuthenticatedUser(
            id=user.id,
            email=user.email,
            full_name=user.full_name,
            email_confirmed=user.email_confirmed,
            role=role,
        )

    def _sync_profile(self, *, user: AuthenticatedUser) -> None:
        if not supabase_service.enabled:
            return

        role = self._normalize_role(user.role)
        if user.email and settings.superadmin_emails:
            superadmin_list = [e.strip().lower() for e in settings.superadmin_emails.split(",") if e.strip()]
            if user.email.strip().lower() in superadmin_list:
                role = "superadmin"

        supabase_service.upsert_profile(
            user_id=user.id,
            payload={
                "email": user.email,
                "full_name": user.full_name,
                "role": role,
            },
        )

    def _safe_sync_profile(self, *, user: AuthenticatedUser) -> None:
        try:
            self._sync_profile(user=user)
        except Exception as exc:
            logger.warning("Profile sync skipped for user %s: %s", user.id, exc)

    def _request_json(
        self,
        *,
        method: str,
        path: str,
        body: dict[str, Any] | None = None,
        access_token: str | None = None,
    ) -> dict[str, Any]:
        if not settings.supabase_url or not settings.supabase_anon_key:
            raise RuntimeError(
                "SUPABASE_URL and SUPABASE_ANON_KEY are required for backend auth."
            )

        headers = {
            "apikey": settings.supabase_anon_key,
            "Accept": "application/json",
        }
        raw_body: bytes | None = None
        if body is not None:
            headers["Content-Type"] = "application/json"
            raw_body = json.dumps(self._compact(body)).encode("utf-8")
        if access_token:
            headers["Authorization"] = f"Bearer {access_token}"

        req = request.Request(
            url=f"{settings.supabase_url.rstrip('/')}{path}",
            data=raw_body,
            headers=headers,
            method=method,
        )

        try:
            with request.urlopen(req, timeout=20) as response:
                payload = response.read().decode("utf-8").strip()
        except error.HTTPError as exc:
            raw_error = exc.read().decode("utf-8", errors="replace")
            raise ValueError(self._extract_error_message(raw_error)) from exc
        except error.URLError as exc:
            raise RuntimeError(f"Could not reach Supabase auth: {exc.reason}") from exc

        if not payload:
            return {}

        decoded = json.loads(payload)
        if not isinstance(decoded, dict):
            raise RuntimeError("Supabase auth returned an invalid JSON payload.")
        return decoded

    def _extract_error_message(self, raw_error: str) -> str:
        try:
            decoded = json.loads(raw_error)
        except json.JSONDecodeError:
            return raw_error.strip() or "Supabase auth request failed."

        if isinstance(decoded, dict):
            for key in ("msg", "message", "error_description", "error"):
                value = decoded.get(key)
                if isinstance(value, str) and value.strip():
                    return value.strip()

        return raw_error.strip() or "Supabase auth request failed."

    def _compact(self, value: Any) -> Any:
        if isinstance(value, dict):
            return {key: self._compact(item) for key, item in value.items() if item is not None}
        if isinstance(value, list):
            return [self._compact(item) for item in value]
        return value

    def _string_or_none(self, value: Any) -> str | None:
        if isinstance(value, str) and value.strip():
            return value.strip()
        return None

    def _int_or_none(self, value: Any) -> int | None:
        try:
            return int(value)
        except (TypeError, ValueError):
            return None


auth_service = AuthService()
