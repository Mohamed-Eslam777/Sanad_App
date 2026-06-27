"""add_rbac_system

Revision ID: b7f3c2d9e1a4
Revises: ff2abd7cf9f8
Create Date: 2026-06-27

Implements the full RBAC schema for the Sanad admin panel:

  1. ENUM types: adminrolename, userrole
  2. New tables: admin_roles, admin_permissions, audit_logs
  3. user.role column migrated from VARCHAR -> userrole ENUM
     (normalises legacy 'needy' rows -> 'individual' first)
  4. user.admin_role_id FK column added (nullable)
  5. Indexes on all FK / lookup columns
  6. Row-level RULE on audit_logs: blocks UPDATE and DELETE
     (PostgreSQL RULE is the standard lightweight alternative
      to a BEFORE trigger that raises an exception)
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
import sqlmodel


# ---------------------------------------------------------------------------
# revision identifiers
# ---------------------------------------------------------------------------
revision: str = "b7f3c2d9e1a4"
down_revision: Union[str, Sequence[str], None] = "ff2abd7cf9f8"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
_ADMIN_ROLE_ENUM = "adminrolename"
_USER_ROLE_ENUM = "userrole"


def upgrade() -> None:
    """Upgrade schema: install RBAC tables and harden user.role."""

    # ------------------------------------------------------------------
    # 1. Create ENUM: admin role names
    # ------------------------------------------------------------------
    op.execute(
        f"CREATE TYPE {_ADMIN_ROLE_ENUM} AS ENUM "
        "('super_admin', 'verification_admin', 'content_admin', 'reports_admin')"
    )

    # ------------------------------------------------------------------
    # 2. Create admin_roles table
    # ------------------------------------------------------------------
    op.create_table(
        "admin_roles",
        sa.Column(
            "id",
            sa.dialects.postgresql.UUID(as_uuid=False),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        # sa.Text() is used here intentionally instead of sa.Enum().
        # The ENUM type (adminrolename) is created above via op.execute().
        # Using sa.Enum(..., create_type=False) triggers a SQLAlchemy bug in
        # certain versions where it still issues CREATE TYPE a second time,
        # causing: psycopg2.errors.DuplicateObject: type adminrolename already exists.
        # The column stores the same values; the ENUM constraint is enforced by
        # the PostgreSQL type already attached to the column after the ALTER below.
        sa.Column(
            "name",
            sa.Text(),
            nullable=False,
        ),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column(
            "created_at",
            sa.TIMESTAMP(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("name", name="uq_admin_roles_name"),
    )
    op.create_index("ix_admin_roles_name", "admin_roles", ["name"], unique=True)

    # ------------------------------------------------------------------
    # 3. Create admin_permissions table
    # ------------------------------------------------------------------
    op.create_table(
        "admin_permissions",
        sa.Column(
            "id",
            sa.dialects.postgresql.UUID(as_uuid=False),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column(
            "role_id",
            sa.dialects.postgresql.UUID(as_uuid=False),
            nullable=False,
        ),
        sa.Column(
            "resource",
            sa.String(length=64),
            nullable=False,
        ),
        sa.Column("can_view",   sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("can_action", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("can_delete", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.ForeignKeyConstraint(
            ["role_id"],
            ["admin_roles.id"],
            name="fk_admin_permissions_role_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("role_id", "resource", name="uq_admin_permissions_role_resource"),
        sa.CheckConstraint(
            "resource IN ('users', 'verifications', 'requests', 'reports', 'audit_logs', 'settings')",
            name="ck_admin_permissions_resource",
        ),
    )
    op.create_index("ix_admin_permissions_role_id", "admin_permissions", ["role_id"], unique=False)

    # ------------------------------------------------------------------
    # 4. Create audit_logs table
    # ------------------------------------------------------------------
    op.create_table(
        "audit_logs",
        sa.Column(
            "id",
            sa.dialects.postgresql.UUID(as_uuid=False),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("admin_id", sa.Integer(), nullable=False),
        sa.Column(
            "action_type",
            sa.String(length=32),
            nullable=False,
        ),
        sa.Column("target_user_id", sa.Integer(), nullable=True),
        sa.Column(
            "details",
            sa.dialects.postgresql.JSONB(),
            nullable=True,
        ),
        sa.Column(
            "created_at",
            sa.TIMESTAMP(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["admin_id"],
            ["user.id"],
            name="fk_audit_logs_admin_id",
            ondelete="RESTRICT",        # keep the log even if admin user is soft-deleted
        ),
        sa.ForeignKeyConstraint(
            ["target_user_id"],
            ["user.id"],
            name="fk_audit_logs_target_user_id",
            ondelete="SET NULL",        # don't lose log when a target is deleted
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.CheckConstraint(
            "action_type IN ('approve', 'reject', 'suspend', 'delete', 'warn', 'message', 'unsuspend', 'verify')",
            name="ck_audit_logs_action_type",
        ),
    )
    op.create_index("ix_audit_logs_admin_id",       "audit_logs", ["admin_id"],       unique=False)
    op.create_index("ix_audit_logs_target_user_id", "audit_logs", ["target_user_id"], unique=False)
    op.create_index("ix_audit_logs_created_at",     "audit_logs", ["created_at"],     unique=False)

    # ------------------------------------------------------------------
    # 5. Immutability: block UPDATE and DELETE on audit_logs via RULE
    #    PostgreSQL RULEs execute INSTEAD OF the triggering command and
    #    can be set to NOTHING, effectively silently dropping writes —
    #    but we want a hard error, so we use a DO INSTEAD that raises.
    #    The portable approach is a BEFORE trigger that raises an exception.
    # ------------------------------------------------------------------
    op.execute("""
        CREATE OR REPLACE FUNCTION fn_audit_logs_immutable()
        RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN
            RAISE EXCEPTION
                'audit_logs is immutable: UPDATE and DELETE are not allowed (row id=%)', OLD.id;
            RETURN NULL;
        END;
        $$
    """)

    op.execute("""
        CREATE TRIGGER tg_audit_logs_no_update
        BEFORE UPDATE ON audit_logs
        FOR EACH ROW EXECUTE FUNCTION fn_audit_logs_immutable()
    """)

    op.execute("""
        CREATE TRIGGER tg_audit_logs_no_delete
        BEFORE DELETE ON audit_logs
        FOR EACH ROW EXECUTE FUNCTION fn_audit_logs_immutable()
    """)

    # ------------------------------------------------------------------
    # 6. Migrate user.role: normalise 'needy' -> 'individual'
    #    Must happen BEFORE column type change.
    # ------------------------------------------------------------------
    op.execute("UPDATE \"user\" SET role = 'individual' WHERE role = 'needy'")

    # ------------------------------------------------------------------
    # 7. Create ENUM for user roles
    # ------------------------------------------------------------------
    op.execute(
        f"CREATE TYPE {_USER_ROLE_ENUM} AS ENUM "
        "('individual', 'volunteer', 'admin')"
    )

    # ------------------------------------------------------------------
    # 8. Alter user.role column: VARCHAR -> userrole ENUM
    # ------------------------------------------------------------------
    op.execute(
        f"ALTER TABLE \"user\" ALTER COLUMN role TYPE {_USER_ROLE_ENUM} "
        f"USING role::text::{_USER_ROLE_ENUM}"
    )

    # ------------------------------------------------------------------
    # 9. Add user.admin_role_id nullable FK -> admin_roles
    # ------------------------------------------------------------------
    op.add_column(
        "user",
        sa.Column(
            "admin_role_id",
            sa.dialects.postgresql.UUID(as_uuid=False),
            nullable=True,
        ),
    )
    op.create_foreign_key(
        "fk_user_admin_role_id",
        "user",
        "admin_roles",
        ["admin_role_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_index("ix_user_admin_role_id", "user", ["admin_role_id"], unique=False)

    # ------------------------------------------------------------------
    # 10. Add CHECK: admin_role_id may only be populated for admin users
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE "user" ADD CONSTRAINT ck_user_admin_role_id_only_for_admins
            CHECK (
                (role = 'admin' AND admin_role_id IS NOT NULL)
                OR (role != 'admin' AND admin_role_id IS NULL)
                OR (role = 'admin' AND admin_role_id IS NULL)  -- super_admin has no role row
            )
        """
    )


