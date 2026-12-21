import base64
import json
from typing import Any, Dict, Optional, Tuple
import httpx
from app.ai.base import VisionAssistantProvider
from app.ai.errors import MissingAPIKeyError, ProviderRequestError


class GeminiVisionProvider(VisionAssistantProvider):
    """Real Google Gemini REST API client for photography advice & OCR."""

    name = "gemini"

    def __init__(self, api_key: str, model: str = "gemini-2.5-flash"):
        self.api_key = api_key
        self.model = model
        self.endpoint = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self.model}:generateContent"
        )

    def _ensure_key(self, feature: str) -> None:
        if not self.api_key:
            raise MissingAPIKeyError(feature=feature, required_env="GEMINI_API_KEY")

    async def _call_gemini(
        self,
        prompt: str,
        image_bytes: bytes,
        mime_type: str,
    ) -> str:
        b64 = base64.b64encode(image_bytes).decode("ascii")
        payload = {
            "contents": [
                {
                    "parts": [
                        {"text": prompt},
                        {"inline_data": {"mime_type": mime_type, "data": b64}},
                    ]
                }
            ]
        }
        async with httpx.AsyncClient(timeout=45.0) as client:
            resp = await client.post(
                self.endpoint,
                params={"key": self.api_key},
                json=payload,
            )
        if resp.status_code >= 400:
            raise ProviderRequestError(
                f"Gemini API error ({resp.status_code}): {resp.text[:300]}"
            )
        data = resp.json()
        try:
            return data["candidates"][0]["content"]["parts"][0]["text"]
        except (KeyError, IndexError) as exc:
            raise ProviderRequestError("Unexpected Gemini API response format.") from exc

    async def photography_advice(
        self,
        image_bytes: bytes,
        mime_type: str,
        question: str,
        device_capabilities: Optional[Dict[str, Any]] = None,
        language: str = "ar",
    ) -> Tuple[str, Optional[str], Dict[str, Any]]:
        self._ensure_key("ai_photo_assistant")
        caps_str = json.dumps(device_capabilities or {}, ensure_ascii=False)
        lang_hint = "Arabic" if language.startswith("ar") else "English"
        prompt = (
            f"You are AURA AI CAMERA's professional photography coach. "
            f"Answer strictly in {lang_hint}, concisely and practically. "
            f"Only recommend camera settings supported by these device capabilities: {caps_str}. "
            f"Return JSON with keys: advice (string), detected_scene (string), "
            f"suggested_settings (object). User question: {question}"
        )
        raw = await self._call_gemini(prompt, image_bytes, mime_type)
        cleaned = raw.strip().removeprefix("```json").removeprefix("```").removesuffix("```").strip()
        try:
            parsed = json.loads(cleaned)
            return (
                str(parsed.get("advice", raw)),
                parsed.get("detected_scene"),
                dict(parsed.get("suggested_settings", {})),
            )
        except json.JSONDecodeError:
            return raw, None, {}

    async def extract_text_ocr(
        self,
        image_bytes: bytes,
        mime_type: str,
    ) -> Tuple[str, str]:
        self._ensure_key("document_scanner_ocr")
        prompt = (
            "Extract all visible text accurately from this document image, "
            "preserving paragraph breaks. Return ONLY the extracted text."
        )
        text = await self._call_gemini(prompt, image_bytes, mime_type)
        return text.strip(), "auto"
