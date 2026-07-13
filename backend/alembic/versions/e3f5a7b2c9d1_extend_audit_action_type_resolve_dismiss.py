"""
e3f5a7b2c9d1_extend_audit_action_type_resolve_dismiss.py
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Extend ck_audit_logs_action_type to include 'resolve' and 'dismiss'.

Revision ID: e3f5a7b2c9d1
Revises: c8d4e5f6a7b9
Create Date: 2026-07-13

Background
----------
reports.py's resolve_report / dismiss_report routes were wired to
require_permission("reports", "action") in commit d0b2561, but audit
logging was explicitly deferred because neither 'resolve' nor 'dismiss'
was a valid value in the ck_audit_logs_action_type CHECK constraint.

The original constraint (from migration a1c4f8e2b3d7) allows:
    approve, reject, suspend, unsuspend, delete, warn, message, verify

This migration extends it to 10 values by adding 'resolve' and 'dismiss'.
No existing rows are affected — the DROP + ADD replaces the constraint
definition only; existing rows satisfy both the old and new constraint.

Upgrade strategy
----------------
1. DROP CONSTRAINT ck_audit_logs_action_type
2. ADD CONSTRAINT ck_audit_logs_action_type with 10 allowed values

Downgrade strategy (clean rollback)
------------------------------------
1. DELETE any rows whose action_type is 'resolve' or 'dismiss'
   (rollback cannot be clean if such rows exist — we warn and proceed)
2. DROP CONSTRAINT (new 10-value version)
3. ADD CONSTRAINT with original 8 values

Security note
-------------
The constraint is immutable at the row level (INSERT-only audit_logs).
Adding new values is additive — it cannot weaken existing entries.
"""

from __future__ import annotations

import logging

from alembic import op

logger = logging.getLogger(__name__)

revision = "e3f5a7b2c9d1"
down_revision = "c8d4e5f6a7b9"
branch_labels = None
depends_on = None

# ---------------------------------------------------------------------------
# Constraint values
# ---------------------------------------------------------------------------

_ORIGINAL_8 = [
    "approve", "reject", "suspend", "unsuspend",
    "delete", "warn", "message", "verify",
]

_EXTENDED_10 = _ORIGINAL_8 + ["resolve", "dismiss"]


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
        "Extending ck_audit_logs_action_type from 8 to 10 allowed values "
        "(adding: resolve, dismiss)"
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_EXTENDED_10),
    )

    logger.info("ck_audit_logs_action_type extended successfully.")


# ---------------------------------------------------------------------------
# Downgrade
# ---------------------------------------------------------------------------

def downgrade() -> None:
    """Roll back the constraint extension to the original 8 values.

    IMPORTANT LIMITATION: audit_logs has a DB-level immutability trigger
    (fn_audit_logs_immutable) that blocks DELETE on all rows. If any audit
    rows with action_type = 'resolve' or 'dismiss' exist, this downgrade
    CANNOT proceed — rolling back the constraint with such rows present
    would leave the table in an inconsistent state.

    This downgrade raises an explicit error if such rows exist.
    If no such rows exist, it cleanly restores the original 8-value constraint.
    """
    from alembic import op as _op
    from sqlalchemy import text as _text

    # Check for existing resolve/dismiss rows before attempting rollback.
    conn = _op.get_bind()
    count = conn.execute(
        _text("SELECT COUNT(*) FROM audit_logs WHERE action_type IN ('resolve', 'dismiss')")
    ).scalar()

    if count > 0:
        raise RuntimeError(
            f"Cannot downgrade e3f5a7b2c9d1: {count} audit_logs row(s) have "
            f"action_type 'resolve' or 'dismiss'. The fn_audit_logs_immutable "
            f"trigger prevents deleting these rows. This migration cannot be "
            f"reversed once resolve/dismiss audit entries exist in the immutable "
            f"audit trail. Contact a DBA to manually drop and recreate the "
            f"constraint if downgrade is absolutely necessary."
        )

    logger.info(
        "No resolve/dismiss rows found — safely restoring original 8-value constraint."
    )

    op.drop_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        type_="check",
    )

    op.create_check_constraint(
        "ck_audit_logs_action_type",
        "audit_logs",
        _constraint_sql(_ORIGINAL_8),
    )

    logger.info("ck_audit_logs_action_type rolled back to original 8 values.")

