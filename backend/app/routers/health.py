from fastapi import APIRouter
from app.ai.registry import get_provider_status
from app.config import get_settings
from app.schemas import HealthResponse

router = APIRouter(prefix="/api/v1", tags=["health"])


@router.get("/health", response_model=HealthResponse)
async def health_check() -> HealthResponse:
    settings = get_settings()
    return HealthResponse(
        status="ok",
        app_name=settings.app_name,
        provider_mode=settings.ai_provider_mode,
        providers=get_provider_status(settings),
    )
