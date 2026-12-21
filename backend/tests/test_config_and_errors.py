import pytest
from app.ai.errors import MissingAPIKeyError
from app.ai.registry import (
    get_image_editor_provider,
    get_provider_status,
    get_vision_provider,
)
from app.config import Settings


def test_unconfigured_providers_raise_explicit_error():
    settings = Settings(
        ai_provider_mode="auto",
        gemini_api_key="",
        openai_api_key="",
    )
    status = get_provider_status(settings)
    assert status["local_computational_enhance"] is True
    assert status["gemini_vision"] is False
    assert status["openai_image_edit"] is False

    with pytest.raises(MissingAPIKeyError):
        get_vision_provider(settings)

    with pytest.raises(MissingAPIKeyError):
        get_image_editor_provider(settings)


def test_local_mode_blocks_cloud_calls():
    settings = Settings(
        ai_provider_mode="local",
        gemini_api_key="test-key",
        openai_api_key="test-key",
    )
    with pytest.raises(MissingAPIKeyError):
        get_vision_provider(settings)
    with pytest.raises(MissingAPIKeyError):
        get_image_editor_provider(settings)
