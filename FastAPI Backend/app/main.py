"""CrickSense API entry point.

Run with:  uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
Interactive API documentation: http://localhost:8000/docs
"""
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import get_settings
from app.constants import BOWLING_ARMS, BOWLING_STYLES, LENGTH_OPTIONS, LINE_OPTIONS, OUTCOME_OPTIONS
from app.database import init_db
from app.routers import auth, deliveries, profile, reports, sessions, videos

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s: %(message)s")


@asynccontextmanager
async def lifespan(_app: FastAPI):
    settings = get_settings()
    settings.video_dir.mkdir(parents=True, exist_ok=True)
    settings.photo_dir.mkdir(parents=True, exist_ok=True)
    init_db()  # creates the SQLite tables on first start
    yield


app = FastAPI(
    title="CrickSense API",
    description="Backend for the CrickSense cricket bowling performance analysis app. "
    "All statistics are calculated from values entered by the user; no AI is used.",
    version="1.0.0",
    lifespan=lifespan,
)

settings = get_settings()
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origin_list,
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

for module in (auth, profile, sessions, deliveries, videos, reports):
    app.include_router(module.router)


@app.get("/", tags=["Health"])
def health():
    return {"status": "ok", "app": "CrickSense API", "version": app.version}


@app.get("/options", tags=["Health"])
def options():
    """Option lists used by the mobile app's dropdowns."""
    return {
        "bowling_styles": BOWLING_STYLES,
        "bowling_arms": BOWLING_ARMS,
        "lines": LINE_OPTIONS,
        "lengths": LENGTH_OPTIONS,
        "outcomes": OUTCOME_OPTIONS,
    }
