import base64
import json
from typing import List
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from app.ai.errors import MissingAPIKeyError, ProviderRequestError
from app.ai.registry import get_image_editor_provider
from app.config import get_settings
from app.core.security import read_validated_image, verify_client_api_key
from app.schemas import EditorChatResponse

router = APIRouter(
    prefix="/api/v1/editor",
    tags=["editor"],
    dependencies=[Depends(verify_client_api_key)],
)


@router.post("/chat", response_model=EditorChatResponse)
async def conversational_edit(
    image: UploadFile = File(...),
    instruction: str = Form(...),
    history_json: str = Form(default="[]"),
) -> EditorChatResponse:
    settings = get_settings()
    raw_bytes = await read_validated_image(image, settings)
    try:
        parsed_history: List[str] = json.loads(history_json)
        if not isinstance(parsed_history, list):
            parsed_history = []
    except json.JSONDecodeError:
        parsed_history = []

    try:
        provider = get_image_editor_provider(settings)
        out_bytes, mime, reply = await provider.edit_image(
            image_bytes=raw_bytes,
            mime_type=image.content_type or "image/jpeg",
            instruction=instruction.strip(),
            history=[str(h) for h in parsed_history],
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

    return EditorChatResponse(
        engine=provider.name,
        assistant_reply=reply,
        applied_instruction=instruction.strip(),
        context_turn=len(parsed_history) + 1,
        image_base64=base64.b64encode(out_bytes).decode("ascii"),
        mime_type=mime,
    )
