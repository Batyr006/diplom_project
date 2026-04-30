from pydantic import BaseModel


class TopicResponse(BaseModel):
    id: str
    subject_id: str
    title: str
    created_at: str


class TopicCreateRequest(BaseModel):
    subject_id: str
    title: str
    source_type: str = "manual"
    source_file_id: str | None = None
    source_upload_id: str | None = None


class TopicUpdateRequest(BaseModel):
    title: str
