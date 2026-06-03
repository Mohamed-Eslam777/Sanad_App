"""
Shared file-validation utilities for the Sanad API.

Usage:
    from app.utils.file_validation import validate_upload_file
    validate_upload_file(file, allowed_types=["image/jpeg", "image/png"])
"""
import os

from fastapi import HTTPException, UploadFile

# Magic bytes (file signatures) for allowed types
_MAGIC_BYTES: dict[str, list[bytes]] = {
    "image/jpeg": [b"\xff\xd8\xff"],
    "image/png":  [b"\x89PNG"],
    "audio/mpeg": [b"ID3", b"\xff\xfb", b"\xff\xf3", b"\xff\xf2"],
    "audio/wav":  [b"RIFF"],
    "audio/ogg":  [b"OggS"],
    "audio/mp4":  [b"\x00\x00\x00\x1c", b"\x00\x00\x00\x20"],
}

_ALLOWED_EXTENSIONS: dict[str, list[str]] = {
    "image/jpeg": [".jpg", ".jpeg"],
    "image/png":  [".png"],
    "audio/mpeg": [".mp3"],
    "audio/wav":  [".wav"],
    "audio/ogg":  [".ogg"],
    "audio/mp4":  [".m4a", ".mp4"],
}

MAX_IMAGE_SIZE = 5 * 1024 * 1024   # 5 MB
MAX_AUDIO_SIZE = 10 * 1024 * 1024  # 10 MB


async def validate_upload_file(
    file: UploadFile,
    allowed_types: list[str],
    max_size: int = MAX_IMAGE_SIZE,
) -> bytes:
    """
    Validate an uploaded file by:
      1. Checking the file extension against the allowlist.
      2. Reading the file contents and checking the size limit.
      3. Verifying the magic bytes match the declared type.

    Returns the full file contents (bytes) so the caller does not need
    to read the file a second time.

    Raises HTTPException 400 on any validation failure.
    """
    # 1. Extension check
    if file.filename:
        ext = os.path.splitext(file.filename)[1].lower()
        allowed_exts: list[str] = []
        for t in allowed_types:
            allowed_exts.extend(_ALLOWED_EXTENSIONS.get(t, []))
        if ext not in allowed_exts:
            raise HTTPException(
                status_code=400,
                detail=f"نوع الملف غير مسموح به. الامتدادات المسموحة: {', '.join(allowed_exts)}",
            )

    # 2. Read contents + size check
    contents = await file.read()
    if len(contents) > max_size:
        raise HTTPException(
            status_code=400,
            detail=f"حجم الملف كبير جداً. الحد الأقصى {max_size // (1024 * 1024)} ميجابايت",
        )
    if len(contents) == 0:
        raise HTTPException(status_code=400, detail="الملف فارغ")

    # 3. Magic-byte check
    for mime_type in allowed_types:
        signatures = _MAGIC_BYTES.get(mime_type, [])
        for sig in signatures:
            if contents.startswith(sig):
                # Reset file position so caller can re-read if needed
                await file.seek(0)
                return contents

    raise HTTPException(
        status_code=400,
        detail="محتوى الملف لا يطابق نوعه. يُرجى رفع ملف صحيح.",
    )
