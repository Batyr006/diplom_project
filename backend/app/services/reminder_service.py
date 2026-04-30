from datetime import datetime, timedelta, timezone

from app.schemas.reminder import (
    ReminderCreateRequest,
    ReminderDispatchResponse,
    ReminderPreferencesResponse,
    ReminderPreferencesUpdateRequest,
    ReminderResponse,
    ReminderUpdateRequest,
)
from app.services.push_service import push_service
from app.services.supabase_service import supabase_service


class ReminderService:
    def list_reminders(self, user_id: str) -> list[ReminderResponse]:
        self._ensure_enabled()
        return [
            self._map_reminder(item)
            for item in supabase_service.list_reminders(user_id=user_id)
        ]

    def get_preferences(self, user_id: str) -> ReminderPreferencesResponse:
        self._ensure_enabled()
        return self._map_preferences(
            supabase_service.get_reminder_preferences(user_id=user_id)
        )

    def update_preferences(
        self,
        *,
        user_id: str,
        payload: ReminderPreferencesUpdateRequest,
    ) -> ReminderPreferencesResponse:
        self._ensure_enabled()
        self._validate_preferences(payload)
        return self._map_preferences(
            supabase_service.upsert_reminder_preferences(
                user_id=user_id,
                payload={
                    "default_review_time": payload.default_review_time.strip(),
                    "default_manual_days": payload.default_manual_days,
                    "default_after_failed_days": payload.default_after_failed_days,
                    "default_after_passed_days": payload.default_after_passed_days,
                    "default_max_attempts": payload.default_max_attempts,
                },
            )
        )

    def create_reminder(self, *, user_id: str, payload: ReminderCreateRequest) -> ReminderResponse:
        self._ensure_enabled()
        topic_title = payload.topic_title.strip()
        if not topic_title:
            raise ValueError("Reminder topic title cannot be empty.")

        return self._map_reminder(
            supabase_service.create_reminder(
                user_id=user_id,
                payload={
                    "subject_id": payload.subject_id,
                    "subject_title": payload.subject_title,
                    "topic_id": payload.topic_id,
                    "topic_title": topic_title,
                    "due_at": payload.due_at,
                    "source_type": payload.source_type,
                    "status": payload.status,
                    "outcome": payload.outcome,
                    "max_attempts": payload.max_attempts,
                    "attempts_used": payload.attempts_used,
                    "last_quiz_percent": payload.last_quiz_percent,
                    "repeat_enabled": payload.repeat_enabled,
                    "repeat_days": self._normalize_repeat_days(payload.repeat_days),
                    "deleted_at": payload.deleted_at,
                },
            )
        )

    def update_reminder(
        self,
        *,
        user_id: str,
        reminder_id: str,
        payload: ReminderUpdateRequest,
    ) -> ReminderResponse:
        self._ensure_enabled()
        topic_title = payload.topic_title.strip()
        if not topic_title:
            raise ValueError("Reminder topic title cannot be empty.")

        return self._map_reminder(
            supabase_service.update_reminder(
                user_id=user_id,
                reminder_id=reminder_id,
                payload={
                    "subject_id": payload.subject_id,
                    "subject_title": payload.subject_title,
                    "topic_id": payload.topic_id,
                    "topic_title": topic_title,
                    "due_at": payload.due_at,
                    "source_type": payload.source_type,
                    "status": payload.status,
                    "outcome": payload.outcome,
                    "max_attempts": payload.max_attempts,
                    "attempts_used": payload.attempts_used,
                    "last_quiz_percent": payload.last_quiz_percent,
                    "repeat_enabled": payload.repeat_enabled,
                    "repeat_days": self._normalize_repeat_days(payload.repeat_days),
                    "deleted_at": payload.deleted_at,
                    "updated_at": payload.updated_at,
                },
            )
        )

    def dispatch_due_reminders(self) -> ReminderDispatchResponse:
        self._ensure_enabled()
        if not push_service.enabled:
            raise RuntimeError(
                "Firebase push is disabled. Set FIREBASE_CREDENTIALS_PATH in backend/.env."
            )

        now = datetime.now(timezone.utc)
        processed = 0
        sent = 0
        skipped = 0

        for item in supabase_service.list_due_reminders(now_iso=now.isoformat()):
            due_at = self._parse_datetime(item.get("due_at"))
            last_notified_at = self._parse_datetime(item.get("last_notified_at"))
            if due_at is None:
                skipped += 1
                continue
            if last_notified_at is not None and last_notified_at >= due_at:
                skipped += 1
                continue

            processed += 1
            sent_count = push_service.send_to_user(
                str(item["user_id"]),
                "Напоминание",
                str(item.get("topic_title") or "Пора повторить материал"),
                {
                    "type": "reminder",
                    "reminder_id": str(item["id"]),
                    "due_at": str(item["due_at"]),
                },
            )
            if sent_count <= 0:
                skipped += 1
                continue

            sent += sent_count
            supabase_service.mark_reminder_notified(
                user_id=str(item["user_id"]),
                reminder_id=str(item["id"]),
                notified_at=now.isoformat(),
                next_due_at=self._next_repeat_due_at(item, now),
            )

        return ReminderDispatchResponse(processed=processed, sent=sent, skipped=skipped)

    def _map_reminder(self, item: dict) -> ReminderResponse:
        return ReminderResponse(
            id=str(item["id"]),
            subject_id=item.get("subject_id"),
            subject_title=str(item.get("subject_title") or ""),
            topic_id=item.get("topic_id"),
            topic_title=str(item.get("topic_title") or ""),
            due_at=str(item["due_at"]),
            source_type=str(item["source_type"]),
            status=str(item["status"]),
            outcome=str(item["outcome"]),
            max_attempts=int(item.get("max_attempts") or 0),
            attempts_used=int(item.get("attempts_used") or 0),
            last_quiz_percent=item.get("last_quiz_percent"),
            repeat_enabled=bool(item.get("repeat_enabled") or False),
            repeat_days=self._normalize_repeat_days(item.get("repeat_days") or []),
            created_at=str(item["created_at"]),
            deleted_at=item.get("deleted_at"),
            last_notified_at=item.get("last_notified_at"),
        )

    def _map_preferences(self, item: dict) -> ReminderPreferencesResponse:
        return ReminderPreferencesResponse(
            default_review_time=str(item.get("default_review_time") or "18:00"),
            default_manual_days=int(item.get("default_manual_days") or 1),
            default_after_failed_days=int(item.get("default_after_failed_days") or 1),
            default_after_passed_days=int(item.get("default_after_passed_days") or 5),
            default_max_attempts=int(item.get("default_max_attempts") or 5),
        )

    def _validate_preferences(self, payload: ReminderPreferencesUpdateRequest) -> None:
        if not self._valid_time(payload.default_review_time):
            raise ValueError("Default review time must use HH:MM format.")
        values = [
            payload.default_manual_days,
            payload.default_after_failed_days,
            payload.default_after_passed_days,
            payload.default_max_attempts,
        ]
        if any(value <= 0 for value in values):
            raise ValueError("Reminder preference numbers must be positive.")

    def _normalize_repeat_days(self, raw: object) -> list[int]:
        if not isinstance(raw, list):
            return []
        days: set[int] = set()
        for item in raw:
            try:
                day = int(item)
            except (TypeError, ValueError):
                continue
            if 0 <= day <= 6:
                days.add(day)
        return sorted(days)

    def _next_repeat_due_at(self, item: dict, now: datetime) -> str | None:
        if not bool(item.get("repeat_enabled") or False):
            return None
        repeat_days = self._normalize_repeat_days(item.get("repeat_days") or [])
        if not repeat_days:
            return None

        due_at = self._parse_datetime(item.get("due_at")) or now
        target_hour = due_at.hour
        target_minute = due_at.minute
        for offset in range(1, 8):
            candidate_date = now + timedelta(days=offset)
            app_weekday = candidate_date.weekday() + 1
            if app_weekday == 7:
                app_weekday = 0
            if app_weekday not in repeat_days:
                continue
            candidate = datetime(
                candidate_date.year,
                candidate_date.month,
                candidate_date.day,
                target_hour,
                target_minute,
                tzinfo=timezone.utc,
            )
            if candidate > now:
                return candidate.isoformat()
        return None

    def _parse_datetime(self, raw: object) -> datetime | None:
        if raw is None:
            return None
        value = str(raw).strip()
        if not value:
            return None
        if value.endswith("Z"):
            value = f"{value[:-1]}+00:00"
        try:
            parsed = datetime.fromisoformat(value)
        except ValueError:
            return None
        if parsed.tzinfo is None:
            return parsed.replace(tzinfo=timezone.utc)
        return parsed.astimezone(timezone.utc)

    def _valid_time(self, value: str) -> bool:
        parts = value.strip().split(":")
        if len(parts) != 2:
            return False
        try:
            hour = int(parts[0])
            minute = int(parts[1])
        except ValueError:
            return False
        return 0 <= hour <= 23 and 0 <= minute <= 59

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


reminder_service = ReminderService()
