import json
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from app.ai.errors import MissingAPIKeyError, ProviderRequestError
from app.ai.registry import get_vision_provider
from app.config import get_settings
from app.core.security import read_validated_image, verify_client_api_key
from app.schemas import AssistantAdviceResponse

router = APIRouter(
    prefix="/api/v1/assistant",
    tags=["assistant"],
    dependencies=[Depends(verify_client_api_key)],
)


@router.post("/advice", response_model=AssistantAdviceResponse)
async def photo_assistant_advice(
    image: UploadFile = File(...),
    question: str = Form(...),
    device_capabilities_json: str = Form(default="{}"),
    language: str = Form(default="ar"),
) -> AssistantAdviceResponse:
    settings = get_settings()
    raw_bytes = await read_validated_image(image, settings)
    try:
        caps = json.loads(device_capabilities_json)
        if not isinstance(caps, dict):
            caps = {}
    except json.JSONDecodeError:
        caps = {}

    try:
        provider = get_vision_provider(settings)
        advice, scene, suggested = await provider.photography_advice(
            image_bytes=raw_bytes,
            mime_type=image.content_type or "image/jpeg",
            question=question.strip(),
            device_capabilities=caps,
            language=language,
        )
    except MissingAPIKeyError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(exc),
        ) from exc
    except ProviderRequestError as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=str(exc),
        ) from exc

    return AssistantAdviceResponse(
        engine=provider.name,
        advice=advice,
        detected_scene=scene,
        suggested_settings=suggested,
    )
