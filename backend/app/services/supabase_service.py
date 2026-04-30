from datetime import datetime, timezone
import re

from supabase import Client, create_client

from app.core.config import settings
from app.schemas.quiz import SubmittedQuizAnswer
from app.schemas.syllabus import TopicCandidate


class SupabaseService:
    def __init__(self) -> None:
        self._client: Client | None = None

    @property
    def enabled(self) -> bool:
        return settings.persistence_enabled

    def _get_client(self) -> Client:
        if not self.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY."
            )
        if self._client is None:
            self._client = create_client(
                settings.supabase_url,
                settings.supabase_service_role_key,
            )
        return self._client

    def get_syllabus_persistence_mode(self) -> str:
        return "legacy"

    def is_legacy_syllabus_mode(self) -> bool:
        return True

    def upload_syllabus_file(
        self,
        *,
        user_id: str,
        subject_id: str,
        file_name: str,
        content: bytes,
    ) -> str:
        client = self._get_client()
        storage_path = self._build_storage_path(
            user_id=user_id,
            subject_id=subject_id,
            file_name=file_name,
        )
        client.storage.from_(settings.supabase_storage_bucket).upload(
            storage_path,
            content,
            {"content-type": self._guess_content_type(file_name)},
        )
        return storage_path

    def deactivate_previous_active_syllabuses(self, *, subject_id: str) -> None:
        client = self._get_client()
        (
            client.table("syllabus_files")
            .update({"is_active": False})
            .eq("subject_id", subject_id)
            .eq("is_active", True)
            .execute()
        )

    def deactivate_previous_active_syllabus_uploads(self, *, subject_id: str) -> None:
        self.deactivate_previous_active_syllabuses(subject_id=subject_id)

    def count_active_syllabuses_excluding_subject(
        self,
        *,
        user_id: str,
        subject_id: str,
    ) -> int:
        client = self._get_client()
        response = (
            client.table("syllabus_files")
            .select("id")
            .eq("user_id", user_id)
            .eq("is_active", True)
            .neq("status", "deleted")
            .neq("subject_id", subject_id)
            .execute()
        )
        return len(response.data or [])

    def count_active_syllabus_uploads_excluding_subject(
        self,
        *,
        user_id: str,
        subject_id: str,
    ) -> int:
        return self.count_active_syllabuses_excluding_subject(
            user_id=user_id,
            subject_id=subject_id,
        )

    def create_syllabus_record(
        self,
        *,
        user_id: str,
        subject_id: str,
        file_name: str,
        storage_path: str,
        size_bytes: int,
    ) -> dict:
        client = self._get_client()
        response = (
            client.table("syllabus_files")
            .insert(
                {
                    "user_id": user_id,
                    "subject_id": subject_id,
                    "file_name": file_name,
                    "storage_path": storage_path,
                    "size_bytes": size_bytes,
                    "status": "processing",
                    "is_active": True,
                    "topics_json": [],
                    "extraction_success": False,
                    "error_message": None,
                }
            )
            .execute()
        )
        data = response.data or []
        if not data:
            raise RuntimeError("Could not create syllabus_files record in Supabase.")
        return self._normalize_legacy_syllabus_record(data[0])

    def create_syllabus_upload(
        self,
        *,
        user_id: str,
        subject_id: str,
        file_name: str,
        storage_path: str,
        size_bytes: int,
    ) -> dict:
        return self.create_syllabus_record(
            user_id=user_id,
            subject_id=subject_id,
            file_name=file_name,
            storage_path=storage_path,
            size_bytes=size_bytes,
        )

    def replace_syllabus_candidate_topics(
        self,
        *,
        upload_id: str,
        user_id: str,
        subject_id: str,
        topics: list[TopicCandidate],
    ) -> None:
        client = self._get_client()
        rows = self._serialize_legacy_candidate_topics(upload_id=upload_id, topics=topics)
        (
            client.table("syllabus_files")
            .update({"topics_json": rows})
            .eq("id", upload_id)
            .eq("user_id", user_id)
            .eq("subject_id", subject_id)
            .execute()
        )

    def update_syllabus_record_success(
        self,
        *,
        record_id: str,
        extracted_text: str,
        topics: list[TopicCandidate],
    ) -> None:
        client = self._get_client()
        (
            client.table("syllabus_files")
            .update(
                {
                    "status": "ready",
                    "extraction_success": True,
                    "error_message": None,
                    "extracted_text": extracted_text,
                    "topics_json": self._serialize_legacy_candidate_topics(
                        upload_id=record_id,
                        topics=topics,
                    ),
                }
            )
            .eq("id", record_id)
            .execute()
        )

    def update_syllabus_upload_success(
        self,
        *,
        upload_id: str,
        user_id: str,
        subject_id: str,
        extracted_text: str,
        topics: list[TopicCandidate],
    ) -> None:
        self.update_syllabus_record_success(
            record_id=upload_id,
            extracted_text=extracted_text,
            topics=topics,
        )

    def update_syllabus_record_failure(
        self,
        *,
        record_id: str,
        error_message: str,
        extracted_text: str | None = None,
    ) -> None:
        client = self._get_client()
        payload = {
            "status": "failed",
            "extraction_success": False,
            "error_message": error_message,
        }
        if extracted_text is not None:
            payload["extracted_text"] = extracted_text
        client.table("syllabus_files").update(payload).eq("id", record_id).execute()

    def update_syllabus_upload_failure(
        self,
        *,
        upload_id: str,
        error_message: str,
        extracted_text: str | None = None,
    ) -> None:
        self.update_syllabus_record_failure(
            record_id=upload_id,
            error_message=error_message,
            extracted_text=extracted_text,
        )

    def get_syllabus_record(self, record_id: str, *, user_id: str | None = None) -> dict:
        client = self._get_client()
        query = client.table("syllabus_files").select("*").eq("id", record_id)
        if user_id:
            query = query.eq("user_id", user_id)
        response = query.limit(1).execute()
        data = response.data or []
        if not data:
            raise ValueError("Syllabus record was not found.")
        return self._normalize_legacy_syllabus_record(data[0])

    def get_syllabus_upload(self, upload_id: str, *, user_id: str | None = None) -> dict:
        return self.get_syllabus_record(upload_id, user_id=user_id)

    def list_syllabus_records_by_subject(self, subject_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("syllabus_files")
            .select("*")
            .eq("subject_id", subject_id)
            .neq("status", "deleted")
            .order("created_at", desc=True)
            .execute()
        )
        return [self._normalize_legacy_syllabus_record(row) for row in response.data or []]

    def list_syllabus_records_by_user(self, user_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("syllabus_files")
            .select("*")
            .eq("user_id", user_id)
            .neq("status", "deleted")
            .order("created_at", desc=True)
            .execute()
        )
        return [self._normalize_legacy_syllabus_record(row) for row in response.data or []]

    def list_syllabus_uploads_by_subject(self, subject_id: str) -> list[dict]:
        return self.list_syllabus_records_by_subject(subject_id)

    def list_syllabus_candidate_topics(self, *, upload_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("syllabus_files")
            .select("id, topics_json")
            .eq("id", upload_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        if not data:
            return []
        return self._deserialize_legacy_candidate_topics(
            upload_id=upload_id,
            raw_topics=data[0].get("topics_json"),
        )

    def mark_syllabus_candidate_topics_selected(
        self,
        *,
        upload_id: str,
        selected_titles: list[str],
    ) -> None:
        normalized_selected = {title.strip().lower() for title in selected_titles if title.strip()}
        rows = self.list_syllabus_candidate_topics(upload_id=upload_id)
        now = datetime.now(timezone.utc).isoformat()
        for row in rows:
            title = str(row.get("title") or "").strip()
            is_imported = bool(row.get("is_imported"))
            is_selected = is_imported or title.lower() in normalized_selected
            row["is_selected"] = is_selected
            row["selected_at"] = row.get("selected_at") or now if is_selected else None
        self._update_legacy_candidate_topics(upload_id=upload_id, rows=rows)

    def mark_syllabus_candidate_topics_imported(
        self,
        *,
        upload_id: str,
        title_to_topic_id: dict[str, str],
    ) -> None:
        normalized = {
            title.strip().lower(): topic_id
            for title, topic_id in title_to_topic_id.items()
            if title.strip() and topic_id
        }
        rows = self.list_syllabus_candidate_topics(upload_id=upload_id)
        now = datetime.now(timezone.utc).isoformat()
        for row in rows:
            title = str(row.get("title") or "").strip()
            topic_id = normalized.get(title.lower())
            if not topic_id:
                continue
            row["is_selected"] = True
            row["is_imported"] = True
            row["selected_at"] = row.get("selected_at") or now
            row["imported_topic_id"] = topic_id
            row["imported_at"] = now
        self._update_legacy_candidate_topics(upload_id=upload_id, rows=rows)

    def delete_syllabus_record(
        self,
        *,
        user_id: str,
        record_id: str,
        delete_imported_topics: bool,
    ) -> None:
        client = self._get_client()
        record = self.get_syllabus_record(record_id, user_id=user_id)
        storage_path = str(record.get("storage_path") or "").strip()

        if delete_imported_topics:
            client.table("topics").delete().eq("source_file_id", record_id).execute()

        if storage_path:
            client.storage.from_(settings.supabase_storage_bucket).remove([storage_path])

        client.table("syllabus_files").delete().eq("id", record_id).eq("user_id", user_id).execute()

    def delete_syllabus_upload(
        self,
        *,
        user_id: str,
        upload_id: str,
        delete_imported_topics: bool,
    ) -> None:
        self.delete_syllabus_record(
            user_id=user_id,
            record_id=upload_id,
            delete_imported_topics=delete_imported_topics,
        )

    def create_quiz_attempt(
        self,
        *,
        user_id: str,
        subject_id: str,
        topic_id: str,
        difficulty: str,
        total_questions: int,
        correct_answers: int,
        percent: int,
    ) -> str:
        client = self._get_client()
        response = (
            client.table("quiz_attempts")
            .insert(
                {
                    "user_id": user_id,
                    "subject_id": subject_id,
                    "topic_id": topic_id,
                    "difficulty": difficulty,
                    "total_questions": total_questions,
                    "correct_answers": correct_answers,
                    "percent": percent,
                }
            )
            .execute()
        )
        data = response.data or []
        if not data:
            raise RuntimeError("Could not create quiz attempt in Supabase.")
        return str(data[0]["id"])

    def insert_quiz_attempt_answers(
        self,
        *,
        attempt_id: str,
        answers: list[SubmittedQuizAnswer],
    ) -> None:
        if not answers:
            return

        client = self._get_client()
        rows = [
            {
                "attempt_id": attempt_id,
                "question_order": answer.question_order,
                "question_text": answer.question_text,
                "options_json": answer.options,
                "selected_index": answer.selected_index,
                "correct_index": answer.correct_index,
                "is_correct": answer.selected_index == answer.correct_index,
            }
            for answer in answers
        ]
        client.table("quiz_attempt_answers").insert(rows).execute()

    def list_subjects(self, *, user_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("subjects")
            .select("*")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return response.data or []

    def create_subject(self, *, user_id: str, title: str) -> dict:
        client = self._get_client()
        response = (
            client.table("subjects")
            .insert({"user_id": user_id, "title": title})
            .execute()
        )
        data = response.data or []
        if not data:
            raise RuntimeError("Could not create subject in Supabase.")
        return data[0]

    def get_subject_for_user(self, *, user_id: str, subject_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("subjects")
            .select("*")
            .eq("id", subject_id)
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Subject was not found.")
        return data[0]

    def update_subject(self, *, user_id: str, subject_id: str, title: str) -> dict:
        client = self._get_client()
        response = (
            client.table("subjects")
            .update({"title": title})
            .eq("id", subject_id)
            .eq("user_id", user_id)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Subject was not found.")
        return data[0]

    def delete_subject(self, *, user_id: str, subject_id: str) -> None:
        client = self._get_client()
        self.get_subject_for_user(user_id=user_id, subject_id=subject_id)
        client.table("subjects").delete().eq("id", subject_id).eq("user_id", user_id).execute()

    def list_topics_by_subject(self, *, user_id: str, subject_id: str) -> list[dict]:
        client = self._get_client()
        self.get_subject_for_user(user_id=user_id, subject_id=subject_id)
        response = (
            client.table("topics")
            .select("*")
            .eq("subject_id", subject_id)
            .order("created_at", desc=False)
            .execute()
        )
        return response.data or []

    def create_topic(
        self,
        *,
        user_id: str,
        subject_id: str,
        title: str,
        source_type: str,
        source_file_id: str | None,
        source_upload_id: str | None = None,
    ) -> dict:
        client = self._get_client()
        self.get_subject_for_user(user_id=user_id, subject_id=subject_id)
        response = (
            client.table("topics")
            .insert(
                {
                    "subject_id": subject_id,
                    "title": title,
                    "source_type": source_type,
                    "source_file_id": source_file_id,
                }
            )
            .execute()
        )
        data = response.data or []
        if not data:
            raise RuntimeError("Could not create topic in Supabase.")
        if source_type == "syllabus" and source_file_id:
            self.mark_syllabus_candidate_topics_imported(
                upload_id=source_file_id,
                title_to_topic_id={title: str(data[0]["id"])},
            )
        return data[0]

    def get_topic_for_user(self, *, user_id: str, topic_id: str) -> dict:
        client = self._get_client()
        response = client.table("topics").select("*").eq("id", topic_id).limit(1).execute()
        data = response.data or []
        if not data:
            raise ValueError("Topic was not found.")

        topic = data[0]
        self.get_subject_for_user(user_id=user_id, subject_id=str(topic["subject_id"]))
        return topic

    def update_topic(self, *, user_id: str, topic_id: str, title: str) -> dict:
        client = self._get_client()
        self.get_topic_for_user(user_id=user_id, topic_id=topic_id)
        response = client.table("topics").update({"title": title}).eq("id", topic_id).execute()
        data = response.data or []
        if not data:
            raise ValueError("Topic was not found.")
        return data[0]

    def delete_topic(self, *, user_id: str, topic_id: str) -> None:
        client = self._get_client()
        self.get_topic_for_user(user_id=user_id, topic_id=topic_id)
        client.table("topics").delete().eq("id", topic_id).execute()

    def list_reminders(self, *, user_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("reminders")
            .select("*")
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return response.data or []

    def create_reminder(self, *, user_id: str, payload: dict) -> dict:
        client = self._get_client()
        response = client.table("reminders").insert({"user_id": user_id, **payload}).execute()
        data = response.data or []
        if not data:
            raise RuntimeError("Could not create reminder in Supabase.")
        return data[0]

    def get_reminder_for_user(self, *, user_id: str, reminder_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("reminders")
            .select("*")
            .eq("id", reminder_id)
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Reminder was not found.")
        return data[0]

    def update_reminder(self, *, user_id: str, reminder_id: str, payload: dict) -> dict:
        client = self._get_client()
        self.get_reminder_for_user(user_id=user_id, reminder_id=reminder_id)
        response = (
            client.table("reminders")
            .update(payload)
            .eq("id", reminder_id)
            .eq("user_id", user_id)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Reminder was not found.")
        return data[0]

    def list_due_reminders(self, *, now_iso: str, limit: int = 100) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("reminders")
            .select("*")
            .eq("status", "active")
            .lte("due_at", now_iso)
            .order("due_at", desc=False)
            .limit(limit)
            .execute()
        )
        return response.data or []

    def mark_reminder_notified(
        self,
        *,
        user_id: str,
        reminder_id: str,
        notified_at: str,
        next_due_at: str | None = None,
    ) -> dict:
        client = self._get_client()
        payload = {
            "last_notified_at": notified_at,
            "updated_at": notified_at,
        }
        if next_due_at is not None:
            payload["due_at"] = next_due_at

        response = (
            client.table("reminders")
            .update(payload)
            .eq("id", reminder_id)
            .eq("user_id", user_id)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Reminder was not found.")
        return data[0]

    def get_reminder_preferences(self, *, user_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("reminder_preferences")
            .select("*")
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        if data:
            return data[0]
        return self.upsert_reminder_preferences(user_id=user_id, payload={})

    def upsert_reminder_preferences(self, *, user_id: str, payload: dict) -> dict:
        client = self._get_client()
        clean_payload = {
            "user_id": user_id,
            **{key: value for key, value in payload.items() if value is not None},
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }
        response = (
            client.table("reminder_preferences")
            .upsert(clean_payload, on_conflict="user_id")
            .execute()
        )
        data = response.data or []
        return data[0] if data else self.get_reminder_preferences(user_id=user_id)

    def list_quiz_attempts(self, *, user_id: str) -> list[dict]:
        client = self._get_client()
        response = (
            client.table("quiz_attempts")
            .select(
                "id, subject_id, topic_id, difficulty, total_questions, correct_answers, percent, created_at, subjects(title), topics(title)"
            )
            .eq("user_id", user_id)
            .order("created_at", desc=True)
            .execute()
        )
        return response.data or []

    def upsert_profile(self, *, user_id: str, payload: dict) -> dict:
        client = self._get_client()
        clean_payload = {
            "id": user_id,
            **{key: value for key, value in payload.items() if value is not None},
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }
        response = client.table("profiles").upsert(clean_payload, on_conflict="id").execute()
        data = response.data or []
        if data:
            return data[0]
        return self.get_profile(user_id=user_id)

    def get_profile_by_email(self, email: str) -> dict | None:
        client = self._get_client()
        response = (
            client.table("profiles")
            .select("*")
            .eq("email", email.strip().lower())
            .limit(1)
            .execute()
        )
        data = response.data or []
        return data[0] if data else None

    def auth_user_exists_by_email(
        self,
        email: str,
        *,
        max_pages: int = 10,
        per_page: int = 1000,
    ) -> bool:
        normalized_email = email.strip().lower()
        if not normalized_email:
            return False

        client = self._get_client()
        for page in range(1, max_pages + 1):
            users = client.auth.admin.list_users(page=page, per_page=per_page)
            if not users:
                return False

            for user in users:
                user_email = str(getattr(user, "email", "") or "").strip().lower()
                if user_email == normalized_email:
                    return True

            if len(users) < per_page:
                return False

        return False

    def get_profile(self, *, user_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("profiles")
            .select("*")
            .eq("id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        if not data:
            raise ValueError("Profile was not found.")
        return data[0]

    def get_profile_details(self, *, user_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("profile_details")
            .select("*")
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        return data[0] if data else {}

    def upsert_profile_details(self, *, user_id: str, payload: dict) -> dict:
        client = self._get_client()
        clean_payload = {
            "user_id": user_id,
            **payload,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }
        response = client.table("profile_details").upsert(
            clean_payload,
            on_conflict="user_id",
        ).execute()
        data = response.data or []
        return data[0] if data else self.get_profile_details(user_id=user_id)

    def get_user_settings(self, *, user_id: str) -> dict:
        client = self._get_client()
        response = (
            client.table("user_settings")
            .select("*")
            .eq("user_id", user_id)
            .limit(1)
            .execute()
        )
        data = response.data or []
        return data[0] if data else {}

    def upsert_user_settings(self, *, user_id: str, payload: dict) -> dict:
        client = self._get_client()
        clean_payload = {
            "user_id": user_id,
            **{key: value for key, value in payload.items() if value is not None},
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }
        response = client.table("user_settings").upsert(
            clean_payload,
            on_conflict="user_id",
        ).execute()
        data = response.data or []
        return data[0] if data else self.get_user_settings(user_id=user_id)

    def _build_storage_path(self, *, user_id: str, subject_id: str, file_name: str) -> str:
        timestamp = int(datetime.now(timezone.utc).timestamp())
        safe_name = self._sanitize_file_name(file_name)
        return f"{user_id}/{subject_id}/{timestamp}_{safe_name}"

    def _sanitize_file_name(self, file_name: str) -> str:
        sanitized = re.sub(r"\s+", "_", file_name.strip())
        sanitized = re.sub(r"[^A-Za-z0-9._-]", "_", sanitized)
        return sanitized or "syllabus.txt"

    def _guess_content_type(self, file_name: str) -> str:
        lower = file_name.lower()
        if lower.endswith(".pdf"):
            return "application/pdf"
        if lower.endswith(".docx"):
            return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        if lower.endswith(".rtf"):
            return "application/rtf"
        if lower.endswith(".md"):
            return "text/markdown"
        return "text/plain"

    def _normalize_legacy_syllabus_record(self, record: dict) -> dict:
        normalized = dict(record)
        normalized["mime_type"] = self._guess_content_type(str(record.get("file_name") or ""))
        normalized["updated_at"] = record.get("created_at")
        normalized["topics_json"] = self._deserialize_legacy_candidate_topics(
            upload_id=str(record.get("id") or ""),
            raw_topics=record.get("topics_json"),
        )
        return normalized

    def _serialize_legacy_candidate_topics(
        self,
        *,
        upload_id: str,
        topics: list[TopicCandidate],
    ) -> list[dict]:
        rows: list[dict] = []
        for index, topic in enumerate(topics):
            rows.append(
                {
                    "id": topic.id or f"{upload_id}:{index}",
                    "title": topic.title,
                    "note": topic.note,
                    "sort_order": topic.sort_order if topic.sort_order is not None else index,
                    "is_selected": bool(topic.is_selected),
                    "is_imported": bool(topic.is_imported),
                    "selected_at": None,
                    "imported_topic_id": None,
                    "imported_at": None,
                }
            )
        return rows

    def _deserialize_legacy_candidate_topics(
        self,
        *,
        upload_id: str,
        raw_topics,
    ) -> list[dict]:
        items = raw_topics if isinstance(raw_topics, list) else []
        rows: list[dict] = []
        for index, item in enumerate(items):
            if not isinstance(item, dict):
                continue
            title = str(item.get("title") or "").strip()
            if not title:
                continue
            sort_order = item.get("sort_order")
            if not isinstance(sort_order, int):
                sort_order = index
            rows.append(
                {
                    "id": str(item.get("id") or f"{upload_id}:{sort_order}"),
                    "title": title,
                    "note": str(item.get("note") or "").strip() or None,
                    "sort_order": sort_order,
                    "is_selected": bool(item.get("is_selected")),
                    "is_imported": bool(item.get("is_imported")),
                    "selected_at": item.get("selected_at"),
                    "imported_topic_id": item.get("imported_topic_id"),
                    "imported_at": item.get("imported_at"),
                }
            )
        rows.sort(key=lambda row: int(row.get("sort_order") or 0))
        return rows

    def _update_legacy_candidate_topics(self, *, upload_id: str, rows: list[dict]) -> None:
        client = self._get_client()
        normalized_rows = []
        for row in sorted(rows, key=lambda item: int(item.get("sort_order") or 0)):
            normalized_rows.append(
                {
                    "id": str(row.get("id") or ""),
                    "title": str(row.get("title") or "").strip(),
                    "note": str(row.get("note") or "").strip() or None,
                    "sort_order": int(row.get("sort_order") or 0),
                    "is_selected": bool(row.get("is_selected")),
                    "is_imported": bool(row.get("is_imported")),
                    "selected_at": row.get("selected_at"),
                    "imported_topic_id": row.get("imported_topic_id"),
                    "imported_at": row.get("imported_at"),
                }
            )
        client.table("syllabus_files").update({"topics_json": normalized_rows}).eq("id", upload_id).execute()


supabase_service = SupabaseService()
