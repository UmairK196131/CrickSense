from datetime import datetime
from typing import Optional

from pydantic import BaseModel, ConfigDict


class VideoOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    session_id: int
    file_name: str
    original_name: Optional[str]
    file_size: int
    content_type: Optional[str]
    created_at: datetime
    download_url: str
