from pydantic import BaseModel, Field


class AuthUserResponse(BaseModel):
    id: str
    email: str | None = None
    full_name: str | None = None
    email_confirmed: bool = False
    role: str = "user"


class AuthSessionResponse(BaseModel):
    access_token: str | None = None
    refresh_token: str | None = None
    expires_in: int | None = None
    token_type: str | None = None
    user: AuthUserResponse | None = None
    requires_email_confirmation: bool = False


class SignUpRequest(BaseModel):
    email: str
    password: str
    full_name: str | None = None
    language_code: str | None = None


class SignInRequest(BaseModel):
    email: str
    password: str


class RefreshSessionRequest(BaseModel):
    refresh_token: str


class AuthEmailRequest(BaseModel):
    email: str


class UpdatePasswordRequest(BaseModel):
    password: str = Field(min_length=6)


class AuthMessageResponse(BaseModel):
    message: str
