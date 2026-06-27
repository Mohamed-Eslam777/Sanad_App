"""
scripts/seed_admin_roles.py
════════════════════════════
Idempotent seed script: populates the admin_roles and admin_permissions tables.

Design
──────
• Uses INSERT ... ON CONFLICT DO NOTHING (idempotent — safe to run many times).
• Reads DATABASE_URL from environment (via .env or Docker environment injection).
• Does NOT use SQLModel.create_all() — schema is owned by Alembic.
• Compatible with both direct Python execution and Docker exec.

Docker usage
─────────────
    docker compose exec backend python /app/scripts/seed_admin_roles.py

Local usage (Windows host, venv activated)
───────────────────────────────────────────
    cd c:\\Projects\\Sanad_Project\\backend
    python ../scripts/seed_admin_roles.py

Permissions matrix seeded
──────────────────────────
| Resource      | super | verification | content | reports |
|---------------|-------|-------------|---------|---------|
| users         | V A D |  V           |  V      |  V      |
| verifications | V A   |  V A         |         |         |
| requests      | V A   |              |  V A    |         |
| reports       | V A   |              |         |  V A    |
| audit_logs    | V     |              |         |         |
| settings      | V A D |              |         |         |

Legend: V=can_view  A=can_action  D=can_delete
"""

from __future__ import annotations

import os
import sys
import logging

# ---------------------------------------------------------------------------
# Path bootstrap — allows running from any directory
# ---------------------------------------------------------------------------
_SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
_BACKEND_DIR = os.path.join(_SCRIPT_DIR, "..", "backend")
if _BACKEND_DIR not in sys.path:
    sys.path.insert(0, _BACKEND_DIR)

from dotenv import load_dotenv  # noqa: E402  (import after path setup)

# Try backend/.env first, then project root .env
for _env_candidate in (
    os.path.join(_BACKEND_DIR, ".env"),
    os.path.join(_SCRIPT_DIR, "..", ".env"),
):
    if os.path.exists(_env_candidate):
        load_dotenv(_env_candidate)
        break

from sqlmodel import Session, create_engine  # noqa: E402
from sqlalchemy import text                           # noqa: E402

logging.basicConfig(level=logging.INFO, format="%(levelname)s  %(message)s")
log = logging.getLogger("seed_admin_roles")


# ---------------------------------------------------------------------------
# DB connection
# ---------------------------------------------------------------------------
DATABASE_URL = os.getenv("DATABASE_URL")
if not DATABASE_URL:
    log.error("DATABASE_URL is not set. Cannot connect to the database.")
    sys.exit(1)

engine = create_engine(DATABASE_URL, echo=False)


# ---------------------------------------------------------------------------
# Seed data definitions
# ---------------------------------------------------------------------------

ROLES = [
    {
        "name": "super_admin",
        "description": "المشرف الأعلى — صلاحيات كاملة على جميع الموارد",
    },
    {
        "name": "verification_admin",
        "description": "مشرف التوثيق — مسؤول عن مراجعة وتوثيق المتطوعين",
    },
    {
        "name": "content_admin",
        "description": "مشرف المحتوى — مسؤول عن إدارة طلبات المساعدة",
    },
    {
        "name": "reports_admin",
        "description": "مشرف البلاغات — مسؤول عن مراجعة الشكاوى والبلاغات",
    },
]

