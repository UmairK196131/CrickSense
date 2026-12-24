"""Importing this package registers every table on Base.metadata."""
from app.models.user import User
from app.models.profile import BowlerProfile
from app.models.session import BowlingSession
from app.models.video import Video
from app.models.delivery import Delivery

__all__ = ["User", "BowlerProfile", "BowlingSession", "Video", "Delivery"]
