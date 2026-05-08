"""
Security utilities — uses bcrypt directly (no passlib) to avoid the
72-byte limit error that passlib triggers during its internal backend check.
"""

import bcrypt

_BCRYPT_MAX_BYTES = 72


def _prepare(password: str) -> bytes:
    """Encode to UTF-8 and truncate to 72 bytes (bcrypt hard limit)."""
    encoded = password.encode("utf-8")
    return encoded[:_BCRYPT_MAX_BYTES]


def hash_password(password: str) -> str:
    """Hash a plain-text password with bcrypt. Returns a str for DB storage."""
    hashed = bcrypt.hashpw(_prepare(password), bcrypt.gensalt())
    return hashed.decode("utf-8")


def verify_password(plain_password: str, hashed_password: str) -> bool:
    """Verify a plain-text password against a bcrypt hash."""
    return bcrypt.checkpw(_prepare(plain_password), hashed_password.encode("utf-8"))
