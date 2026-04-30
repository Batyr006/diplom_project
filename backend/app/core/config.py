from dataclasses import dataclass
import os
from pathlib import Path
from urllib.parse import urlparse

from dotenv import load_dotenv


load_dotenv(Path(__file__).resolve().parents[2] / ".env")


AI_PROVIDER_ALIASES = {
    "claude": "anthropic",
    "open-router": "openrouter",
}

AI_PROVIDER_KEY_ENV = {
    "gemini": ("AI_API_KEY", "GEMINI_API_KEY"),
    "openai": ("AI_API_KEY", "OPENAI_API_KEY"),
    "openrouter": ("AI_API_KEY", "OPENROUTER_API_KEY"),
    "groq": ("AI_API_KEY", "GROQ_API_KEY"),
    "xai": ("AI_API_KEY", "XAI_API_KEY"),
    "anthropic": ("AI_API_KEY", "ANTHROPIC_API_KEY"),
}

AI_PROVIDER_MODEL_ENV = {
    "gemini": ("AI_MODEL", "GEMINI_MODEL"),
    "openai": ("AI_MODEL", "OPENAI_MODEL"),
    "openrouter": ("AI_MODEL", "OPENROUTER_MODEL"),
    "groq": ("AI_MODEL", "GROQ_MODEL"),
    "xai": ("AI_MODEL", "XAI_MODEL"),
    "anthropic": ("AI_MODEL", "ANTHROPIC_MODEL"),
}

AI_PROVIDER_DEFAULT_MODEL = {
    "gemini": "gemini-2.0-flash",
    "openai": "gpt-4.1-mini",
    "openrouter": "meta-llama/llama-3.3-70b-instruct",
    "groq": "llama-3.1-8b-instant",
    "xai": "grok-3-mini",
    "anthropic": "claude-3-5-haiku-latest",
}

AI_PROVIDER_DEFAULT_BASE_URL = {
    "openai": "https://api.openai.com/v1",
    "openrouter": "https://openrouter.ai/api/v1",
    "groq": "https://api.groq.com/openai/v1",
    "xai": "https://api.x.ai/v1",
    "anthropic": "https://api.anthropic.com/v1",
}

def _read_int(name: str, default: int) -> int:
    raw = os.getenv(name, "").strip()
    if not raw:
        return default
    try:
        return int(raw)
    except ValueError as exc:
        raise RuntimeError(f"Environment variable {name} must be an integer.") from exc


def _read_bool(name: str, default: bool) -> bool:
    raw = os.getenv(name, "").strip().lower()
    if not raw:
        return default
    if raw in {"1", "true", "yes", "on"}:
        return True
    if raw in {"0", "false", "no", "off"}:
        return False
    raise RuntimeError(f"Environment variable {name} must be a boolean.")


def _read_first(*names: str, default: str = "") -> str:
    for name in names:
        raw = os.getenv(name, "").strip()
        if raw:
            return raw
    return default


def _read_choice(name: str, allowed: set[str], default: str) -> str:
    raw = os.getenv(name, "").strip().lower()
    if not raw:
        return default
    if raw in allowed:
        return raw
    raise RuntimeError(
        f"Environment variable {name} must be one of: {', '.join(sorted(allowed))}."
    )


def _normalize_ai_provider(raw: str) -> str:
    value = raw.strip().lower()
    if not value:
        return ""
    return AI_PROVIDER_ALIASES.get(value, value)


def _read_any_ai_model() -> str:
    return _read_first(
        "AI_MODEL",
        "GEMINI_MODEL",
        "OPENAI_MODEL",
        "OPENROUTER_MODEL",
        "GROQ_MODEL",
        "XAI_MODEL",
        "ANTHROPIC_MODEL",
        default="",
    )


