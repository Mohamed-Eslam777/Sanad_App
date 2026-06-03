"""add FK constraints to report model

Revision ID: 7a3e5f1b8c2d
Revises: 4f8c1a9e2b7d
Create Date: 2026-06-03

Adds proper ForeignKey constraints with CASCADE delete to the report table:
  - reporter_id      -> user.id  ON DELETE CASCADE
  - reported_user_id -> user.id  ON DELETE CASCADE

Previously both columns were plain integers with no referential integrity,
allowing orphaned rows when a referenced user was deleted.
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '7a3e5f1b8c2d'
down_revision: Union[str, Sequence[str], None] = '4f8c1a9e2b7d'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Add FK constraint: report.reporter_id -> user.id with CASCADE delete
    op.create_foreign_key(
        'fk_report_reporter_id',      # constraint name
        'report',                      # source table
        'user',                        # referent table
        ['reporter_id'],               # source column(s)
        ['id'],                        # referent column(s)
        ondelete='CASCADE',
    )
    # Add FK constraint: report.reported_user_id -> user.id with CASCADE delete
    op.create_foreign_key(
        'fk_report_reported_user_id',
        'report',
        'user',
        ['reported_user_id'],
        ['id'],
        ondelete='CASCADE',
    )


def downgrade() -> None:
    # Drop in reverse order of creation
    op.drop_constraint('fk_report_reported_user_id', 'report', type_='foreignkey')
    op.drop_constraint('fk_report_reporter_id', 'report', type_='foreignkey')
