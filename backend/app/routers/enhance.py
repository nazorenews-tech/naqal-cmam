import base64
from fastapi import APIRouter, Depends, File, UploadFile
from app.ai.local_enhancer import enhance_photo_local
from app.config import get_settings
from app.core.security import read_validated_image, verify_client_api_key
from app.schemas import EnhanceResponse

router = APIRouter(
    prefix="/api/v1",
    tags=["enhance"],
    dependencies=[Depends(verify_client_api_key)],
)


@router.post("/enhance", response_model=EnhanceResponse)
async def smart_enhance(
    image: UploadFile = File(...),
) -> EnhanceResponse:
    settings = get_settings()
    raw_bytes = await read_validated_image(image, settings)
    out_bytes, mime, adjustments = enhance_photo_local(raw_bytes, output_format="JPEG")
    return EnhanceResponse(
        engine="local_computational",
        is_generative_ai=False,
        summary_ar=(
            "تم تحسين الإضاءة والتباين وتوازن الألوان والحدة تلقائياً "
            "باستخدام المعالجة الحسابية المحلية مع الحفاظ على ملامح الصورة الأصلية."
        ),
        summary_en=(
            "Enhanced exposure, contrast, color balance, and sharpness locally "
            "using deterministic computational photography while preserving original identity."
        ),
        applied_adjustments=adjustments,
        image_base64=base64.b64encode(out_bytes).decode("ascii"),
        mime_type=mime,
    )
