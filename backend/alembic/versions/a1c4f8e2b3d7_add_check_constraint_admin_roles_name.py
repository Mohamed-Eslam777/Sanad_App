"""add_check_constraint_admin_roles_name

Revision ID: a1c4f8e2b3d7
Revises: b7f3c2d9e1a4
Create Date: 2026-07-07

Twelve schema hardening steps that fully codify the intended RBAC schema.

Steps 1-4 were the original contents of this migration, repairing objects
that drifted from the parent migration (b7f3c2d9e1a4) due to partial
execution issues discovered via pg_catalog inspection this session:

  1. ALTER admin_roles.name column TYPE → adminrolename ENUM.
  2. ADD CHECK ck_admin_roles_name on admin_roles.name.
  3. ADD UNIQUE uq_admin_roles_name on admin_roles.name.
  4. ADD UNIQUE uq_admin_permissions_role_resource on admin_permissions
     (role_id, resource).

Steps 5-12 backfill the significant portion of b7f3c2d9e1a4 that was
confirmed via direct SQL inspection to have NEVER executed against the
live local database, despite `alembic current` showing head at that
revision:

  5.  ADD CHECK ck_admin_permissions_resource on admin_permissions.resource.
  6.  ADD CHECK ck_audit_logs_action_type on audit_logs.action_type.
  7.  CREATE immutability function + triggers on audit_logs (no UPDATE/DELETE).
  8.  UPDATE legacy 'needy' role values → 'individual' (safe no-op on
      current DB, required for fresh-DB convergence).
  9.  CREATE TYPE userrole ENUM.
  10. ALTER user.role column TYPE → userrole ENUM.
  11. ADD COLUMN user.admin_role_id UUID + FK + index.
  12. ADD CHECK ck_user_admin_role_id_only_for_admins.

NOTE: op.execute() raw-SQL style is used intentionally.  This project
avoids sa.Enum() / sa.CheckConstraint() inside op.create_table() for the
admin_roles table because SQLAlchemy's create_type=False logic has a
documented version-dependent bug that re-issues CREATE TYPE, raising
DuplicateObject errors.  Raw SQL bypasses that path entirely.
"""
from typing import Sequence, Union

from alembic import op


# ---------------------------------------------------------------------------
# revision identifiers
# ---------------------------------------------------------------------------
revision: str = "a1c4f8e2b3d7"
down_revision: Union[str, Sequence[str], None] = "b7f3c2d9e1a4"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Apply all 12 schema hardening steps."""

    # ------------------------------------------------------------------
    # 1. Promote column type: TEXT → adminrolename ENUM
    #    Idempotent: if the column is already the enum, the USING cast
    #    round-trips text→enum harmlessly.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_roles
        ALTER COLUMN name TYPE adminrolename
        USING name::text::adminrolename
        """
    )

    # ------------------------------------------------------------------
    # 2. Defence-in-depth CHECK constraint
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_roles
        ADD CONSTRAINT ck_admin_roles_name
        CHECK (name IN ('super_admin', 'verification_admin', 'content_admin', 'reports_admin'))
        """
    )

    # ------------------------------------------------------------------
    # 3. Restore UNIQUE constraint on name — required by the seed
    #    script's ON CONFLICT (name) clause.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_roles
        ADD CONSTRAINT uq_admin_roles_name UNIQUE (name)
        """
    )

    # ------------------------------------------------------------------
    # 4. Restore UNIQUE constraint on admin_permissions (role_id, resource)
    #    — required by the seed script's ON CONFLICT (role_id, resource).
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_permissions
        ADD CONSTRAINT uq_admin_permissions_role_resource UNIQUE (role_id, resource)
        """
    )

    # ------------------------------------------------------------------
    # 5. CHECK on admin_permissions.resource — validates only known
    #    resource names are stored.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_permissions
        ADD CONSTRAINT ck_admin_permissions_resource
        CHECK (resource IN ('users', 'verifications', 'requests', 'reports', 'audit_logs', 'settings'))
        """
    )

    # ------------------------------------------------------------------
    # 6. CHECK on audit_logs.action_type — validates only known action
    #    types are stored.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE audit_logs
        ADD CONSTRAINT ck_audit_logs_action_type
        CHECK (action_type IN ('approve', 'reject', 'suspend', 'delete', 'warn', 'message', 'unsuspend', 'verify'))
        """
    )

    # ------------------------------------------------------------------
    # 7. Audit-log immutability: function + BEFORE triggers that
    #    prevent UPDATE and DELETE on audit_logs rows.
    # ------------------------------------------------------------------
    op.execute(
        """
        CREATE OR REPLACE FUNCTION fn_audit_logs_immutable()
        RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN
            RAISE EXCEPTION
                'audit_logs is immutable: UPDATE and DELETE are not allowed (row id=%)', OLD.id;
            RETURN NULL;
        END;
        $$
        """
    )
    op.execute(
        """
        CREATE TRIGGER tg_audit_logs_no_update
        BEFORE UPDATE ON audit_logs
        FOR EACH ROW EXECUTE FUNCTION fn_audit_logs_immutable()
        """
    )
    op.execute(
        """
        CREATE TRIGGER tg_audit_logs_no_delete
        BEFORE DELETE ON audit_logs
        FOR EACH ROW EXECUTE FUNCTION fn_audit_logs_immutable()
        """
    )

    # ------------------------------------------------------------------
    # 8. Normalise legacy role values: 'needy' → 'individual'.
    #    Safe no-op on current DB (no 'needy' rows exist), required for
    #    fresh-DB parity where rows may have been inserted with the old
    #    value.  MUST run before step 9's enum type creation.
    # ------------------------------------------------------------------
    op.execute(
        """
        UPDATE "user" SET role = 'individual' WHERE role = 'needy'
        """
    )

    # ------------------------------------------------------------------
    # 9. Create the userrole ENUM type.
    # ------------------------------------------------------------------
    op.execute(
        """
        CREATE TYPE userrole AS ENUM ('individual', 'volunteer', 'admin')
        """
    )

    # ------------------------------------------------------------------
    # 10. Alter user.role from VARCHAR to the userrole ENUM.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE "user" ALTER COLUMN role TYPE userrole USING role::text::userrole
        """
    )

    # ------------------------------------------------------------------
    # 11. Add user.admin_role_id column + FK + index.
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE "user" ADD COLUMN admin_role_id UUID
        """
    )
    op.execute(
        """
        ALTER TABLE "user" ADD CONSTRAINT fk_user_admin_role_id
        FOREIGN KEY (admin_role_id) REFERENCES admin_roles(id) ON DELETE SET NULL
        """
    )
    op.execute(
        """
        CREATE INDEX ix_user_admin_role_id ON "user" (admin_role_id)
        """
    )

    # ------------------------------------------------------------------
    # 12. CHECK: admin_role_id semantics — only meaningful for admin
    #     role.  Deliberately allows admin + NULL for the ENV-based
    #     super-admin case (no DB role row needed).
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE "user" ADD CONSTRAINT ck_user_admin_role_id_only_for_admins
        CHECK (
            (role = 'admin' AND admin_role_id IS NOT NULL)
            OR (role != 'admin' AND admin_role_id IS NULL)
            OR (role = 'admin' AND admin_role_id IS NULL)
        )
        """
    )


