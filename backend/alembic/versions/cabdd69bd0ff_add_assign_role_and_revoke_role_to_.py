"""
cabdd69bd0ff_add_assign_role_and_revoke_role_to_.py
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Extend ck_audit_logs_action_type to include 'assign_role' and 'revoke_role'.

Revision ID: cabdd69bd0ff
Revises: e3f5a7b2c9d1
Create Date: 2026-07-13 22:43:27.285532

Background
----------
admin_roles.py's PATCH /admin/users/{user_id}/role endpoint handles both
granting and revoking admin roles. Neither action writes an audit log entry
because 'assign_role' and 'revoke_role' are not valid values in the
ck_audit_logs_action_type CHECK constraint.

The previous constraint (from migration e3f5a7b2c9d1) allows:
    approve, reject, suspend, unsuspend, delete, warn, message, verify,
    resolve, dismiss

This migration extends it to 12 values by adding 'assign_role' and
'revoke_role'.

Upgrade strategy
----------------
1. DROP CONSTRAINT ck_audit_logs_action_type
2. ADD CONSTRAINT ck_audit_logs_action_type with 12 allowed values

Downgrade strategy (clean rollback)
------------------------------------
1. Check for any rows whose action_type is 'assign_role' or 'revoke_role'.
   The fn_audit_logs_immutable trigger prevents deleting such rows, so if
   any exist, the downgrade raises an error.
2. DROP CONSTRAINT (new 12-value version)
3. ADD CONSTRAINT with the previous 10 values

Security note
-------------
The constraint is immutable at the row level (INSERT-only audit_logs).
Adding new values is additive — it cannot weaken existing entries.
"""

from __future__ import annotations

import logging

from alembic import op

logger = logging.getLogger(__name__)

revision = "cabdd69bd0ff"
down_revision = "e3f5a7b2c9d1"
branch_labels = None
depends_on = None

# ---------------------------------------------------------------------------
# Constraint values
# ---------------------------------------------------------------------------

_PREVIOUS_10 = [
    "approve", "reject", "suspend", "unsuspend",
    "delete", "warn", "message", "verify",
    "resolve", "dismiss",
]

_EXTENDED_12 = _PREVIOUS_10 + ["assign_role", "revoke_role"]


def _constraint_sql(values: list[str]) -> str:
    """Build the CHECK expression body for the given list of action_type values."""
    quoted = ", ".join(f"'{v}'::character varying" for v in values)
    return (
        f"((action_type)::text = ANY "
        f"((ARRAY[{quoted}])::text[]))"
    )


# ---------------------------------------------------------------------------
# Upgrade
# ---------------------------------------------------------------------------

def upgrade() -> None:
    logger.info(
        "Extending ck_audit_logs_action_type from 10 to 12 allowed values "
        "(adding: assign_role, revoke_role)"
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_EXTENDED_12),
    )

    logger.info("ck_audit_logs_action_type extended successfully.")


# ---------------------------------------------------------------------------
# Downgrade
# ---------------------------------------------------------------------------

def downgrade() -> None:
    """Roll back the constraint extension to the previous 10 values.

    IMPORTANT LIMITATION: audit_logs has a DB-level immutability trigger
    (fn_audit_logs_immutable) that blocks DELETE on all rows. If any audit
    rows with action_type = 'assign_role' or 'revoke_role' exist, this
    downgrade CANNOT proceed — rolling back the constraint with such rows
    present would leave the table in an inconsistent state.

    This downgrade raises an explicit error if such rows exist.
    If no such rows exist, it cleanly restores the previous 10-value constraint.
    """
    from alembic import op as _op
    from sqlalchemy import text as _text

    # Check for existing assign_role/revoke_role rows before attempting rollback.
    conn = _op.get_bind()
    count = conn.execute(
        _text("SELECT COUNT(*) FROM audit_logs WHERE action_type IN ('assign_role', 'revoke_role')")
    ).scalar()

    if count > 0:
        raise RuntimeError(
            f"Cannot downgrade cabdd69bd0ff: {count} audit_logs row(s) have "
            f"action_type 'assign_role' or 'revoke_role'. The fn_audit_logs_immutable "
            f"trigger prevents deleting these rows. This migration cannot be "
            f"reversed once assign_role/revoke_role audit entries exist in the "
            f"immutable audit trail. Contact a DBA to manually drop and recreate "
            f"the constraint if downgrade is absolutely necessary."
        )

    logger.info(
        "No assign_role/revoke_role rows found — safely restoring previous 10-value constraint."
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_PREVIOUS_10),
    )

    logger.info("ck_audit_logs_action_type rolled back to previous 10 values.")
