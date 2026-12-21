import base64
from typing import List, Optional, Tuple
import httpx
from app.ai.base import ImageEditingProvider
from app.ai.errors import MissingAPIKeyError, ProviderRequestError


class OpenAIImageEditProvider(ImageEditingProvider):
    """Real OpenAI Images Edit API client for natural-language photo editing."""

    name = "openai"

    def __init__(self, api_key: str, image_model: str = "gpt-image-1"):
        self.api_key = api_key
        self.image_model = image_model
        self.edit_url = "https://api.openai.com/v1/images/edits"

    async def edit_image(
        self,
        image_bytes: bytes,
        mime_type: str,
        instruction: str,
        history: Optional[List[str]] = None,
        mask_bytes: Optional[bytes] = None,
    ) -> Tuple[bytes, str, str]:
        if not self.api_key:
            raise MissingAPIKeyError(
                feature="ai_image_editor",
                required_env="OPENAI_API_KEY",
            )

        context_prefix = ""
        if history:
            joined = " -> ".join(history[-6:])
            context_prefix = f"Previous edits already applied (preserve them): {joined}. "

        full_prompt = (
            f"{context_prefix}Apply this exact photo edit naturally and realistically. "
            f"Do NOT alter people's facial identity unless explicitly asked: {instruction}"
        )

        ext = "png" if mime_type == "image/png" else "jpg"
        files = {
            "image": (f"input.{ext}", image_bytes, mime_type),
        }
        if mask_bytes:
            files["mask"] = ("mask.png", mask_bytes, "image/png")

        data = {
            "model": self.image_model,
            "prompt": full_prompt,
        }
        headers = {
            "Authorization": f"Bearer {self.api_key}",
        }

        async with httpx.AsyncClient(timeout=90.0) as client:
            resp = await client.post(
                self.edit_url,
                headers=headers,
                data=data,
                files=files,
            )

        if resp.status_code >= 400:
            raise ProviderRequestError(
                f"OpenAI Images API error ({resp.status_code}): {resp.text[:300]}"
            )

        body = resp.json()
        try:
            b64_img = body["data"][0]["b64_json"]
            out_bytes = base64.b64decode(b64_img)
        except (KeyError, IndexError, ValueError) as exc:
            raise ProviderRequestError("Unexpected OpenAI Images API response.") from exc

        return out_bytes, "image/png", "تم تطبيق التعديل المطلوب بنجاح."
