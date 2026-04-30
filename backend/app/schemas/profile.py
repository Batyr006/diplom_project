from pydantic import BaseModel


class ProfileResponse(BaseModel):
    id: str
    email: str | None = None
    full_name: str | None = None
    first_name: str | None = None
    last_name: str | None = None
    phone: str | None = None
    birth_date: str | None = None
    university: str | None = None
    faculty: str | None = None
    course: str | None = None
    bio: str | None = None
    avatar_preset_id: str | None = None
    custom_avatar_path: str | None = None
    language_code: str | None = None
    theme_mode: str | None = None
    notifications_enabled: bool | None = None
    role: str | None = None
    plan_code: str | None = None
    subscription_status: str | None = None
    created_at: str | None = None
    updated_at: str | None = None


class ProfileNameUpdateRequest(BaseModel):
    full_name: str


class ProfileDetailsUpdateRequest(BaseModel):
    first_name: str | None = None
    last_name: str | None = None
    phone: str | None = None
    birth_date: str | None = None
    university: str | None = None
    faculty: str | None = None
    course: str | None = None
    bio: str | None = None
    avatar_preset_id: str | None = None
    custom_avatar_path: str | None = None

class DeviceTokenRequest(BaseModel):
    fcm_token: str
    platform: str | None = None
