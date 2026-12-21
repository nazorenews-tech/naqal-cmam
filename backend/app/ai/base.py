from abc import ABC, abstractmethod
from typing import Any, Dict, List, Optional, Tuple


class VisionAssistantProvider(ABC):
    """Interface for scene analysis, photography advice, and OCR."""

    name: str

    @abstractmethod
    async def photography_advice(
        self,
        image_bytes: bytes,
        mime_type: str,
        question: str,
        device_capabilities: Optional[Dict[str, Any]] = None,
        language: str = "ar",
    ) -> Tuple[str, Optional[str], Dict[str, Any]]:
        """Returns (advice_text, detected_scene, suggested_settings)."""

    @abstractmethod
    async def extract_text_ocr(
        self,
        image_bytes: bytes,
        mime_type: str,
    ) -> Tuple[str, str]:
        """Returns (extracted_text, detected_language)."""


class ImageEditingProvider(ABC):
    """Interface for generative image editing, object removal, background, upscale."""

    name: str

    @abstractmethod
    async def edit_image(
        self,
        image_bytes: bytes,
        mime_type: str,
        instruction: str,
        history: Optional[List[str]] = None,
        mask_bytes: Optional[bytes] = None,
    ) -> Tuple[bytes, str, str]:
        """Returns (output_image_bytes, output_mime_type, reply_text)."""
