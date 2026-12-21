from functools import lru_cache
from typing import List
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "development"
    app_name: str = "AURA AI CAMERA"
    api_cors_origins: str = "http://localhost:3000,http://127.0.0.1:8000"
    aura_client_api_key: str = ""

    max_upload_size_mb: int = 20
    allowed_image_types: str = "image/jpeg,image/png,image/webp"

    # auto | gemini | openai | local
    ai_provider_mode: str = "auto"

    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.5-flash"

    openai_api_key: str = ""
    openai_vision_model: str = "gpt-4o-mini"
    openai_image_model: str = "gpt-image-1"

    @property
    def cors_origins_list(self) -> List[str]:
        return [o.strip() for o in self.api_cors_origins.split(",") if o.strip()]

    @property
    def allowed_mime_types(self) -> List[str]:
        return [m.strip() for m in self.allowed_image_types.split(",") if m.strip()]

    @property
    def max_upload_bytes(self) -> int:
        return self.max_upload_size_mb * 1024 * 1024


@lru_cache
def get_settings() -> Settings:
    return Settings()