def _detect_ai_provider_from_key(api_key: str) -> str:
    raw = api_key.strip()
    lowered = raw.lower()
    if raw.startswith("AIza"):
        return "gemini"
    if lowered.startswith("sk-or-"):
        return "openrouter"
    if lowered.startswith("gsk_"):
        return "groq"
    if lowered.startswith("xai-"):
        return "xai"
    if lowered.startswith("sk-ant-"):
        return "anthropic"
    if lowered.startswith("sk-proj-") or lowered.startswith("sk-"):
        return "openai"
    return ""


def _detect_ai_provider_from_base_url(base_url: str) -> str:
    raw = base_url.strip()
    if not raw:
        return ""

    host = urlparse(raw).netloc.lower() or raw.lower()
    if "openrouter.ai" in host:
        return "openrouter"
    if "groq.com" in host:
        return "groq"
    if "x.ai" in host:
        return "xai"
    if "anthropic.com" in host:
        return "anthropic"
    if "openai.com" in host:
        return "openai"
    if "googleapis.com" in host:
        return "gemini"
    return ""


def _detect_ai_provider_from_model(model: str) -> str:
    lowered = model.strip().lower()
    if not lowered:
        return ""
    if lowered.startswith("gemini"):
        return "gemini"
    if lowered.startswith("claude"):
        return "anthropic"
    if lowered.startswith("grok"):
        return "xai"
    if lowered.startswith(("gpt-", "chatgpt-", "o1", "o3", "o4")):
        return "openai"
    return ""


def _detect_ai_provider_from_named_env() -> str:
    for provider, key_names in AI_PROVIDER_KEY_ENV.items():
        for name in key_names[1:]:
            if os.getenv(name, "").strip():
                return provider

    for provider, model_names in AI_PROVIDER_MODEL_ENV.items():
        for name in model_names[1:]:
            if os.getenv(name, "").strip():
                return provider

    return ""


def _read_ai_provider() -> str:
    explicit_provider = _normalize_ai_provider(os.getenv("AI_PROVIDER", ""))
    api_key = _read_first("AI_API_KEY", default="")
    base_url = os.getenv("AI_BASE_URL", "").strip()
    model = _read_any_ai_model()

    if explicit_provider == "grok":
        return (
            _detect_ai_provider_from_key(api_key)
            or _detect_ai_provider_from_base_url(base_url)
            or _detect_ai_provider_from_model(model)
            or "xai"
        )

    if explicit_provider:
        return explicit_provider

    return (
        _detect_ai_provider_from_key(api_key)
        or _detect_ai_provider_from_base_url(base_url)
        or _detect_ai_provider_from_model(model)
        or _detect_ai_provider_from_named_env()
        or "gemini"
    )


def _read_ai_api_key(provider: str) -> str:
    return _read_first(*AI_PROVIDER_KEY_ENV.get(provider, ("AI_API_KEY",)), default="")


def _read_ai_model(provider: str) -> str:
    return _read_first(
        *AI_PROVIDER_MODEL_ENV.get(provider, ("AI_MODEL",)),
        default=AI_PROVIDER_DEFAULT_MODEL.get(provider, ""),
    )


def _read_ai_base_url(provider: str) -> str:
    raw = os.getenv("AI_BASE_URL", "").strip().rstrip("/")
    if raw:
        return raw
    return AI_PROVIDER_DEFAULT_BASE_URL.get(provider, "")


RESOLVED_AI_PROVIDER = _read_ai_provider()


