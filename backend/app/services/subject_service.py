from app.schemas.subject import SubjectCreateRequest, SubjectResponse, SubjectUpdateRequest
from app.services.supabase_service import supabase_service


class SubjectService:
    def list_subjects(self, user_id: str) -> list[SubjectResponse]:
        self._ensure_enabled()
        return [self._map_subject(item) for item in supabase_service.list_subjects(user_id=user_id)]

    def create_subject(self, *, user_id: str, payload: SubjectCreateRequest) -> SubjectResponse:
        self._ensure_enabled()
        title = payload.title.strip()
        if not title:
            raise ValueError("Subject title cannot be empty.")
        return self._map_subject(
            supabase_service.create_subject(user_id=user_id, title=title)
        )

    def update_subject(
        self,
        *,
        user_id: str,
        subject_id: str,
        payload: SubjectUpdateRequest,
    ) -> SubjectResponse:
        self._ensure_enabled()
        title = payload.title.strip()
        if not title:
            raise ValueError("Subject title cannot be empty.")
        return self._map_subject(
            supabase_service.update_subject(
                user_id=user_id,
                subject_id=subject_id,
                title=title,
            )
        )

    def delete_subject(self, *, user_id: str, subject_id: str) -> None:
        self._ensure_enabled()
        supabase_service.delete_subject(user_id=user_id, subject_id=subject_id)

    def _map_subject(self, item: dict) -> SubjectResponse:
        return SubjectResponse(
            id=str(item["id"]),
            title=str(item["title"]),
            created_at=str(item["created_at"]),
        )

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


subject_service = SubjectService()
