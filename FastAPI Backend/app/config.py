"""Application settings.

All values can be overridden with environment variables that start with
``CRICKSENSE_`` (for example ``CRICKSENSE_SECRET_KEY``) or with a ``.env`` file
in the backend folder. Secrets are never hard-coded in the source.
"""
import logging
import secrets
from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

logger = logging.getLogger("cricksense")


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_prefix="CRICKSENSE_", env_file=".env", extra="ignore")

    app_name: str = "CrickSense API"
    secret_key: str = ""
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 60 * 24  # one day
    database_url: str = "sqlite:///./cricksense.db"
    upload_dir: str = "uploads"
    max_video_size_mb: int = 200
    max_photo_size_mb: int = 5
    cors_origins: str = "*"

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]

    @property
    def video_dir(self) -> Path:
        return Path(self.upload_dir) / "videos"

    @property
    def photo_dir(self) -> Path:
        return Path(self.upload_dir) / "photos"


@lru_cache
def get_settings() -> Settings:
    settings = Settings()
    if not settings.secret_key:
        # Development fallback: a random key means tokens stop working after a restart.
        settings.secret_key = secrets.token_hex(32)
        logger.warning("CRICKSENSE_SECRET_KEY is not set; using a temporary random key (development only).")
    return settings
