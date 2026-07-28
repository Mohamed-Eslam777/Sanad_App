"""
f1a2b3c4d5e6_extend_audit_action_type_view_chat.py
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Extend ck_audit_logs_action_type to include 'view_chat'.

Revision ID: f1a2b3c4d5e6
Revises: cabdd69bd0ff
Create Date: 2026-07-28

Background
----------
admin.py's GET /admin/chat-history/{request_id} endpoint was improved to
record an audit event on every successful chat-history access.  The new
action type 'view_chat' is used for these entries, but the
ck_audit_logs_action_type CHECK constraint on the audit_logs table still
only allows the previous 12 values, causing PostgreSQL to reject inserts.

The previous constraint (from migration cabdd69bd0ff) allows:
    approve, reject, suspend, unsuspend, delete, warn, message, verify,
    resolve, dismiss, assign_role, revoke_role

This migration extends it to 13 values by adding 'view_chat'.

Upgrade strategy
----------------
1. DROP CONSTRAINT ck_audit_logs_action_type
2. ADD CONSTRAINT ck_audit_logs_action_type with 13 allowed values

Downgrade strategy (clean rollback)
------------------------------------
1. Check for any rows whose action_type is 'view_chat'.
   The fn_audit_logs_immutable trigger prevents deleting such rows, so if
   any exist, the downgrade raises an error.
2. DROP CONSTRAINT (new 13-value version)
3. ADD CONSTRAINT with the previous 12 values

Security note
-------------
The constraint is immutable at the row level (INSERT-only audit_logs).
Adding new values is additive — it cannot weaken existing entries.
"""

from __future__ import annotations

import logging

from alembic import op

logger = logging.getLogger(__name__)

revision = "f1a2b3c4d5e6"
down_revision = "a902a75ec103"
branch_labels = None
depends_on = None

# ---------------------------------------------------------------------------
# Constraint values
# ---------------------------------------------------------------------------

_PREVIOUS_12 = [
    "approve", "reject", "suspend", "unsuspend",
    "delete", "warn", "message", "verify",
    "resolve", "dismiss", "assign_role", "revoke_role",
]

_EXTENDED_13 = _PREVIOUS_12 + ["view_chat"]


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
        "Extending ck_audit_logs_action_type from 12 to 13 allowed values "
        "(adding: view_chat)"
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_EXTENDED_13),
    )

    logger.info("ck_audit_logs_action_type extended successfully.")


# ---------------------------------------------------------------------------
# Downgrade
# ---------------------------------------------------------------------------

def downgrade() -> None:
    """Roll back the constraint extension to the previous 12 values.

    IMPORTANT LIMITATION: audit_logs has a DB-level immutability trigger
    (fn_audit_logs_immutable) that blocks DELETE on all rows. If any audit
    rows with action_type = 'view_chat' exist, this downgrade CANNOT proceed —
    rolling back the constraint with such rows present would leave the table
    in an inconsistent state.

    This downgrade raises an explicit error if such rows exist.
    If no such rows exist, it cleanly restores the previous 12-value constraint.
    """
    from alembic import op as _op
    from sqlalchemy import text as _text

    # Check for existing view_chat rows before attempting rollback.
    conn = _op.get_bind()
    count = conn.execute(
        _text("SELECT COUNT(*) FROM audit_logs WHERE action_type = 'view_chat'")
    ).scalar()

    if count > 0:
        raise RuntimeError(
            f"Cannot downgrade f1a2b3c4d5e6: {count} audit_logs row(s) have "
            f"action_type 'view_chat'. The fn_audit_logs_immutable trigger "
            f"prevents deleting these rows. This migration cannot be reversed "
            f"once view_chat audit entries exist in the immutable audit trail. "
            f"Contact a DBA to manually drop and recreate the constraint if "
            f"downgrade is absolutely necessary."
        )

    logger.info(
        "No view_chat rows found — safely restoring previous 12-value constraint."
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_PREVIOUS_12),
    )

    logger.info("ck_audit_logs_action_type rolled back to previous 12 values.")
