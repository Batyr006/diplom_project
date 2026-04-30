from pydantic import BaseModel


class SettingsResponse(BaseModel):
    language_code: str
    theme_mode: str
    notifications_enabled: bool


class SettingsUpdateRequest(BaseModel):
    language_code: str
    theme_mode: str
    notifications_enabled: bool
