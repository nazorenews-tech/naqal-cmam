from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    status: str
    app_name: str
    version: str = "1.0.0"
    provider_mode: str
    providers: Dict[str, bool]


class EnhanceResponse(BaseModel):
    engine: str = Field(
        description="local_computational | gemini | openai"
    )
    is_generative_ai: bool
    summary_ar: str
    summary_en: str
    applied_adjustments: List[str]
    image_base64: str
    mime_type: str = "image/jpeg"


class EditorChatResponse(BaseModel):
    engine: str
    assistant_reply: str
    applied_instruction: str
    context_turn: int
    image_base64: str
    mime_type: str = "image/png"


class ToolImageResponse(BaseModel):
    tool: str
    engine: str
    summary: str
    image_base64: str
    mime_type: str = "image/png"


class OcrResponse(BaseModel):
    engine: str
    extracted_text: str
    detected_language: str = "auto"


class AssistantAdviceResponse(BaseModel):
    engine: str
    advice: str
    detected_scene: Optional[str] = None
    suggested_settings: Dict[str, Any] = Field(default_factory=dict)
