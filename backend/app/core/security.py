import secrets
from typing import Optional
from fastapi import Header, HTTPException, UploadFile, status
from app.config import Settings, get_settings


async def verify_client_api_key(
    x_aura_key: Optional[str] = Header(default=None),
) -> None:
    """Optional API key guard when AURA_CLIENT_API_KEY is configured."""
    settings: Settings = get_settings()
    if not settings.aura_client_api_key:
        return
    if not x_aura_key or not secrets.compare_digest(
        x_aura_key, settings.aura_client_api_key
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or missing X-Aura-Key header.",
        )


async def read_validated_image(file: UploadFile, settings: Settings) -> bytes:
    """Validates image MIME type and size limit before loading into memory."""
    if file.content_type not in settings.allowed_mime_types:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail=(
                f"Unsupported image type: {file.content_type}. "
                f"Allowed: {', '.join(settings.allowed_mime_types)}"
            ),
        )
    data = await file.read()
    if not data:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded image file is empty.",
        )
    if len(data) > settings.max_upload_bytes:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"Image exceeds max upload size of {settings.max_upload_size_mb} MB.",
        )
    return data
