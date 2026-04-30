from pydantic import BaseModel, Field


class ExplainTopicRequest(BaseModel):
    subject_title: str
    topic_title: str
    language: str = "ru"


class ExplainTopicResponse(BaseModel):
    explanation: str


class ValidateSubjectRequest(BaseModel):
    input: str
    language: str = "ru"


class ValidateTopicRequest(BaseModel):
    subject_title: str
    topic_title: str
    language: str = "ru"


class ValidationResponse(BaseModel):
    decision: str
    normalized_title: str
    reason: str | None = None
    suggestions: list[str] = Field(default_factory=list)


class QuizReviewRequest(BaseModel):
    subject_title: str
    topic_title: str
    question_text: str
    user_answer: str
    correct_answer: str
    language: str = "ru"


class QuizReviewResponse(BaseModel):
    explanation: str
