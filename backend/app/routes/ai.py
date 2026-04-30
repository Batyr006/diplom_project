from fastapi import APIRouter, Depends, HTTPException

from app.core.auth import CurrentUser, require_user
from app.schemas.ai import (
    ExplainTopicRequest,
    ExplainTopicResponse,
    QuizReviewRequest,
    QuizReviewResponse,
    ValidationResponse,
    ValidateSubjectRequest,
    ValidateTopicRequest,
)
from app.services.ai_service import AIQuotaExceededError, ai_service


router = APIRouter(prefix="/api/v1/ai", tags=["ai"])


@router.post("/explain-topic", response_model=ExplainTopicResponse)
def explain_topic(
    payload: ExplainTopicRequest,
    _: CurrentUser = Depends(require_user),
) -> ExplainTopicResponse:
    try:
        explanation = ai_service.explain_topic(
            subject_title=payload.subject_title,
            topic_title=payload.topic_title,
            language=payload.language,
        )
        return ExplainTopicResponse(explanation=explanation)
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/validate-subject", response_model=ValidationResponse)
def validate_subject(
    payload: ValidateSubjectRequest,
    _: CurrentUser = Depends(require_user),
) -> ValidationResponse:
    try:
        return ValidationResponse(**ai_service.validate_subject_title(payload.input, payload.language))
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/validate-topic", response_model=ValidationResponse)
def validate_topic(
    payload: ValidateTopicRequest,
    _: CurrentUser = Depends(require_user),
) -> ValidationResponse:
    try:
        return ValidationResponse(
            **ai_service.validate_topic_title(
                subject_title=payload.subject_title,
                topic_title=payload.topic_title,
                language=payload.language,
            )
        )
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/review-mistake", response_model=QuizReviewResponse)
def review_mistake(
    payload: QuizReviewRequest,
    _: CurrentUser = Depends(require_user),
) -> QuizReviewResponse:
    try:
        explanation = ai_service.explain_mistake(
            subject_title=payload.subject_title,
            topic_title=payload.topic_title,
            question_text=payload.question_text,
            user_answer=payload.user_answer,
            correct_answer=payload.correct_answer,
            language=payload.language,
        )
        return QuizReviewResponse(explanation=explanation)
    except AIQuotaExceededError as exc:
        raise HTTPException(status_code=429, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
