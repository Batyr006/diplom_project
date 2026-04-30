from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.result import QuizAttemptRecordResponse
from app.services.result_service import result_service


router = APIRouter(prefix="/api/v1/results", tags=["results"])


@router.get("", response_model=list[QuizAttemptRecordResponse])
def list_results(
    current_user: CurrentUser = Depends(require_user),
) -> list[QuizAttemptRecordResponse]:
    try:
        return result_service.list_results(current_user.id)
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
