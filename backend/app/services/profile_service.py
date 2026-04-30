from app.schemas.profile import (
    ProfileDetailsUpdateRequest,
    ProfileNameUpdateRequest,
    ProfileResponse,
)
from app.services.supabase_service import supabase_service


class ProfileService:
    def ensure_profile(
        self,
        *,
        user_id: str,
        email: str | None = None,
        full_name: str | None = None,
    ) -> ProfileResponse:
        self._ensure_enabled()
        profile = supabase_service.upsert_profile(
            user_id=user_id,
            payload={
                "email": email,
                "full_name": (full_name or "").strip() or None,
            },
        )
        details = self._ensure_profile_details(user_id=user_id, full_name=full_name)
        return self._map_profile(profile, details)

    def get_profile(
        self,
        *,
        user_id: str,
        email: str | None = None,
        full_name: str | None = None,
    ) -> ProfileResponse:
        self._ensure_enabled()
        try:
            profile = supabase_service.get_profile(user_id=user_id)
        except ValueError:
            return self.ensure_profile(user_id=user_id, email=email, full_name=full_name)

        details = self._ensure_profile_details(
            user_id=user_id,
            full_name=profile.get("full_name") or full_name,
        )
        return self._map_profile(profile, details)

    def update_full_name(
        self,
        *,
        user_id: str,
        email: str | None,
        payload: ProfileNameUpdateRequest,
        access_token: str | None = None,
    ) -> ProfileResponse:
        self._ensure_enabled()
        full_name = payload.full_name.strip()

        # Update Auth metadata to prevent sync overwrites
        if access_token:
            from app.services.auth_service import auth_service
            try:
                auth_service.update_user_metadata(
                    access_token=access_token,
                    data={"full_name": full_name},
                )
            except Exception:
                # Fallback if metadata update fails (not critical for DB update)
                pass

        profile = supabase_service.upsert_profile(
            user_id=user_id,
            payload={
                "email": email,
                "full_name": full_name,
            },
        )
        details = self._ensure_profile_details(user_id=user_id, full_name=full_name)
        return self._map_profile(profile, details)

    def update_details(
        self,
        *,
        user_id: str,
        email: str | None,
        payload: ProfileDetailsUpdateRequest,
    ) -> ProfileResponse:
        self._ensure_enabled()
        profile = supabase_service.upsert_profile(user_id=user_id, payload={"email": email})
        details = supabase_service.upsert_profile_details(
            user_id=user_id,
            payload={
                "first_name": self._clean(payload.first_name),
                "last_name": self._clean(payload.last_name),
                "phone": self._clean(payload.phone),
                "birth_date": self._clean(payload.birth_date),
                "university": self._clean(payload.university),
                "faculty": self._clean(payload.faculty),
                "course": self._clean(payload.course),
                "bio": self._clean(payload.bio),
                "avatar_preset_id": self._clean(payload.avatar_preset_id) or "orbit",
                "custom_avatar_path": self._clean(payload.custom_avatar_path),
            },
        )
        return self._map_profile(profile, details)

    def _ensure_profile_details(self, *, user_id: str, full_name: str | None = None) -> dict:
        details = supabase_service.get_profile_details(user_id=user_id)
        if details:
            return details

        parts = [part for part in (full_name or "").strip().split() if part]
        first_name = parts[0] if parts else None
        last_name = " ".join(parts[1:]) or None
        return supabase_service.upsert_profile_details(
            user_id=user_id,
            payload={
                "first_name": first_name,
                "last_name": last_name,
                "avatar_preset_id": "orbit",
            },
        )

    def _map_profile(self, item: dict, details: dict | None = None) -> ProfileResponse:
        details = details or {}
        return ProfileResponse(
            id=str(item["id"]),
            email=item.get("email"),
            full_name=item.get("full_name"),
            first_name=details.get("first_name"),
            last_name=details.get("last_name"),
            phone=details.get("phone"),
            birth_date=details.get("birth_date"),
            university=details.get("university"),
            faculty=details.get("faculty"),
            course=details.get("course"),
            bio=details.get("bio"),
            avatar_preset_id=details.get("avatar_preset_id"),
            custom_avatar_path=details.get("custom_avatar_path"),
            language_code=item.get("language_code"),
            theme_mode=item.get("theme_mode"),
            notifications_enabled=item.get("notifications_enabled"),
            role=item.get("role"),
            plan_code=item.get("plan_code"),
            subscription_status=item.get("subscription_status"),
            created_at=item.get("created_at"),
            updated_at=item.get("updated_at"),
        )

    def _clean(self, value: str | None) -> str | None:
        cleaned = (value or "").strip()
        return cleaned or None

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


profile_service = ProfileService()
