from pydantic import BaseModel, Field


class TopicCandidate(BaseModel):
    id: str | None = None
    title: str
    note: str | None = None
    sort_order: int | None = None
    is_selected: bool | None = None
    is_imported: bool | None = None


class SyllabusProcessResponse(BaseModel):
    record_id: str | None = None
    subject_id: str | None = None
    file_name: str
    storage_path: str | None = None
    size_bytes: int | None = None
    status: str
    is_active: bool = True
    created_at: str | None = None
    extracted_text: str | None = None
    topics: list[TopicCandidate] = Field(default_factory=list)
    extraction_success: bool
    error_message: str | None = None


class SyllabusAskRequest(BaseModel):
    question: str
    record_id: str | None = None
    extracted_text: str | None = None
    subject_title: str | None = None
    language: str = "ru"


class SyllabusAskResponse(BaseModel):
    answer: str
    source: str


class SyllabusExtractTopicsRequest(BaseModel):
    subject_title: str
    syllabus_text: str
    language: str = "ru"
    record_id: str | None = None


class SyllabusExtractTopicsResponse(BaseModel):
    record_id: str | None = None
    extracted_text: str
    topics: list[TopicCandidate] = Field(default_factory=list)
    extraction_success: bool
    error_message: str | None = None


class SyllabusDeleteResponse(BaseModel):
    record_id: str
    deleted: bool = True
