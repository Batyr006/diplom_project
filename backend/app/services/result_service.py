from app.schemas.result import QuizAttemptRecordResponse, ResultNameRef
from app.services.supabase_service import supabase_service


class ResultService:
    def list_results(self, user_id: str) -> list[QuizAttemptRecordResponse]:
        self._ensure_enabled()
        return [
            self._map_attempt(item)
            for item in supabase_service.list_quiz_attempts(user_id=user_id)
        ]

    def _map_attempt(self, item: dict) -> QuizAttemptRecordResponse:
        subject_ref = item.get("subjects")
        topic_ref = item.get("topics")

        return QuizAttemptRecordResponse(
            id=str(item["id"]),
            subject_id=str(item["subject_id"]),
            topic_id=str(item["topic_id"]),
            difficulty=str(item["difficulty"]),
            total_questions=int(item.get("total_questions") or 0),
            correct_answers=int(item.get("correct_answers") or 0),
            percent=int(item.get("percent") or 0),
            created_at=str(item["created_at"]),
            subjects=ResultNameRef(title=str(subject_ref.get("title") or ""))
            if isinstance(subject_ref, dict)
            else None,
            topics=ResultNameRef(title=str(topic_ref.get("title") or ""))
            if isinstance(topic_ref, dict)
            else None,
        )

    def _ensure_enabled(self) -> None:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )


result_service = ResultService()
