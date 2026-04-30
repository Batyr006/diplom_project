from app.schemas.settings import SettingsResponse, SettingsUpdateRequest
from app.services.supabase_service import supabase_service


class SettingsService:
    def get_settings(
        self,
        *,
        user_id: str,
        email: str | None = None,
        full_name: str | None = None,
    ) -> SettingsResponse:
        self._ensure_enabled()
        try:
            profile = supabase_service.get_profile(user_id=user_id)
        except ValueError:
            profile = supabase_service.upsert_profile(
                user_id=user_id,
                payload={
                    "email": email,
                    "full_name": full_name,
                },
            )
        user_settings = supabase_service.get_user_settings(user_id=user_id)
        if not user_settings:
            user_settings = supabase_service.upsert_user_settings(
                user_id=user_id,
                payload={
                    "language_code": profile.get("language_code") or "ru",
                    "theme_mode": profile.get("theme_mode") or "system",
                    "notifications_enabled": profile.get("notifications_enabled", True),
                },
            )
        return SettingsResponse(
            language_code=str(user_settings.get("language_code") or "ru"),
            theme_mode=str(user_settings.get("theme_mode") or "system"),
            notifications_enabled=bool(user_settings.get("notifications_enabled", True)),
        )

    def update_settings(
        self,
        *,
        user_id: str,
        email: str | None,
        payload: SettingsUpdateRequest,
    ) -> SettingsResponse:
        self._ensure_enabled()
        supabase_service.upsert_profile(
            user_id=user_id,
            payload={
                "email": email,
                "language_code": payload.language_code.strip().lower(),
                "theme_mode": payload.theme_mode.strip().lower(),
                "notifications_enabled": payload.notifications_enabled,
            },
        )
        user_settings = supabase_service.upsert_user_settings(
            user_id=user_id,
            payload={
                "language_code": payload.language_code.strip().lower(),
                "theme_mode": payload.theme_mode.strip().lower(),
                "notifications_enabled": payload.notifications_enabled,
            },
        )
        return SettingsResponse(
            language_code=str(user_settings.get("language_code") or "ru"),
            theme_mode=str(user_settings.get("theme_mode") or "system"),
            notifications_enabled=bool(user_settings.get("notifications_enabled", True)),
        )

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


settings_service = SettingsService()
