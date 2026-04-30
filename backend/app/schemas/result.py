from pydantic import BaseModel


class ResultNameRef(BaseModel):
    title: str = ""


class QuizAttemptRecordResponse(BaseModel):
    id: str
    subject_id: str
    topic_id: str
    difficulty: str
    total_questions: int
    correct_answers: int
    percent: int
    created_at: str
    subjects: ResultNameRef | None = None
    topics: ResultNameRef | None = None
