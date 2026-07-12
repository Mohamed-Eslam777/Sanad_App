"""fix_helprequeststatus_enum_to_lowercase

Revision ID: c8d4e5f6a7b9
Revises: a1c4f8e2b3d7
Create Date: 2026-07-12

Fix data drift: migration ddd9cf16f018 was intended to create the
helprequeststatus ENUM with lowercase labels, but never actually
executed against the live database.  The live type still has UPPERCASE
labels (PENDING, ACCEPTED, CONFIRMED, COMPLETED, CANCELLED), causing
psycopg2.errors.InvalidTextRepresentation on any query that uses
lowercase string literals (e.g. GET /admin/dashboard).

Strategy (temp-type-swap):
  1. CREATE TYPE helprequeststatus_new  with lowercase labels
  2. ALTER COLUMN status TYPE helprequeststatus_new
     USING a CASE-mapped expression that handles both UPPER and lowercase
     existing values (defensive — some rows may have been inserted via
     VARCHAR before the original type was applied)
  3. DROP TYPE helprequeststatus (old UPPERCASE type)
  4. RENAME TYPE helprequeststatus_new → helprequeststatus

This is Path B: ddd9cf16f018 is already pushed to origin/main, so we
must not modify it.  This migration runs after the current head instead.
"""
from typing import Sequence, Union

from alembic import op


# revision identifiers, used by Alembic.
revision: str = 'c8d4e5f6a7b9'
down_revision: Union[str, Sequence[str], None] = 'a1c4f8e2b3d7'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

# The 5 known status values — any row with a value outside this set
# should cause the migration to fail loudly (not silently default).
_STATUS_VALUES = ['pending', 'accepted', 'confirmed', 'completed', 'cancelled']


def upgrade() -> None:
    """Convert helprequeststatus enum labels from UPPERCASE to lowercase."""

    # Step 1: Create temporary enum type with lowercase labels
    labels = ", ".join(f"'{v}'" for v in _STATUS_VALUES)
    op.execute(
        f"CREATE TYPE helprequeststatus_new AS ENUM ({labels})"
    )

    # Step 2: Alter column to use the new type.
    # The USING clause maps current UPPERCASE values to lowercase.
    # It also handles the (unlikely) case where values are already lowercase,
    # and will FAIL on any value not in the known set — this is intentional
    # per the constraints (do not guess a default).
    op.execute("""
        ALTER TABLE helprequest
            ALTER COLUMN status TYPE helprequeststatus_new
            USING (
                CASE UPPER(status::text)
                    WHEN 'PENDING'   THEN 'pending'
                    WHEN 'ACCEPTED'  THEN 'accepted'
                    WHEN 'CONFIRMED' THEN 'confirmed'
                    WHEN 'COMPLETED' THEN 'completed'
                    WHEN 'CANCELLED' THEN 'cancelled'
                END
            )::helprequeststatus_new
    """)

    # Step 3: Drop the old UPPERCASE type
    op.execute("DROP TYPE helprequeststatus")

    # Step 4: Rename the new type to the canonical name
    op.execute("ALTER TYPE helprequeststatus_new RENAME TO helprequeststatus")


def downgrade() -> None:
    """Revert: convert helprequeststatus enum labels back to UPPERCASE."""

    # Step 1: Create temporary enum with UPPERCASE labels
    upper_labels = ", ".join(f"'{v.upper()}'" for v in _STATUS_VALUES)
    op.execute(
        f"CREATE TYPE helprequeststatus_old AS ENUM ({upper_labels})"
    )

    # Step 2: Alter column back to UPPERCASE type
    op.execute("""
        ALTER TABLE helprequest
            ALTER COLUMN status TYPE helprequeststatus_old
            USING (
                CASE LOWER(status::text)
                    WHEN 'pending'   THEN 'PENDING'
                    WHEN 'accepted'  THEN 'ACCEPTED'
                    WHEN 'confirmed' THEN 'CONFIRMED'
                    WHEN 'completed' THEN 'COMPLETED'
                    WHEN 'cancelled' THEN 'CANCELLED'
                END
            )::helprequeststatus_old
    """)

    # Step 3: Drop the lowercase type
    op.execute("DROP TYPE helprequeststatus")

    # Step 4: Rename old type to canonical name
    op.execute("ALTER TYPE helprequeststatus_old RENAME TO helprequeststatus")
