from typing import Dict
from app.ai.base import ImageEditingProvider, VisionAssistantProvider
from app.ai.errors import MissingAPIKeyError
from app.ai.gemini_provider import GeminiVisionProvider
from app.ai.openai_provider import OpenAIImageEditProvider
from app.config import Settings


def get_provider_status(settings: Settings) -> Dict[str, bool]:
    return {
        "local_computational_enhance": True,
        "gemini_vision": bool(settings.gemini_api_key),
        "openai_image_edit": bool(settings.openai_api_key),
    }


def get_vision_provider(settings: Settings) -> VisionAssistantProvider:
    if settings.ai_provider_mode == "local":
        raise MissingAPIKeyError(
            feature="vision_assistant",
            required_env="GEMINI_API_KEY (and set AI_PROVIDER_MODE=auto or gemini)",
        )
    if settings.gemini_api_key:
        return GeminiVisionProvider(
            api_key=settings.gemini_api_key,
            model=settings.gemini_model,
        )
    raise MissingAPIKeyError(
        feature="vision_assistant",
        required_env="GEMINI_API_KEY",
    )


def get_image_editor_provider(settings: Settings) -> ImageEditingProvider:
    if settings.ai_provider_mode == "local":
        raise MissingAPIKeyError(
            feature="ai_image_editor",
            required_env="OPENAI_API_KEY (and set AI_PROVIDER_MODE=auto or openai)",
        )
    if settings.openai_api_key:
        return OpenAIImageEditProvider(
            api_key=settings.openai_api_key,
            image_model=settings.openai_image_model,
        )
    raise MissingAPIKeyError(
        feature="ai_image_editor",
        required_env="OPENAI_API_KEY",
    )
