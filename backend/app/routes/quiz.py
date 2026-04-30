from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.quiz import (
    GenerateQuizRequest,
    GenerateQuizResponse,
    SubmitQuizAttemptRequest,
    SubmitQuizAttemptResponse,
)
from app.services.ai_service import AIQuotaExceededError
from app.services.quiz_service import quiz_service


router = APIRouter(prefix="/api/v1/quiz", tags=["quiz"])


@router.post("/generate", response_model=GenerateQuizResponse)
def generate_quiz(
    payload: GenerateQuizRequest,
    _: CurrentUser = Depends(require_user),
) -> GenerateQuizResponse:
    try:
        questions = quiz_service.generate_quiz(
            subject_title=payload.subject_title,
            topic_title=payload.topic_title,
            difficulty=payload.difficulty,
            language=payload.language,
        )
        return GenerateQuizResponse(questions=questions)
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/submit", response_model=SubmitQuizAttemptResponse)
def submit_quiz(
    payload: SubmitQuizAttemptRequest,
    current_user: CurrentUser = Depends(require_user),
) -> SubmitQuizAttemptResponse:
    try:
        return quiz_service.submit_attempt(user_id=current_user.id, payload=payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
