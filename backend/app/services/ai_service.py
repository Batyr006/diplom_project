from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
import json
import mimetypes
import os
import re
import tempfile
import time
from typing import Any
from urllib import error, request

import google.generativeai as genai

from app.core.config import AI_PROVIDER_ALIASES, AI_PROVIDER_KEY_ENV, settings
from app.schemas.syllabus import TopicCandidate


class AIQuotaExceededError(RuntimeError):
    pass


class AIHTTPError(RuntimeError):
    def __init__(self, status_code: int, message: str) -> None:
        self.status_code = status_code
        super().__init__(message)


class AIConfigurationError(RuntimeError):
    pass


# Backward-compatible alias for older imports.
GeminiQuotaExceededError = AIQuotaExceededError


class BaseAIClient:
    provider_name = "ai"

    def generate_text(self, prompt: str, *, timeout_seconds: int | None = None) -> str:
        raise NotImplementedError

    def generate_text_with_file(
        self,
        *,
        prompt: str,
        file_name: str,
        file_bytes: bytes,
        timeout_seconds: int | None = None,
    ) -> str:
        raise RuntimeError(
            f"{self.provider_name} does not support direct file upload in the current backend. "
            "Use extracted text or switch to Gemini for native file upload."
        )


class GeminiAIClient(BaseAIClient):
    provider_name = "gemini"

    def __init__(self, *, api_key: str, model: str) -> None:
        genai.configure(api_key=api_key)
        self._model = genai.GenerativeModel(model)

    def generate_text(self, prompt: str, *, timeout_seconds: int | None = None) -> str:
        response = self._run_with_timeout(
            lambda: self._model.generate_content(
                prompt,
                request_options=self._build_request_options(timeout_seconds),
            ),
            timeout_seconds=timeout_seconds,
        )
        text = getattr(response, "text", None)
        return str(text or "").strip()

    def generate_text_with_file(
        self,
        *,
        prompt: str,
        file_name: str,
        file_bytes: bytes,
        timeout_seconds: int | None = None,
    ) -> str:
        upload_file_fn = getattr(genai, "upload_file", None)
        if not callable(upload_file_fn):
            raise RuntimeError("Gemini SDK file upload is unavailable in this environment.")

        suffix = os.path.splitext(file_name)[1].strip() or ".bin"
        mime_type = self._guess_mime_type(file_name)
        temp_path: str | None = None
        uploaded = None

        try:
            with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as temp_file:
                temp_file.write(file_bytes)
                temp_path = temp_file.name

            uploaded = upload_file_fn(
                path=temp_path,
                mime_type=mime_type,
                display_name=file_name,
            )
            uploaded = self._wait_until_uploaded_file_ready(uploaded)

            response = self._run_with_timeout(
                lambda: self._model.generate_content(
                    [prompt, uploaded],
                    request_options=self._build_request_options(timeout_seconds),
                ),
                timeout_seconds=timeout_seconds,
            )
            text = getattr(response, "text", None)
            return str(text or "").strip()
        finally:
            self._safe_delete_uploaded_file(uploaded)
            if temp_path:
                try:
                    os.remove(temp_path)
                except OSError:
                    pass

    def _wait_until_uploaded_file_ready(self, uploaded):
        get_file_fn = getattr(genai, "get_file", None)
        if not callable(get_file_fn):
            return uploaded

        current = uploaded
        for _ in range(30):
            state = getattr(current, "state", None)
            state_name = str(getattr(state, "name", state or "")).strip().upper()
            if not state_name or state_name in {"ACTIVE", "READY", "SUCCEEDED"}:
                return current
            if state_name in {"PROCESSING", "STATE_UNSPECIFIED"}:
                time.sleep(1)
                name = getattr(current, "name", None)
                if not name:
                    return current
                try:
                    current = get_file_fn(name)
                except Exception:
                    return uploaded
                continue
            return current
        return current

    def _safe_delete_uploaded_file(self, uploaded) -> None:
        if uploaded is None:
            return

        delete_file_fn = getattr(genai, "delete_file", None)
        if not callable(delete_file_fn):
            return

        name = getattr(uploaded, "name", None)
        if not name:
            return

        try:
            delete_file_fn(name)
        except Exception:
            pass

    def _guess_mime_type(self, file_name: str) -> str:
        mime_type, _ = mimetypes.guess_type(file_name)
        if mime_type:
            return mime_type
        return "application/octet-stream"

    def _build_request_options(self, timeout_seconds: int | None) -> dict[str, int] | None:
        if timeout_seconds is None or timeout_seconds <= 0:
            return None
        return {"timeout": timeout_seconds}

    def _run_with_timeout(self, operation, *, timeout_seconds: int | None):
        if timeout_seconds is None or timeout_seconds <= 0:
            return operation()

        executor = ThreadPoolExecutor(max_workers=1)
        future = executor.submit(operation)
        try:
            return future.result(timeout=timeout_seconds)
        except FuturesTimeoutError as exc:
            future.cancel()
            raise RuntimeError(f"Gemini request exceeded the {timeout_seconds}s timeout.") from exc
        finally:
            executor.shutdown(wait=False, cancel_futures=True)