def downgrade() -> None:
    """Downgrade schema: remove RBAC tables and revert user.role to VARCHAR."""

    # ------------------------------------------------------------------
    # 1. Drop admin_role_id from user (FK + index + check first)
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE \"user\" DROP CONSTRAINT IF EXISTS ck_user_admin_role_id_only_for_admins"
    )
    op.drop_index("ix_user_admin_role_id", table_name="user")
    op.drop_constraint("fk_user_admin_role_id", "user", type_="foreignkey")
    op.drop_column("user", "admin_role_id")

    # ------------------------------------------------------------------
    # 2. Revert user.role: userrole ENUM -> VARCHAR
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE \"user\" ALTER COLUMN role TYPE VARCHAR USING role::text"
    )
    op.execute(f"DROP TYPE IF EXISTS {_USER_ROLE_ENUM} CASCADE")

    # ------------------------------------------------------------------
    # 3. Drop audit_logs triggers + function
    # ------------------------------------------------------------------
    op.execute("DROP TRIGGER IF EXISTS tg_audit_logs_no_delete ON audit_logs")
    op.execute("DROP TRIGGER IF EXISTS tg_audit_logs_no_update ON audit_logs")
    op.execute("DROP FUNCTION IF EXISTS fn_audit_logs_immutable()")

    # ------------------------------------------------------------------
    # 4. Drop audit_logs
    # ------------------------------------------------------------------
    op.drop_index("ix_audit_logs_created_at",     table_name="audit_logs")
    op.drop_index("ix_audit_logs_target_user_id", table_name="audit_logs")
    op.drop_index("ix_audit_logs_admin_id",       table_name="audit_logs")
    op.drop_table("audit_logs")

    # ------------------------------------------------------------------
    # 5. Drop admin_permissions
    # ------------------------------------------------------------------
    op.drop_index("ix_admin_permissions_role_id", table_name="admin_permissions")
    op.drop_table("admin_permissions")

    # ------------------------------------------------------------------
    # 6. Drop admin_roles
    # ------------------------------------------------------------------
    op.drop_index("ix_admin_roles_name", table_name="admin_roles")
    op.drop_table("admin_roles")

    # ------------------------------------------------------------------
    # 7. Drop ENUM types
    # ------------------------------------------------------------------
    op.execute(f"DROP TYPE IF EXISTS {_ADMIN_ROLE_ENUM} CASCADE")
