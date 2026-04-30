from pydantic import BaseModel, Field


class QuizQuestion(BaseModel):
    id: str
    text: str
    options: list[str] = Field(default_factory=list)
    correct_index: int


class GenerateQuizRequest(BaseModel):
    subject_title: str
    topic_title: str
    difficulty: str
    language: str = "ru"


class GenerateQuizResponse(BaseModel):
    questions: list[QuizQuestion] = Field(default_factory=list)


class SubmittedQuizAnswer(BaseModel):
    question_order: int
    question_text: str
    options: list[str] = Field(default_factory=list)
    selected_index: int | None = None
    correct_index: int


class SubmitQuizAttemptRequest(BaseModel):
    subject_id: str
    topic_id: str
    difficulty: str
    correct_answers: int
    answers: list[SubmittedQuizAnswer] = Field(default_factory=list)


class SubmitQuizAttemptResponse(BaseModel):
    attempt_id: str
    total_questions: int
    percent: int