class OpenAICompatibleClient(BaseAIClient):
    def __init__(
        self,
        *,
        provider_name: str,
        api_key: str,
        model: str,
        base_url: str,
        timeout_seconds: int,
    ) -> None:
        self.provider_name = provider_name
        self._api_key = api_key
        self._model = model
        self._base_url = base_url.rstrip("/")
        self._timeout_seconds = timeout_seconds

    def generate_text(self, prompt: str, *, timeout_seconds: int | None = None) -> str:
        payload = {
            "model": self._model,
            "messages": [{"role": "user", "content": prompt}],
            "temperature": 0.2,
        }
        if self._expects_json(prompt):
            payload["response_format"] = {"type": "json_object"}
        decoded = self._post_json(
            f"{self._base_url}/chat/completions",
            payload,
            headers={
                "Authorization": f"Bearer {self._api_key}",
            },
            timeout_seconds=timeout_seconds or self._timeout_seconds,
        )

        choices = decoded.get("choices", [])
        if not choices:
            return ""

        message = choices[0].get("message", {})
        content = message.get("content", "")
        if isinstance(content, str):
            return content.strip()
        if isinstance(content, list):
            parts = [
                str(item.get("text", "")).strip()
                for item in content
                if isinstance(item, dict) and str(item.get("text", "")).strip()
            ]
            return "\n".join(parts).strip()
        return str(content or "").strip()

    def _expects_json(self, prompt: str) -> bool:
        lowered = prompt.lower()
        return (
            "return only json" in lowered
            or "must return only json" in lowered
            or "return json exactly" in lowered
            or "no text outside json" in lowered
        )

    def _post_json(
        self,
        url: str,
        payload: dict[str, Any],
        headers: dict[str, str],
        *,
        timeout_seconds: int,
    ) -> dict[str, Any]:
        body = json.dumps(payload).encode("utf-8")
        request_headers = {
            "Content-Type": "application/json",
            "Accept": "application/json",
            "User-Agent": "my-app-backend/1.0",
            **headers,
        }
        req = request.Request(url, data=body, headers=request_headers, method="POST")
        try:
            with request.urlopen(req, timeout=timeout_seconds) as response:
                raw = response.read().decode("utf-8")
        except error.HTTPError as exc:
            detail = self._extract_error_detail(exc)
            raise AIHTTPError(exc.code, detail) from exc
        except error.URLError as exc:
            raise RuntimeError(
                f"{self.provider_name.capitalize()} request failed: {exc.reason}"
            ) from exc

        try:
            decoded = json.loads(raw)
        except json.JSONDecodeError as exc:
            raise RuntimeError(
                f"{self.provider_name.capitalize()} returned invalid JSON."
            ) from exc
        if not isinstance(decoded, dict):
            raise RuntimeError(f"{self.provider_name.capitalize()} returned an unexpected response.")
        return decoded

    def _extract_error_detail(self, exc: error.HTTPError) -> str:
        try:
            body = exc.read().decode("utf-8")
        except Exception:
            body = ""
        if body:
            try:
                decoded = json.loads(body)
            except json.JSONDecodeError:
                decoded = None
            if isinstance(decoded, dict):
                provider_error = decoded.get("error")
                if isinstance(provider_error, dict):
                    message = str(provider_error.get("message") or "").strip()
                    if message:
                        return message
                message = str(decoded.get("message") or decoded.get("detail") or "").strip()
                if message:
                    return message
            if body.strip():
                return body.strip()
        return f"{self.provider_name.capitalize()} returned HTTP {exc.code}."


