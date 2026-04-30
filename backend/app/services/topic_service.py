from app.schemas.topic import TopicCreateRequest, TopicResponse, TopicUpdateRequest
from app.services.supabase_service import supabase_service


class TopicService:
    def list_topics(self, *, user_id: str, subject_id: str) -> list[TopicResponse]:
        self._ensure_enabled()
        return [
            self._map_topic(item)
            for item in supabase_service.list_topics_by_subject(
                user_id=user_id,
                subject_id=subject_id,
            )
        ]

    def create_topic(self, *, user_id: str, payload: TopicCreateRequest) -> TopicResponse:
        self._ensure_enabled()
        title = payload.title.strip()
        if not title:
            raise ValueError("Topic title cannot be empty.")
        source_type = payload.source_type.strip() or "manual"
        if source_type not in {"manual", "syllabus"}:
            raise ValueError("source_type must be either 'manual' or 'syllabus'.")

        source_upload_id = None
        source_file_id = payload.source_file_id
        if source_type == "syllabus":
            source_file_id = (payload.source_file_id or payload.source_upload_id or "").strip() or None

        return self._map_topic(
            supabase_service.create_topic(
                user_id=user_id,
                subject_id=payload.subject_id,
                title=title,
                source_type=source_type,
                source_file_id=source_file_id,
                source_upload_id=source_upload_id,
            )
        )

    def update_topic(
        self,
        *,
        user_id: str,
        topic_id: str,
        payload: TopicUpdateRequest,
    ) -> TopicResponse:
        self._ensure_enabled()
        title = payload.title.strip()
        if not title:
            raise ValueError("Topic title cannot be empty.")
        return self._map_topic(
            supabase_service.update_topic(
                user_id=user_id,
                topic_id=topic_id,
                title=title,
            )
        )

    def delete_topic(self, *, user_id: str, topic_id: str) -> None:
        self._ensure_enabled()
        supabase_service.delete_topic(user_id=user_id, topic_id=topic_id)

    def _map_topic(self, item: dict) -> TopicResponse:
        return TopicResponse(
            id=str(item["id"]),
            subject_id=str(item["subject_id"]),
            title=str(item["title"]),
            created_at=str(item["created_at"]),
        )

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


topic_service = TopicService()