def downgrade() -> None:
    """Reverse all 12 steps in strict LIFO order."""

    # ------------------------------------------------------------------
    # Reverse step 12: Drop the admin_role_id CHECK constraint
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE \"user\" DROP CONSTRAINT IF EXISTS ck_user_admin_role_id_only_for_admins"
    )

    # ------------------------------------------------------------------
    # Reverse step 11: Drop index, FK, then column
    # ------------------------------------------------------------------
    op.execute(
        "DROP INDEX IF EXISTS ix_user_admin_role_id"
    )
    op.execute(
        "ALTER TABLE \"user\" DROP CONSTRAINT IF EXISTS fk_user_admin_role_id"
    )
    op.execute(
        "ALTER TABLE \"user\" DROP COLUMN IF EXISTS admin_role_id"
    )

    # ------------------------------------------------------------------
    # Reverse step 10: Revert user.role from userrole ENUM → VARCHAR
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE "user" ALTER COLUMN role TYPE VARCHAR USING role::text
        """
    )

    # ------------------------------------------------------------------
    # Reverse step 9: Drop the userrole ENUM type
    # ------------------------------------------------------------------
    op.execute(
        "DROP TYPE IF EXISTS userrole"
    )

    # ------------------------------------------------------------------
    # Reverse step 8: No-op — we do not revert 'individual' back to
    #   'needy'; that was a permanent data normalisation.
    # ------------------------------------------------------------------

    # ------------------------------------------------------------------
    # Reverse step 7: Drop triggers, then function
    # ------------------------------------------------------------------
    op.execute(
        "DROP TRIGGER IF EXISTS tg_audit_logs_no_delete ON audit_logs"
    )
    op.execute(
        "DROP TRIGGER IF EXISTS tg_audit_logs_no_update ON audit_logs"
    )
    op.execute(
        "DROP FUNCTION IF EXISTS fn_audit_logs_immutable()"
    )

    # ------------------------------------------------------------------
    # Reverse step 6: Drop CHECK on audit_logs.action_type
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE audit_logs DROP CONSTRAINT IF EXISTS ck_audit_logs_action_type"
    )

    # ------------------------------------------------------------------
    # Reverse step 5: Drop CHECK on admin_permissions.resource
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE admin_permissions DROP CONSTRAINT IF EXISTS ck_admin_permissions_resource"
    )

    # ------------------------------------------------------------------
    # Reverse step 4: Drop the admin_permissions UNIQUE constraint
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE admin_permissions DROP CONSTRAINT IF EXISTS uq_admin_permissions_role_resource"
    )

    # ------------------------------------------------------------------
    # Reverse step 3: Drop the admin_roles UNIQUE constraint
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE admin_roles DROP CONSTRAINT IF EXISTS uq_admin_roles_name"
    )

    # ------------------------------------------------------------------
    # Reverse step 2: Drop the CHECK constraint
    # ------------------------------------------------------------------
    op.execute(
        "ALTER TABLE admin_roles DROP CONSTRAINT IF EXISTS ck_admin_roles_name"
    )

    # ------------------------------------------------------------------
    # Reverse step 1: Revert column type: adminrolename ENUM → TEXT
    # ------------------------------------------------------------------
    op.execute(
        """
        ALTER TABLE admin_roles
        ALTER COLUMN name TYPE TEXT
        USING name::text
        """
    )