class AnthropicAIClient(BaseAIClient):
    provider_name = "anthropic"

    def __init__(self, *, api_key: str, model: str, base_url: str, timeout_seconds: int) -> None:
        self._api_key = api_key
        self._model = model
        self._base_url = base_url.rstrip("/")
        self._timeout_seconds = timeout_seconds

    def generate_text(self, prompt: str, *, timeout_seconds: int | None = None) -> str:
        payload = {
            "model": self._model,
            "max_tokens": 2048,
            "messages": [{"role": "user", "content": prompt}],
        }
        body = json.dumps(payload).encode("utf-8")
        req = request.Request(
            f"{self._base_url}/messages",
            data=body,
            headers={
                "Content-Type": "application/json",
                "Accept": "application/json",
                "User-Agent": "my-app-backend/1.0",
                "x-api-key": self._api_key,
                "anthropic-version": "2023-06-01",
            },
            method="POST",
        )
        try:
            with request.urlopen(req, timeout=timeout_seconds or self._timeout_seconds) as response:
                raw = response.read().decode("utf-8")
        except error.HTTPError as exc:
            detail = self._extract_error_detail(exc)
            raise AIHTTPError(exc.code, detail) from exc
        except error.URLError as exc:
            raise RuntimeError(f"Anthropic request failed: {exc.reason}") from exc

        try:
            decoded = json.loads(raw)
        except json.JSONDecodeError as exc:
            raise RuntimeError("Anthropic returned invalid JSON.") from exc

        content = decoded.get("content", [])
        if not isinstance(content, list):
            return ""

        parts = [
            str(item.get("text", "")).strip()
            for item in content
            if isinstance(item, dict) and str(item.get("text", "")).strip()
        ]
        return "\n".join(parts).strip()

    def _extract_error_detail(self, exc: error.HTTPError) -> str:
        try:
            body = exc.read().decode("utf-8")
        except Exception:
            body = ""
        if body:
            try:
                decoded = json.loads(body)
            except json.JSONDecodeError:
                decoded = None
            if isinstance(decoded, dict):
                provider_error = decoded.get("error")
                if isinstance(provider_error, dict):
                    message = str(provider_error.get("message") or "").strip()
                    if message:
                        return message
                message = str(decoded.get("message") or decoded.get("detail") or "").strip()
                if message:
                    return message
            if body.strip():
                return body.strip()
        return f"Anthropic returned HTTP {exc.code}."