@dataclass(frozen=True)
class Settings:
    app_name: str = os.getenv("APP_NAME", "my_app backend")
    app_env: str = os.getenv("APP_ENV", "development")
    app_host: str = os.getenv("APP_HOST", "127.0.0.1")
    app_port: int = _read_int("APP_PORT", 8000)
    auth_redirect_url: str = os.getenv(
        "AUTH_REDIRECT_URL", "http://127.0.0.1:8000/auth/callback"
    ).strip()
    ai_provider: str = RESOLVED_AI_PROVIDER
    ai_api_key: str = _read_ai_api_key(RESOLVED_AI_PROVIDER)
    ai_model: str = _read_ai_model(RESOLVED_AI_PROVIDER)
    ai_base_url: str = _read_ai_base_url(RESOLVED_AI_PROVIDER)
    ai_timeout_seconds: int = _read_int("AI_TIMEOUT_SECONDS", 60)
    syllabus_persistence_mode: str = "legacy"
    syllabus_ai_fallback_provider: str = ""
    supabase_url: str = os.getenv("SUPABASE_URL", "").strip()
    supabase_anon_key: str = os.getenv("SUPABASE_ANON_KEY", "").strip()
    supabase_service_role_key: str = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    supabase_storage_bucket: str = os.getenv("SUPABASE_STORAGE_BUCKET", "syllabus-files").strip()
    max_upload_mb: int = _read_int("MAX_UPLOAD_MB", 10)
    min_extracted_text_chars: int = _read_int("MIN_EXTRACTED_TEXT_CHARS", 120)
    enable_ocr_fallback: bool = _read_bool("ENABLE_OCR_FALLBACK", True)
    ocr_max_pages: int = _read_int("OCR_MAX_PAGES", 25)
    ocr_max_docx_images: int = _read_int("OCR_MAX_DOCX_IMAGES", 30)
    ocr_languages: str = os.getenv("OCR_LANGUAGES", "rus+eng+kaz").strip()
    tesseract_cmd: str = os.getenv("TESSERACT_CMD", "").strip()
    enable_ai_file_fallback: bool = False
    superadmin_emails: str = os.getenv("SUPERADMIN_EMAILS", "").strip()
    firebase_credentials_path: str = os.getenv("FIREBASE_CREDENTIALS_PATH", "").strip()
    reminder_dispatch_token: str = os.getenv("REMINDER_DISPATCH_TOKEN", "").strip()

    # SMTP email settings (like Django EMAIL_BACKEND)
    smtp_host: str = os.getenv("SMTP_HOST", "").strip()
    smtp_port: int = _read_int("SMTP_PORT", 587)
    smtp_username: str = os.getenv("SMTP_USERNAME", "").strip()
    smtp_password: str = os.getenv("SMTP_PASSWORD", "").strip()
    smtp_from_email: str = os.getenv("SMTP_FROM_EMAIL", "").strip()
    smtp_from_name: str = os.getenv("SMTP_FROM_NAME", "My App").strip()
    smtp_use_tls: bool = _read_bool("SMTP_USE_TLS", True)

    @property
    def max_upload_bytes(self) -> int:
        return self.max_upload_mb * 1024 * 1024

    @property
    def persistence_enabled(self) -> bool:
        return bool(self.supabase_url and self.supabase_service_role_key)

    @property
    def ai_supports_file_uploads(self) -> bool:
        return self.ai_provider == "gemini"

    def get_ai_api_key_for_provider(self, provider: str) -> str:
        normalized = _normalize_ai_provider(provider)
        if not normalized:
            return ""
        if normalized == self.ai_provider:
            return self.ai_api_key
        return _read_ai_api_key(normalized)

    def get_ai_model_for_provider(self, provider: str) -> str:
        normalized = _normalize_ai_provider(provider)
        if not normalized:
            return ""
        if normalized == self.ai_provider:
            return self.ai_model
        return _read_ai_model(normalized)

    def get_ai_base_url_for_provider(self, provider: str) -> str:
        normalized = _normalize_ai_provider(provider)
        if not normalized:
            return ""
        if normalized == self.ai_provider:
            return self.ai_base_url
        return _read_ai_base_url(normalized)

    @property
    def syllabus_ai_fallback_enabled(self) -> bool:
        return False

    @property
    def gemini_api_key(self) -> str:
        if self.ai_provider == "gemini":
            return self.ai_api_key
        return os.getenv("GEMINI_API_KEY", "").strip()

    @property
    def gemini_model(self) -> str:
        if self.ai_provider == "gemini":
            return self.ai_model
        return os.getenv("GEMINI_MODEL", "gemini-2.0-flash").strip()


settings = Settings()
