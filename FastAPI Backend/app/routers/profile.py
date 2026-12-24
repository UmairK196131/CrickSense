from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.config import get_settings
from app.constants import PHOTO_EXTENSIONS
from app.database import get_db
from app.dependencies.authentication import get_current_user
from app.models import BowlerProfile, User
from app.schemas.profile import ProfileOut, ProfileUpdate
from app.services.stats_service import career_stats
from app.services.storage import delete_file, save_upload

router = APIRouter(prefix="/profile", tags=["Profile"])


def _ensure_profile(user: User, db: Session) -> BowlerProfile:
    if user.profile is None:
        user.profile = BowlerProfile()
        db.commit()
    return user.profile


def _profile_out(user: User, db: Session) -> ProfileOut:
    profile = _ensure_profile(user, db)
    stats = career_stats(db, user)
    return ProfileOut(
        user_id=user.id,
        full_name=user.full_name,
        email=user.email,
        age=profile.age,
        bowling_style=profile.bowling_style,
        bowling_arm=profile.bowling_arm,
        height=profile.height,
        has_profile_picture=bool(profile.profile_picture),
        profile_picture_url="/profile/photo" if profile.profile_picture else None,
        stats={k: stats[k] for k in ("total_sessions", "total_deliveries", "average_speed", "best_speed", "accuracy", "consistency_score")},
    )


@router.get("", response_model=ProfileOut)
def get_profile(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return _profile_out(user, db)


@router.put("", response_model=ProfileOut)
def update_profile(body: ProfileUpdate, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    profile = _ensure_profile(user, db)
    data = body.model_dump(exclude_unset=True)
    if "full_name" in data:
        name = " ".join((data.pop("full_name") or "").split())
        if len(name) < 2:
            raise HTTPException(422, "Full name must be at least 2 characters.")
        user.full_name = name
    for field, value in data.items():
        setattr(profile, field, value)
    db.commit()
    return _profile_out(user, db)


@router.post("/photo", response_model=ProfileOut)
async def upload_photo(photo: UploadFile = File(...), user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    settings = get_settings()
    if photo.content_type and not photo.content_type.startswith(("image/", "application/octet-stream")):
        raise HTTPException(status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, "Please upload an image file.")
    file_name, _ = await save_upload(photo, settings.photo_dir, PHOTO_EXTENSIONS, settings.max_photo_size_mb * 1024 * 1024)
    profile = _ensure_profile(user, db)
    if profile.profile_picture:
        delete_file(settings.photo_dir / profile.profile_picture)
    profile.profile_picture = file_name
    db.commit()
    return _profile_out(user, db)


@router.get("/photo")
def get_photo(user: User = Depends(get_current_user)):
    profile = user.profile
    if not profile or not profile.profile_picture:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "No profile picture uploaded.")
    path = get_settings().photo_dir / profile.profile_picture
    if not path.exists():
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Profile picture file is missing.")
    return FileResponse(path)