class AIService:
    _topic_chunk_char_limit = 2200
    _topic_total_source_limit = 5200
    _topic_max_chunks = 3
    _topic_max_items_per_chunk = 10

    def __init__(self) -> None:
        self._clients: dict[str, BaseAIClient] = {}

    def supports_file_uploads(self, provider: str | None = None) -> bool:
        return self._resolve_provider(provider) == "gemini"

    def send_prompt(
        self,
        prompt: str,
        *,
        timeout_seconds: int | None = None,
        provider: str | None = None,
    ) -> str:
        provider_name = self._resolve_provider(provider)
        text = self._generate_with_retry(
            lambda: self._get_client(provider_name).generate_text(
                prompt,
                timeout_seconds=timeout_seconds,
            ),
            provider=provider_name,
        )
        if not text:
            raise RuntimeError(f"{self._provider_label(provider_name)} returned an empty response.")
        return text

    def send_prompt_with_file(
        self,
        *,
        prompt: str,
        file_name: str,
        file_bytes: bytes,
        timeout_seconds: int | None = None,
        provider: str | None = None,
    ) -> str:
        provider_name = self._resolve_provider(provider)
        text = self._generate_with_retry(
            lambda: self._get_client(provider_name).generate_text_with_file(
                prompt=prompt,
                file_name=file_name,
                file_bytes=file_bytes,
                timeout_seconds=timeout_seconds,
            ),
            provider=provider_name,
        )
        if not text:
            raise RuntimeError(
                f"{self._provider_label(provider_name)} returned an empty response for file processing."
            )
        return text

    def explain_topic(self, *, subject_title: str, topic_title: str, language: str) -> str:
        prompt = f"""
You are an academic assistant. Explain the topic "{topic_title}" for the subject "{subject_title}" clearly and simply.

Reply strictly in the language code "{language}".

Structure:
1. Short definition of the topic.
2. Why it matters.
3. 3-4 key facts or examples.
4. A simple real-life interpretation.
5. A memory hint.

Rules:
- no markdown tables
- no unnecessary intro
- concise but understandable
"""
        return self.send_prompt(prompt)

    def validate_subject_title(self, attempted_title: str, language: str) -> dict:
        prompt = f"""
You validate school or university subject names and must return only JSON.

User input: "{attempted_title.strip()}"
Language code: "{language}"

Return JSON exactly in this shape:
{{
  "decision": "valid",
  "normalized_title": "string",
  "reason": "string",
  "suggestions": ["string", "string", "string"]
}}

Allowed values for decision:
- "valid"
- "suggest"
- "invalid"

Rules:
- no markdown
- maximum 3 suggestions
- if valid, normalized_title must not be empty
"""
        try:
            return self._parse_validation_response(self.send_prompt(prompt), attempted_title)
        except RuntimeError:
            return self._build_local_title_validation_response(
                attempted_title=attempted_title,
                subject_title=None,
            )

    def validate_topic_title(self, *, subject_title: str, topic_title: str, language: str) -> dict:
        prompt = f"""
You validate academic topics inside a subject and must return only JSON.

Subject: "{subject_title}"
User input: "{topic_title.strip()}"
Language code: "{language}"

Return JSON exactly in this shape:
{{
  "decision": "valid",
  "normalized_title": "string",
  "reason": "string",
  "suggestions": ["string", "string", "string"]
}}

Allowed values for decision:
- "valid"
- "suggest"
- "invalid"

Rules:
- no markdown
- maximum 3 suggestions
- if valid, normalized_title must not be empty
- do not suggest topics from another subject
"""
        try:
            return self._parse_validation_response(self.send_prompt(prompt), topic_title)
        except RuntimeError:
            return self._build_local_title_validation_response(
                attempted_title=topic_title,
                subject_title=subject_title,
            )

    def explain_mistake(
        self,
        *,
        subject_title: str,
        topic_title: str,
        question_text: str,
        user_answer: str,
        correct_answer: str,
        language: str,
    ) -> str:
        prompt = f"""
You explain a student's quiz mistake briefly and clearly.

Subject: "{subject_title}"
Topic: "{topic_title}"
Question: "{question_text}"
Student answer: "{user_answer}"
Correct answer: "{correct_answer}"
Language code: "{language}"

Rules:
- maximum 3 short sentences
- no markdown
- explain simply why the correct answer is correct
"""
        return self.send_prompt(prompt)

    def extract_topics(
        self,
        *,
        subject_title: str,
        syllabus_text: str,
        language: str,
        provider: str | None = None,
    ) -> list[TopicCandidate]:
        provider_name = self._resolve_provider(provider)
        prepared_text = self._prepare_syllabus_topic_source(syllabus_text)
        chunks = self._chunk_topic_source(prepared_text)
        topics: list[TopicCandidate] = []
        seen_titles: set[str] = set()

        for chunk in chunks:
            if not chunk.strip():
                continue
            for item in self._extract_topics_single(
                subject_title=subject_title,
                syllabus_text=chunk,
                language=language,
                provider=provider_name,
            ):
                normalized_title = self._normalize_topic_title(item.title)
                if not normalized_title or normalized_title in seen_titles:
                    continue
                seen_titles.add(normalized_title)
                topics.append(item)

        return topics

    def _extract_topics_single(
        self,
        *,
        subject_title: str,
        syllabus_text: str,
        language: str,
        provider: str | None = None,
    ) -> list[TopicCandidate]:
        prompt = f"""
You extract academic study topics from a syllabus document and must return only JSON.

Subject: "{subject_title}"
Language code: "{language}"
Syllabus text:
\"\"\"
{syllabus_text}
\"\"\"

Return JSON exactly in this shape:
{{
  "topics": [
    {{
      "title": "string",
      "note": "short note or empty string"
    }}
  ]
}}

STRICT RULES — follow all of them:
- Return ONLY genuine academic topics/sections that students must study for the subject "{subject_title}"
- Each title must be at least 2 meaningful words long
- Do NOT include: professor names, student names, phone numbers, email addresses, dates, room numbers, grading scales, credits/ECTS, deadlines, office hours, course objectives, prerequisites, administrative text
- Do NOT include single words, abbreviations alone, or random sentence fragments
- Do NOT include titles from a completely different subject
- title must be concise (5–80 characters) and clearly describe a study concept
- note may be empty string if nothing useful to add
- Return at most {self._topic_max_items_per_chunk} topics
- No markdown, no explanation, no text outside JSON
"""

        raw_response = self.send_prompt(prompt, provider=provider)
        return self._parse_topics_json(raw_response)


    def extract_topics_from_file(
        self,
        *,
        subject_title: str,
        file_name: str,
        file_bytes: bytes,
        language: str,
        provider: str | None = None,
    ) -> list[TopicCandidate]:
        prompt = f"""
You extract study topics from an uploaded syllabus file and must return only JSON.

Subject: "{subject_title}"
Language code: "{language}"

Return JSON exactly in this shape:
{{
  "topics": [
    {{
      "title": "string",
      "note": "short note"
    }}
  ]
}}

Rules:
- analyze the uploaded file content
- return only the main topics that truly belong to the subject
- ignore administrative noise and unrelated text
- title must be short and clear
- note may be empty
- no markdown
- no text outside JSON
"""

        raw_response = self.send_prompt_with_file(
            prompt=prompt,
            file_name=file_name,
            file_bytes=file_bytes,
            provider=provider,
        )
        return self._parse_topics_json(raw_response)

    def _parse_topics_json(self, raw_response: str) -> list[TopicCandidate]:
        try:
            decoded = json.loads(self.extract_json(raw_response))
        except json.JSONDecodeError as exc:
            raise ValueError(
                "The AI provider returned invalid JSON while extracting syllabus topics."
            ) from exc

        raw_topics = decoded.get("topics", [])
        topics: list[TopicCandidate] = []

        for item in raw_topics:
            if not isinstance(item, dict):
                continue
            title = str(item.get("title", "")).strip()
            note = str(item.get("note", "")).strip() or None
            if not title:
                continue
            if any(existing.title.lower() == title.lower() for existing in topics):
                continue
            topics.append(TopicCandidate(title=title, note=note))

        return topics

    def answer_about_syllabus(
        self,
        *,
        syllabus_text: str,
        question: str,
        subject_title: str | None,
        language: str,
    ) -> str:
        prompt = f"""
You are answering only from the provided syllabus text.

Subject: "{subject_title or ''}"
Language code: "{language}"
Question: "{question}"

Syllabus text:
\"\"\"
{syllabus_text}
\"\"\"

Rules:
- answer only from the syllabus text
- if the answer is not present, say that it was not found in the syllabus
- be concise and useful
- no markdown tables
"""

        return self.send_prompt(prompt)

    def _prepare_syllabus_topic_source(self, syllabus_text: str) -> str:
        normalized = syllabus_text.replace("\r", "\n")
        normalized = re.sub(r"[ \t]+", " ", normalized)
        normalized = re.sub(r"\n{2,}", "\n", normalized)
        normalized = re.sub(r"(?<=[.;:])\s+(?=[^\s])", "\n", normalized)

        raw_segments = re.split(r"\n+|[\u2022\u00b7\u25aa\u25cf]+", normalized)
        selected_segments: list[str] = []
        seen: set[str] = set()

        for segment in raw_segments:
            cleaned = self._clean_topic_segment(segment)
            if not cleaned:
                continue
            lowered = cleaned.casefold()
            if lowered in seen:
                continue
            if self._segment_score(cleaned) <= 0:
                continue
            seen.add(lowered)
            selected_segments.append(cleaned)

        if not selected_segments:
            return normalized.strip()[: self._topic_total_source_limit]

        compact_lines: list[str] = []
        total_length = 0
        for segment in selected_segments:
            next_length = total_length + len(segment) + 1
            if next_length > self._topic_total_source_limit:
                break
            compact_lines.append(segment)
            total_length = next_length

        return "\n".join(compact_lines)

    def _chunk_topic_source(self, prepared_text: str) -> list[str]:
        if not prepared_text.strip():
            return [prepared_text]
        if len(prepared_text) <= self._topic_chunk_char_limit:
            return [prepared_text]

        lines = [line.strip() for line in prepared_text.splitlines() if line.strip()]
        chunks: list[str] = []
        current: list[str] = []
        current_length = 0

        for line in lines:
            line_length = len(line) + 1
            if current and current_length + line_length > self._topic_chunk_char_limit:
                chunks.append("\n".join(current))
                if len(chunks) >= self._topic_max_chunks:
                    break
                current = []
                current_length = 0

            if line_length > self._topic_chunk_char_limit:
                line = line[: self._topic_chunk_char_limit]
                line_length = len(line) + 1

            current.append(line)
            current_length += line_length

        if current and len(chunks) < self._topic_max_chunks:
            chunks.append("\n".join(current))

        return chunks or [prepared_text[: self._topic_chunk_char_limit]]

    def _clean_topic_segment(self, value: str) -> str:
        cleaned = value.strip(" -\t\n\r;,.")
        cleaned = re.sub(r"^\d+[\)\].:-]?\s*", "", cleaned)
        cleaned = re.sub(r"\s{2,}", " ", cleaned)
        if len(cleaned) < 6 or len(cleaned) > 220:
            return ""
        return cleaned

    def _segment_score(self, segment: str) -> int:
        lowered = segment.casefold()
        admin_keywords = (
            "email",
            "e-mail",
            "office hours",
            "ects",
            "credit",
            "\u043a\u0440\u0435\u0434\u0438\u0442",
            "semester",
            "\u0441\u0435\u043c\u0435\u0441\u0442\u0440",
            "teacher",
            "\u043f\u0440\u0435\u043f\u043e\u0434\u0430\u0432\u0430\u0442\u0435\u043b\u044c",
            "\u043e\u049b\u044b\u0442\u0443\u0448\u044b",
            "contact",
            "\u043a\u043e\u043d\u0442\u0430\u043a\u0442",
            "\u0431\u0430\u0439\u043b\u0430\u043d\u044b\u0441",
            "schedule",
            "\u0440\u0430\u0441\u043f\u0438\u0441\u0430\u043d\u0438\u0435",
            "\u043c\u0430\u049b\u0441\u0430\u0442\u044b",
            "\u0446\u0435\u043b\u044c",
            "goal",
            "learning outcomes",
            "prerequisite",
            "\u043f\u0440\u0435\u0440\u0435\u043a\u0432\u0438\u0437\u0438\u0442",
            "\u043f\u043e\u0441\u0442\u0440\u0435\u043a\u0432\u0438\u0437\u0438\u0442",
        )
        topic_keywords = (
            "topic",
            "\u0442\u0435\u043c\u0430",
            "\u0442\u0430\u049b\u044b\u0440\u044b\u043f",
            "module",
            "\u043c\u043e\u0434\u0443\u043b\u044c",
            "week",
            "\u0430\u043f\u0442\u0430",
            "lecture",
            "\u043b\u0435\u043a\u0446\u0438\u044f",
            "\u0434\u04d9\u0440\u0456\u0441",
            "seminar",
            "\u0441\u0435\u043c\u0438\u043d\u0430\u0440",
            "discussion",
            "\u0434\u0438\u0441\u043a\u0443\u0441\u0441\u0438\u044f",
            "practice",
            "\u043f\u0440\u0430\u043a\u0442\u0438\u043a\u0430",
        )

        score = 0
        if any(keyword in lowered for keyword in topic_keywords):
            score += 3
        if any(keyword in lowered for keyword in admin_keywords):
            score -= 3
        if "@" in segment or "http" in lowered:
            score -= 4
        if re.search(
            r"[A-Za-z\u0410-\u042f\u0430-\u044f\u0401\u0451\u04d8\u04d9\u0492\u0493\u049a\u049b\u04a2\u04a3\u04e8\u04e9\u04b0\u04b1\u04ae\u04af\u04ba\u04bb\u0406\u0456]",
            segment,
        ):
            score += 1
        if 12 <= len(segment) <= 140:
            score += 1
        if len(re.findall(r"\d", segment)) > len(segment) // 3:
            score -= 2
        return score

    def extract_json(self, raw: str) -> str:
        trimmed = raw.strip()
        start = trimmed.find("{")
        end = trimmed.rfind("}")
        if start == -1 or end == -1 or end <= start:
            raise RuntimeError("JSON payload was not found in the AI response.")
        return trimmed[start : end + 1]

    def _parse_validation_response(self, raw: str, attempted_title: str) -> dict:
        decoded = json.loads(self.extract_json(raw))
        suggestions = []
        for item in decoded.get("suggestions", []):
            normalized = str(item).strip()
            if normalized and normalized.lower() not in {value.lower() for value in suggestions}:
                suggestions.append(normalized)
            if len(suggestions) == 3:
                break

        normalized_title = str(decoded.get("normalized_title", "")).strip() or attempted_title.strip()
        decision = str(decoded.get("decision", "invalid")).strip().lower()
        if decision not in {"valid", "suggest", "invalid"}:
            decision = "invalid"

        return {
            "decision": decision,
            "normalized_title": normalized_title,
            "reason": str(decoded.get("reason", "")).strip() or None,
            "suggestions": suggestions,
        }

    def _build_local_title_validation_response(
        self,
        *,
        attempted_title: str,
        subject_title: str | None,
    ) -> dict:
        normalized_title = self._normalize_local_title(attempted_title)
        if not normalized_title:
            return {
                "decision": "invalid",
                "normalized_title": "",
                "reason": "Title cannot be empty.",
                "suggestions": [],
            }

        if len(normalized_title) < 2:
            return {
                "decision": "invalid",
                "normalized_title": normalized_title,
                "reason": "Title is too short.",
                "suggestions": [],
            }

        if subject_title and normalized_title.casefold() == subject_title.strip().casefold():
            return {
                "decision": "suggest",
                "normalized_title": normalized_title,
                "reason": "Use a more specific topic title instead of repeating the subject name.",
                "suggestions": [],
            }

        return {
            "decision": "valid",
            "normalized_title": normalized_title,
            "reason": None,
            "suggestions": [],
        }

    def _normalize_local_title(self, value: str) -> str:
        collapsed = " ".join(part for part in value.strip().split() if part)
        return collapsed

    def _normalize_topic_title(self, value: str) -> str:
        return " ".join(part for part in value.strip().casefold().split() if part)

    def _generate_with_retry(self, operation, *, provider: str):
        last_error: Exception | None = None

        for attempt in range(3):
            try:
                return operation()
            except Exception as exc:
                last_error = exc
                if not self._is_rate_limited_error(exc) or attempt == 2:
                    break
                time.sleep(2 * (attempt + 1))

        if last_error is not None:
            self._raise_ai_request_error(last_error, provider=provider)
        raise RuntimeError("AI request failed with an unknown error.")

    def _is_rate_limited_error(self, exc: Exception) -> bool:
        if isinstance(exc, AIHTTPError) and exc.status_code == 429:
            return True
        message = str(exc).strip().lower()
        return "quota exceeded" in message or "rate limit" in message or "429" in message

    def _raise_ai_request_error(self, exc: Exception, *, provider: str) -> None:
        provider_name = self._resolve_provider(provider)
        provider_label = self._provider_label(provider_name)
        message = str(exc).strip()

        if isinstance(exc, AIConfigurationError):
            raise exc

        if isinstance(exc, AIHTTPError):
            if exc.status_code in {401, 403}:
                raise AIConfigurationError(
                    f"{provider_label} authentication failed: {message or 'unauthorized request.'}"
                ) from exc
            if self._is_configuration_error_message(message):
                raise AIConfigurationError(
                    f"{provider_label} configuration error: {message}"
                ) from exc

        if self._is_rate_limited_error(exc):
            raise AIQuotaExceededError(
                f"{provider_label} quota was exceeded for the configured API key. "
                "Check billing, quotas, and AI model settings in backend/.env, then retry."
            ) from exc

        if self._is_configuration_error_message(message):
            raise AIConfigurationError(f"{provider_label} configuration error: {message}") from exc

        raise RuntimeError(f"{provider_label} request failed: {message or exc.__class__.__name__}") from exc

    def _is_configuration_error_message(self, message: str) -> bool:
        lowered = message.casefold()
        return any(
            keyword in lowered
            for keyword in (
                "api key",
                "authentication",
                "unauthorized",
                "forbidden",
                "permission denied",
                "access denied",
                "invalid model",
                "model not found",
                "unknown model",
                "missing",
                "not configured",
            )
        )

    def _resolve_provider(self, provider: str | None) -> str:
        raw = str(provider or "").strip().lower()
        if not raw:
            return settings.ai_provider
        return AI_PROVIDER_ALIASES.get(raw, raw)

    def _provider_label(self, provider: str) -> str:
        mapping = {
            "openai": "OpenAI",
            "openrouter": "OpenRouter",
            "groq": "Groq",
            "xai": "xAI",
            "anthropic": "Anthropic",
            "gemini": "Gemini",
        }
        return mapping.get(provider, provider)

    def _get_client(self, provider: str | None = None) -> BaseAIClient:
        provider_name = self._resolve_provider(provider)
        if provider_name in self._clients:
            return self._clients[provider_name]

        api_key = settings.get_ai_api_key_for_provider(provider_name)
        if not api_key:
            accepted_envs = ", ".join(AI_PROVIDER_KEY_ENV.get(provider_name, ("AI_API_KEY",)))
            raise AIConfigurationError(
                f"API key is missing for provider '{provider_name}'. Set one of: {accepted_envs}."
            )

        model = settings.get_ai_model_for_provider(provider_name)
        if not model:
            raise AIConfigurationError(f"AI model is missing for provider '{provider_name}'.")

        if provider_name == "gemini":
            client = GeminiAIClient(
                api_key=api_key,
                model=model,
            )
            self._clients[provider_name] = client
            return client

        if provider_name in {"openai", "openrouter", "groq", "xai"}:
            base_url = settings.get_ai_base_url_for_provider(provider_name)
            if not base_url:
                raise AIConfigurationError(f"AI_BASE_URL is missing for provider '{provider_name}'.")
            client = OpenAICompatibleClient(
                provider_name=provider_name,
                api_key=api_key,
                model=model,
                base_url=base_url,
                timeout_seconds=settings.ai_timeout_seconds,
            )
            self._clients[provider_name] = client
            return client

        if provider_name == "anthropic":
            base_url = settings.get_ai_base_url_for_provider(provider_name)
            if not base_url:
                raise AIConfigurationError("AI_BASE_URL is missing for provider 'anthropic'.")
            client = AnthropicAIClient(
                api_key=api_key,
                model=model,
                base_url=base_url,
                timeout_seconds=settings.ai_timeout_seconds,
            )
            self._clients[provider_name] = client
            return client

        raise AIConfigurationError(
            f"The AI provider '{provider_name}' is not supported by the current backend. "
            "Use gemini, openai, openrouter, groq, xai, or anthropic."
        )


ai_service = AIService()
