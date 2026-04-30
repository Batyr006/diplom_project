from pydantic import BaseModel, Field


class ReminderResponse(BaseModel):
    id: str
    subject_id: str | None = None
    subject_title: str = ""
    topic_id: str | None = None
    topic_title: str = ""
    due_at: str
    source_type: str
    status: str
    outcome: str
    max_attempts: int
    attempts_used: int
    last_quiz_percent: int | None = None
    repeat_enabled: bool = False
    repeat_days: list[int] = Field(default_factory=list)
    created_at: str
    deleted_at: str | None = None
    last_notified_at: str | None = None


class ReminderCreateRequest(BaseModel):
    subject_id: str | None = None
    subject_title: str = ""
    topic_id: str | None = None
    topic_title: str
    due_at: str
    source_type: str
    status: str
    outcome: str
    max_attempts: int
    attempts_used: int
    last_quiz_percent: int | None = None
    repeat_enabled: bool = False
    repeat_days: list[int] = Field(default_factory=list)
    deleted_at: str | None = None


class ReminderUpdateRequest(BaseModel):
    subject_id: str | None = None
    subject_title: str = ""
    topic_id: str | None = None
    topic_title: str
    due_at: str
    source_type: str
    status: str
    outcome: str
    max_attempts: int
    attempts_used: int
    last_quiz_percent: int | None = None
    repeat_enabled: bool = False
    repeat_days: list[int] = Field(default_factory=list)
    deleted_at: str | None = None
    updated_at: str | None = None


class ReminderDispatchResponse(BaseModel):
    processed: int
    sent: int
    skipped: int


class ReminderPreferencesResponse(BaseModel):
    default_review_time: str
    default_manual_days: int
    default_after_failed_days: int
    default_after_passed_days: int
    default_max_attempts: int


class ReminderPreferencesUpdateRequest(BaseModel):
    default_review_time: str
    default_manual_days: int
    default_after_failed_days: int
    default_after_passed_days: int
    default_max_attempts: int
