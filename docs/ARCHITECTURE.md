# Architecture — AURA AI CAMERA

## High-Level Flow

```
[Flutter Mobile App (Android / iOS)]
   ├── Pro Camera (CameraController + runtime capability detection)
   ├── Local Photo Repository (preserves original image unmodified)
   ├── Local Interactive Controls (Before/After compare, 12 filter presets)
   └── AuraApiClient (HTTPS only, --dart-define=AURA_API_BASE_URL, NO API keys)
            │
            ▼ HTTPS
[FastAPI Backend Gateway]
   ├── Security & Validation (file size, MIME type, optional client key)
   ├── AI Provider Abstraction (app/ai/base.py)
   │      ├── GeminiProvider  (multimodal vision, Arabic/English assistant, editing prompts)
   │      ├── OpenAIProvider  (vision analysis + image editing endpoint)
   │      └── LocalEnhancer   (real Pillow/NumPy deterministic enhancement baseline)
   └── Routers: /health, /enhance, /editor/chat, /tools/*, /assistant/advice
```

## AI Provider Abstraction & Zero-Mock Guarantee

Every AI capability defines an explicit contract in `backend/app/ai/base.py`.
- If a cloud provider key is configured, real HTTPS requests are sent to that provider.
- For **Auto Enhance** when no cloud key is set, `LocalEnhancer` runs genuine deterministic computational photography (auto-levels, gentle shadow lift, white balance, micro-contrast, subtle denoise/sharpen) and explicitly tags the response `"engine": "local_computational"` (never claiming to be generative AI).
- For **generative editing, object removal, background replacement, upscaling, and OCR**, if no cloud key is configured, the backend raises `MissingAPIKeyError` and responds with HTTP `503 PROVIDER_NOT_CONFIGURED`. No fake output is returned.

## Original Preservation Policy

The mobile app stores every captured photo under its app documents directory with an immutable `originalPath`. Every enhanced or edited result creates a new version file appended to `PhotoItem.versions` so the user can always compare or restore the original.
