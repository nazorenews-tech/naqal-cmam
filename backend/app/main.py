from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.config import get_settings
from app.routers import assistant, editor, enhance, health, tools

settings = get_settings()

app = FastAPI(
    title=settings.app_name,
    description="Secure AI Gateway for AURA AI CAMERA — Capture Reality. Enhance Beyond.",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router)
app.include_router(enhance.router)
app.include_router(editor.router)
app.include_router(tools.router)
app.include_router(assistant.router)


@app.get("/")
async def root():
    return {
        "app": settings.app_name,
        "tagline": "Capture Reality. Enhance Beyond.",
        "docs": "/docs",
        "health": "/api/v1/health",
    }
