"""add_status_enum_and_rating_constraint

Revision ID: ddd9cf16f018
Revises: 8e34a2b9656f
Create Date: 2026-05-25 12:23:01.821897

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
import sqlmodel


# revision identifiers, used by Alembic.
revision: str = 'ddd9cf16f018'
down_revision: Union[str, Sequence[str], None] = '8e34a2b9656f'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    # The first failed autogenerate run left a helprequeststatus type with
    # UPPERCASE labels. Drop it and recreate with the correct lowercase labels
    # that match the actual VARCHAR values stored in the table.
    op.execute("DROP TYPE IF EXISTS helprequeststatus")
    op.execute(
        "CREATE TYPE helprequeststatus AS ENUM "
        "('pending', 'accepted', 'confirmed', 'completed', 'cancelled')"
    )
    # Alter the column; existing lowercase VARCHAR values cast correctly now.
    op.execute(
        "ALTER TABLE helprequest ALTER COLUMN status TYPE helprequeststatus "
        "USING status::text::helprequeststatus"
    )
    # Enforce 1-5 star constraint at DB level (idempotent).
    op.execute(
        "DO $$ BEGIN "
        "  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_rating_value_range') THEN "
        "    ALTER TABLE rating ADD CONSTRAINT ck_rating_value_range "
        "      CHECK (rating >= 1 AND rating <= 5); "
        "  END IF; "
        "END $$"
    )


def downgrade() -> None:
    """Downgrade schema."""
    op.execute(
        "DO $$ BEGIN "
        "  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_rating_value_range') THEN "
        "    ALTER TABLE rating DROP CONSTRAINT ck_rating_value_range; "
        "  END IF; "
        "END $$"
    )
    op.execute(
        "ALTER TABLE helprequest ALTER COLUMN status TYPE VARCHAR "
        "USING status::text"
    )
    op.execute("DROP TYPE IF EXISTS helprequeststatus")



