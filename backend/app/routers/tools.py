import base64
from typing import Optional
from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from app.ai.errors import MissingAPIKeyError, ProviderRequestError
from app.ai.registry import get_image_editor_provider, get_vision_provider
from app.config import get_settings
from app.core.security import read_validated_image, verify_client_api_key
from app.schemas import OcrResponse, ToolImageResponse

router = APIRouter(
    prefix="/api/v1/tools",
    tags=["ai-tools"],
    dependencies=[Depends(verify_client_api_key)],
)


async def _run_edit_tool(
    tool_name: str,
    image: UploadFile,
    prompt: str,
    mask: Optional[UploadFile] = None,
) -> ToolImageResponse:
    settings = get_settings()
    raw_bytes = await read_validated_image(image, settings)
    mask_bytes = await read_validated_image(mask, settings) if mask else None
    try:
        provider = get_image_editor_provider(settings)
        out_bytes, mime, reply = await provider.edit_image(
            image_bytes=raw_bytes,
            mime_type=image.content_type or "image/jpeg",
            instruction=prompt,
            mask_bytes=mask_bytes,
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

    return ToolImageResponse(
        tool=tool_name,
        engine=provider.name,
        summary=reply,
        image_base64=base64.b64encode(out_bytes).decode("ascii"),
        mime_type=mime,
    )


@router.post("/remove-object", response_model=ToolImageResponse)
async def remove_object(
    image: UploadFile = File(...),
    description: str = Form(...),
    mask: Optional[UploadFile] = File(default=None),
) -> ToolImageResponse:
    prompt = (
        f"Remove the following distracting object(s) cleanly and fill the background "
        f"naturally matching surrounding textures and lighting: {description}"
    )
    return await _run_edit_tool("remove_object", image, prompt, mask=mask)


@router.post("/background", response_model=ToolImageResponse)
async def replace_background(
    image: UploadFile = File(...),
    background_prompt: str = Form(...),
) -> ToolImageResponse:
    prompt = (
        f"Keep the foreground subject crisp with accurate hair/edge preservation. "
        f"Replace only the background with: {background_prompt}"
    )
    return await _run_edit_tool("background_studio", image, prompt)


@router.post("/upscale", response_model=ToolImageResponse)
async def upscale_photo(
    image: UploadFile = File(...),
    style: str = Form(default="natural restoration"),
) -> ToolImageResponse:
    prompt = (
        f"Restore clarity, reduce compression noise, and enhance natural fine detail "
        f"without altering people's identity. Focus: {style}"
    )
    return await _run_edit_tool("upscaler", image, prompt)


@router.post("/portrait", response_model=ToolImageResponse)
async def portrait_studio(
    image: UploadFile = File(...),
    preset: str = Form(default="soft natural studio lighting and shallow depth of field"),
) -> ToolImageResponse:
    prompt = (
        f"Apply professional portrait enhancement preserving exact facial identity "
        f"and natural skin texture. Style: {preset}"
    )
    return await _run_edit_tool("portrait_studio", image, prompt)


@router.post("/ocr", response_model=OcrResponse)
async def scan_document_ocr(
    image: UploadFile = File(...),
) -> OcrResponse:
    settings = get_settings()
    raw_bytes = await read_validated_image(image, settings)
    try:
        provider = get_vision_provider(settings)
        text, lang = await provider.extract_text_ocr(
            image_bytes=raw_bytes,
            mime_type=image.content_type or "image/jpeg",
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

    return OcrResponse(
        engine=provider.name,
        extracted_text=text,
        detected_language=lang,
    )
