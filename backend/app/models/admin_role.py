"""
SQLModel models for RBAC tables.

These models are used for ORM queries only.
Schema creation is handled exclusively by Alembic — never by SQLModel.create_all().
"""

from __future__ import annotations

import enum
from typing import Optional
from datetime import datetime

from sqlmodel import SQLModel, Field
from sqlalchemy import Column, text
from sqlalchemy.dialects.postgresql import UUID as PG_UUID, JSONB


# ---------------------------------------------------------------------------
# Enums (Python-side mirrors of the PostgreSQL ENUM types)
# ---------------------------------------------------------------------------

class AdminRoleName(str, enum.Enum):
    super_admin        = "super_admin"
    verification_admin = "verification_admin"
    content_admin      = "content_admin"
    reports_admin      = "reports_admin"


class UserRole(str, enum.Enum):
    individual = "individual"
    volunteer  = "volunteer"
    admin      = "admin"


class AuditActionType(str, enum.Enum):
    approve   = "approve"
    reject    = "reject"
    suspend   = "suspend"
    unsuspend = "unsuspend"
    delete    = "delete"
    warn      = "warn"
    message   = "message"
    verify    = "verify"
    resolve     = "resolve"
    dismiss     = "dismiss"
    assign_role = "assign_role"
    revoke_role = "revoke_role"
    view_chat   = "view_chat"


# ---------------------------------------------------------------------------
# AdminRole
# ---------------------------------------------------------------------------

class AdminRole(SQLModel, table=True):
    """Maps to the `admin_roles` table.

    PK is a server-generated UUID (gen_random_uuid()).
    We store it as str to avoid importing uuid everywhere.
    """

    __tablename__ = "admin_roles"

    id: Optional[str] = Field(
        default=None,
        sa_column=Column(
            PG_UUID(as_uuid=False),
            primary_key=True,
            server_default=text("gen_random_uuid()"),
            nullable=False,
        ),
    )
    name: AdminRoleName = Field(nullable=False)
    description: Optional[str] = Field(default=None, nullable=True)
    created_at: Optional[datetime] = Field(
        default=None,
        sa_column=Column(
            "created_at",
            __import__("sqlalchemy").TIMESTAMP(timezone=True),
            server_default=text("now()"),
            nullable=False,
        ),
    )


# ---------------------------------------------------------------------------
# AdminPermission
# ---------------------------------------------------------------------------

class AdminPermission(SQLModel, table=True):
    """Maps to the `admin_permissions` table.

    One row per (role_id, resource) pair.
    """

    __tablename__ = "admin_permissions"

    id: Optional[str] = Field(
        default=None,
        sa_column=Column(
            PG_UUID(as_uuid=False),
            primary_key=True,
            server_default=text("gen_random_uuid()"),
            nullable=False,
        ),
    )
    role_id: str = Field(
        sa_column=Column(
            PG_UUID(as_uuid=False),
            __import__("sqlalchemy").ForeignKey(
                "admin_roles.id",
                ondelete="CASCADE",
                name="fk_admin_permissions_role_id",
            ),
            nullable=False,
            index=True,
        )
    )
    resource: str = Field(max_length=64, nullable=False)
    can_view:   bool = Field(default=False, nullable=False)
    can_action: bool = Field(default=False, nullable=False)
    can_delete: bool = Field(default=False, nullable=False)


# ---------------------------------------------------------------------------
# AuditLog
# ---------------------------------------------------------------------------

class AuditLog(SQLModel, table=True):
    """Maps to the `audit_logs` table.

    INSERT-only by design.  UPDATE and DELETE are blocked at DB level
    by triggers installed in the Alembic migration.
    """

    __tablename__ = "audit_logs"

    id: Optional[str] = Field(
        default=None,
        sa_column=Column(
            PG_UUID(as_uuid=False),
            primary_key=True,
            server_default=text("gen_random_uuid()"),
            nullable=False,
        ),
    )
    admin_id: int = Field(
        sa_column=Column(
            __import__("sqlalchemy").Integer(),
            __import__("sqlalchemy").ForeignKey(
                "user.id",
                ondelete="RESTRICT",
                name="fk_audit_logs_admin_id",
            ),
            nullable=False,
            index=True,
        )
    )
    action_type: str = Field(max_length=32, nullable=False)
    target_user_id: Optional[int] = Field(
        default=None,
        sa_column=Column(
            __import__("sqlalchemy").Integer(),
            __import__("sqlalchemy").ForeignKey(
                "user.id",
                ondelete="SET NULL",
                name="fk_audit_logs_target_user_id",
            ),
            nullable=True,
            index=True,
        ),
    )
    details: Optional[dict] = Field(
        default=None,
        sa_column=Column(JSONB, nullable=True),
    )
    created_at: Optional[datetime] = Field(
        default=None,
        sa_column=Column(
            "created_at",
            __import__("sqlalchemy").TIMESTAMP(timezone=True),
            server_default=text("now()"),
            nullable=False,
            index=True,
        ),
    )