# Permissions matrix: (role_name, resource, can_view, can_action, can_delete)
PERMISSIONS: list[tuple[str, str, bool, bool, bool]] = [
    # super_admin — full access to everything
    ("super_admin", "users",         True,  True,  True),
    ("super_admin", "verifications", True,  True,  False),
    ("super_admin", "requests",      True,  True,  False),
    ("super_admin", "reports",       True,  True,  False),
    ("super_admin", "audit_logs",    True,  False, False),
    ("super_admin", "settings",      True,  True,  True),
    # verification_admin — view + action on users & verifications only
    ("verification_admin", "users",         True,  False, False),
    ("verification_admin", "verifications", True,  True,  False),
    ("verification_admin", "requests",      False, False, False),
    ("verification_admin", "reports",       False, False, False),
    ("verification_admin", "audit_logs",    False, False, False),
    ("verification_admin", "settings",      False, False, False),
    # content_admin — view + action on users & requests only
    ("content_admin", "users",         True,  False, False),
    ("content_admin", "verifications", False, False, False),
    ("content_admin", "requests",      True,  True,  False),
    ("content_admin", "reports",       False, False, False),
    ("content_admin", "audit_logs",    False, False, False),
    ("content_admin", "settings",      False, False, False),
    # reports_admin — view + action on users & reports only
    ("reports_admin", "users",         True,  False, False),
    ("reports_admin", "verifications", False, False, False),
    ("reports_admin", "requests",      False, False, False),
    ("reports_admin", "reports",       True,  True,  False),
    ("reports_admin", "audit_logs",    False, False, False),
    ("reports_admin", "settings",      False, False, False),
]


# ---------------------------------------------------------------------------
# Seed functions
# ---------------------------------------------------------------------------

def seed_roles(session: Session) -> dict[str, str]:
    """Insert roles idempotently. Returns {role_name: role_id}."""
    role_ids: dict[str, str] = {}

    for role_data in ROLES:
        # Use raw SQL for idempotent upsert — session.execute() is correct for
        # text() queries; session.exec() is SQLModel-ORM-only and wraps text()
        # in an extra SELECT, producing invalid SQL.
        result = session.execute(
            text(
                """
                INSERT INTO admin_roles (name, description)
                VALUES (:name, :description)
                ON CONFLICT (name) DO UPDATE
                    SET description = EXCLUDED.description
                RETURNING id
                """
            ),
            {
                "name": role_data["name"],
                "description": role_data["description"],
            },
        )
        row = result.fetchone()
        role_id = str(row[0])
        role_ids[role_data["name"]] = role_id
        log.info("  Role '%s'  id=%s", role_data["name"], role_id)

    return role_ids


def seed_permissions(session: Session, role_ids: dict[str, str]) -> int:
    """Insert permissions idempotently. Returns count of rows upserted."""
    count = 0
    for role_name, resource, can_view, can_action, can_delete in PERMISSIONS:
        role_id = role_ids.get(role_name)
        if not role_id:
            log.warning("  Skipping permission for unknown role '%s'", role_name)
            continue

        session.execute(
            text(
                """
                INSERT INTO admin_permissions
                    (role_id, resource, can_view, can_action, can_delete)
                VALUES
                    (:role_id, :resource, :can_view, :can_action, :can_delete)
                ON CONFLICT (role_id, resource) DO UPDATE
                    SET can_view   = EXCLUDED.can_view,
                        can_action = EXCLUDED.can_action,
                        can_delete = EXCLUDED.can_delete
                """
            ),
            {
                "role_id": role_id,
                "resource": resource,
                "can_view": can_view,
                "can_action": can_action,
                "can_delete": can_delete,
            },
        )
        count += 1

    return count


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main() -> None:
    log.info("═" * 60)
    log.info("Sanad RBAC seed — admin_roles + admin_permissions")
    log.info("═" * 60)

    with Session(engine) as session:
        log.info("▶ Seeding admin roles …")
        role_ids = seed_roles(session)
        log.info("  %d roles upserted.", len(role_ids))

        log.info("▶ Seeding permissions matrix …")
        perm_count = seed_permissions(session, role_ids)
        log.info("  %d permission rows upserted.", perm_count)

        session.commit()

    log.info("═" * 60)
    log.info("✅ Seed complete.  Run inside Docker:")
    log.info("   docker compose exec backend python /app/scripts/seed_admin_roles.py")
    log.info("═" * 60)


if __name__ == "__main__":
    main()
