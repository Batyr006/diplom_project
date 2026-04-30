from pydantic import BaseModel


class SubjectResponse(BaseModel):
    id: str
    title: str
    created_at: str


class SubjectCreateRequest(BaseModel):
    title: str


class SubjectUpdateRequest(BaseModel):
    title: str
