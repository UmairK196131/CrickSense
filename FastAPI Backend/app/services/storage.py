"""Safe file storage for uploaded videos and profile pictures."""
import os
import uuid
from pathlib import Path

from fastapi import HTTPException, UploadFile, status

CHUNK_SIZE = 1024 * 1024  # read uploads 1 MB at a time so large videos do not fill memory


def safe_extension(filename: str | None, allowed: tuple[str, ...]) -> str:
    ext = Path(filename or "").suffix.lower()
    if ext not in allowed:
        raise HTTPException(
            status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            f"Unsupported file type '{ext or 'none'}'. Allowed: {', '.join(allowed)}.",
        )
    return ext


async def save_upload(upload: UploadFile, folder: Path, allowed_ext: tuple[str, ...], max_bytes: int) -> tuple[str, int]:
    """Save an upload under a random file name and return (file_name, size_in_bytes).

    * The original name is never used on disk, which prevents path traversal
      ("../../etc") and name clashes.
    * The size limit is checked while reading, so an oversized file is rejected
      without being fully stored.
    """
    ext = safe_extension(upload.filename, allowed_ext)
    folder.mkdir(parents=True, exist_ok=True)
    file_name = f"{uuid.uuid4().hex}{ext}"
    target = folder / file_name
    size = 0
    try:
        with open(target, "wb") as out:
            while chunk := await upload.read(CHUNK_SIZE):
                size += len(chunk)
                if size > max_bytes:
                    raise HTTPException(
                        413,
                        f"File is too large. Maximum size is {max_bytes // (1024 * 1024)} MB.",
                    )
                out.write(chunk)
    except BaseException:
        target.unlink(missing_ok=True)
        raise
    if size == 0:
        target.unlink(missing_ok=True)
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "The uploaded file is empty.")
    return file_name, size


def delete_file(path: Path) -> None:
    try:
        os.remove(path)
    except FileNotFoundError:
        pass
