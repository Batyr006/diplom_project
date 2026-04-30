import json
import re
import time

from app.core.config import settings
from app.schemas.quiz import QuizQuestion, SubmitQuizAttemptRequest, SubmitQuizAttemptResponse
from app.services.ai_service import AIQuotaExceededError, ai_service
from app.services.supabase_service import supabase_service


class QuizService:
    _max_generation_attempts = 2
    _generation_time_budget_seconds = 45
    _keyword_pattern = re.compile(r"[^\W_]+", re.UNICODE)
    _ignored_keywords = {
        "a",
        "an",
        "and",
        "by",
        "for",
        "in",
        "of",
        "on",
        "the",
        "to",
        "в",
        "во",
        "и",
        "из",
        "к",
        "на",
        "по",
        "с",
        "со",
        "жане",
        "және",
        "мен",
        "пен",
    }

    def generate_quiz(
        self,
        *,
        subject_title: str,
        topic_title: str,
        difficulty: str,
        language: str,
    ) -> list[QuizQuestion]:
        feedback: str | None = None
        last_error: Exception | None = None
        started_at = time.monotonic()
        deadline = started_at + max(
            5,
            min(settings.ai_timeout_seconds, self._generation_time_budget_seconds),
        )

        for attempt_index in range(self._max_generation_attempts):
            try:
                remaining_seconds = max(1, int(deadline - time.monotonic()))
                raw = ai_service.send_prompt(
                    self._build_generation_prompt(
                        subject_title=subject_title,
                        topic_title=topic_title,
                        difficulty=difficulty,
                        language=language,
                        feedback=feedback,
                    ),
                    timeout_seconds=remaining_seconds,
                )
                questions = self._parse_questions(raw)
                local_issue = self._detect_local_generation_issue(
                    subject_title=subject_title,
                    topic_title=topic_title,
                    questions=questions,
                )
                if local_issue is None:
                    return questions

                feedback = local_issue
                last_error = RuntimeError(feedback)
            except AIQuotaExceededError:
                raise
            except Exception as exc:
                feedback = str(exc).strip() or "The quiz payload was invalid."
                last_error = exc

            if attempt_index + 1 >= self._max_generation_attempts:
                continue
            if time.monotonic() >= deadline - 1:
                break

        if last_error is not None:
            raise RuntimeError(
                f'Could not generate a topic-specific quiz for "{topic_title}". '
                f"Last error: {last_error}"
            ) from last_error

        raise RuntimeError(f'Could not generate a topic-specific quiz for "{topic_title}".')

    def _build_generation_prompt(
        self,
        *,
        subject_title: str,
        topic_title: str,
        difficulty: str,
        language: str,
        feedback: str | None,
    ) -> str:
        topic_keywords = ", ".join(self._extract_topic_keywords(topic_title))
        retry_block = ""
        if feedback:
            retry_block = f"""
Previous attempt failed. Fix this issue completely:
- {feedback}
"""

        return f"""
You generate a short academic quiz and must return only valid JSON.

Subject: "{subject_title}"
Topic: "{topic_title}"
Difficulty: "{difficulty}"
Language code: "{language}"
Topic keywords that should stay visible in the wording: "{topic_keywords or topic_title}"
{retry_block}

Return JSON exactly in this shape:
{{
  "questions": [
    {{
      "id": "q1",
      "text": "Question text",
      "options": ["Option 1", "Option 2", "Option 3", "Option 4"],
      "correct_index": 0
    }}
  ]
}}

Rules:
- generate exactly 5 questions
- each question must have exactly 4 non-empty options
- only one correct answer
- every question must be genuinely about the exact topic "{topic_title}"
- every question text must explicitly mention the topic title or a direct keyword from it
- do not drift into another topic, another subject, or generic trivia
- no markdown
- no explanations outside JSON
"""

    def _parse_questions(self, raw: str) -> list[QuizQuestion]:
        decoded = json.loads(ai_service.extract_json(raw))
        raw_questions = decoded.get("questions", [])

        questions: list[QuizQuestion] = []
        for item in raw_questions:
            if not isinstance(item, dict):
                continue
            text = str(item.get("text", "")).strip()
            options = [
                str(option).strip()
                for option in item.get("options", [])
                if str(option).strip()
            ]
            correct_index = int(item.get("correct_index", -1))
            if not text:
                continue
            if len(options) != 4:
                continue
            if correct_index < 0 or correct_index >= len(options):
                continue

            questions.append(
                QuizQuestion(
                    id=str(item.get("id") or f"q{len(questions) + 1}"),
                    text=text,
                    options=options,
                    correct_index=correct_index,
                )
            )

        if len(questions) != 5:
            raise RuntimeError("AI must return exactly 5 valid questions.")

        return questions

    def _detect_relevance_issue(
        self,
        *,
        topic_title: str,
        questions: list[QuizQuestion],
    ) -> str | None:
        keywords = self._extract_topic_keywords(topic_title)
        if not keywords:
            return None

        matched = 0
        for question in questions:
            normalized_text = self._normalize_text(question.text)
            if any(keyword in normalized_text for keyword in keywords):
                matched += 1

        if matched >= 4:
            return None

        return (
            f'The quiz drifted away from topic "{topic_title}". '
            f'Only {matched} of {len(questions)} question texts clearly referenced the topic keywords.'
        )

    def _detect_local_generation_issue(
        self,
        *,
        subject_title: str,
        topic_title: str,
        questions: list[QuizQuestion],
    ) -> str | None:
        relevance_issue = self._detect_relevance_issue(
            topic_title=topic_title,
            questions=questions,
        )
        if relevance_issue is not None:
            return relevance_issue

        duplicate_issue = self._detect_duplicate_question_issue(questions)
        if duplicate_issue is not None:
            return duplicate_issue

        placeholder_issue = self._detect_placeholder_issue(
            subject_title=subject_title,
            topic_title=topic_title,
            questions=questions,
        )
        if placeholder_issue is not None:
            return placeholder_issue

        return None

    def _detect_duplicate_question_issue(self, questions: list[QuizQuestion]) -> str | None:
        seen_questions: set[str] = set()
        for question in questions:
            normalized_question = self._normalize_text(question.text)
            if normalized_question in seen_questions:
                return "The quiz contained duplicate question texts."
            seen_questions.add(normalized_question)

            normalized_options = [self._normalize_text(option) for option in question.options]
            if len(set(normalized_options)) != len(normalized_options):
                return "The quiz contained duplicate answer options."

        return None

    def _detect_placeholder_issue(
        self,
        *,
        subject_title: str,
        topic_title: str,
        questions: list[QuizQuestion],
    ) -> str | None:
        blocked_fragments = {
            "question text",
            "option 1",
            "option 2",
            "option 3",
            "option 4",
            "subject title",
            "topic title",
            "placeholder",
        }
        subject_normalized = self._normalize_text(subject_title)
        topic_normalized = self._normalize_text(topic_title)

        for question in questions:
            values = [question.text, *question.options]
            for value in values:
                normalized_value = self._normalize_text(value)
                if normalized_value in blocked_fragments:
                    return "The quiz still contained placeholder text."
                if subject_normalized and normalized_value == subject_normalized:
                    return "The quiz still contained a raw subject placeholder instead of a real question."
                if topic_normalized and normalized_value == topic_normalized:
                    return "The quiz still contained a raw topic placeholder instead of a real question."

        return None

    def _extract_topic_keywords(self, topic_title: str) -> list[str]:
        parts = self._keyword_pattern.findall(self._normalize_text(topic_title))
        keywords: list[str] = []
        for part in parts:
            if part in self._ignored_keywords or len(part) <= 2:
                continue
            stem = part[:8]
            if stem not in keywords:
                keywords.append(stem)
        return keywords

    def _normalize_text(self, value: str) -> str:
        return re.sub(r"\s+", " ", value.strip().lower())

    def submit_attempt(
        self,
        *,
        user_id: str,
        payload: SubmitQuizAttemptRequest,
    ) -> SubmitQuizAttemptResponse:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )

        total_questions = len(payload.answers)
        if total_questions == 0:
            raise ValueError("Quiz attempt must contain at least one answer.")

        percent = round((payload.correct_answers / total_questions) * 100)
        percent = max(0, min(percent, 100))

        attempt_id = supabase_service.create_quiz_attempt(
            user_id=user_id,
            subject_id=payload.subject_id,
            topic_id=payload.topic_id,
            difficulty=payload.difficulty,
            total_questions=total_questions,
            correct_answers=payload.correct_answers,
            percent=percent,
        )
        supabase_service.insert_quiz_attempt_answers(
            attempt_id=attempt_id,
            answers=payload.answers,
        )

        return SubmitQuizAttemptResponse(
            attempt_id=attempt_id,
            total_questions=total_questions,
            percent=percent,
        )


quiz_service = QuizService()
