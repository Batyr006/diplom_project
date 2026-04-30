from fastapi import APIRouter, Depends, HTTPException, Query

from app.core.auth import CurrentUser, require_user
from app.schemas.topic import TopicCreateRequest, TopicResponse, TopicUpdateRequest
from app.services.topic_service import topic_service


router = APIRouter(prefix="/api/v1/topics", tags=["topics"])


@router.get("", response_model=list[TopicResponse])
def list_topics(
    subject_id: str = Query(...),
    current_user: CurrentUser = Depends(require_user),
) -> list[TopicResponse]:
    try:
        return topic_service.list_topics(user_id=current_user.id, subject_id=subject_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("", response_model=TopicResponse)
def create_topic(
    payload: TopicCreateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> TopicResponse:
    try:
        return topic_service.create_topic(user_id=current_user.id, payload=payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.patch("/{topic_id}", response_model=TopicResponse)
def update_topic(
    topic_id: str,
    payload: TopicUpdateRequest,
    current_user: CurrentUser = Depends(require_user),
) -> TopicResponse:
    try:
        return topic_service.update_topic(
            user_id=current_user.id,
            topic_id=topic_id,
            payload=payload,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.delete("/{topic_id}", status_code=204)
def delete_topic(
    topic_id: str,
    current_user: CurrentUser = Depends(require_user),
) -> None:
    try:
        topic_service.delete_topic(user_id=current_user.id, topic_id=topic_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except RuntimeError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc
