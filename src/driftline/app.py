from __future__ import annotations

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from driftline.api.routes import router
from driftline.config import Settings
from driftline.inference.llm import build_enricher
from driftline.inference.service import InferenceService
from driftline.store.repository import Repository

WEB_DIR = Path(__file__).resolve().parent / "web"


def create_app(settings: Settings | None = None) -> FastAPI:
    resolved = settings or Settings.from_env()
    repo = Repository(resolved.db_path)
    inference = InferenceService(
        repo,
        enricher=build_enricher(resolved.llm_enabled),
        window_days=30,
    )

    @asynccontextmanager
    async def lifespan(_: FastAPI) -> AsyncIterator[None]:
        # Repository opens a short-lived connection per operation; nothing to
        # close here, but the lifespan hook keeps a clean startup/shutdown seam.
        yield

    app = FastAPI(
        title="Driftline",
        version="0.1.0",
        description="Local-first thought repository and 30-day mindspace observatory.",
        docs_url="/api/docs",
        redoc_url=None,
        openapi_url="/api/openapi.json",
        lifespan=lifespan,
    )
    app.state.settings = resolved
    app.state.repo = repo
    app.state.inference = inference

    app.include_router(router)

    if WEB_DIR.is_dir():
        app.mount(
            "/static",
            StaticFiles(directory=WEB_DIR),
            name="static",
        )

    @app.get("/", include_in_schema=False)
    def index() -> FileResponse:
        return FileResponse(
            WEB_DIR / "index.html",
            media_type="text/html",
            headers={"Cache-Control": "no-store"},
        )

    return app
