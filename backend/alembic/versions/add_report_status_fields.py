"""add report status fields

Revision ID: a1b2c3d4e5f6
Revises: 7a3e5f1b8c2d
Create Date: 2026-06-03

Adds status management columns to the report table:
  - status      VARCHAR  NOT NULL DEFAULT 'pending'
  - resolved_at VARCHAR  nullable
  - admin_notes VARCHAR  nullable
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'a1b2c3d4e5f6'
down_revision: Union[str, Sequence[str], None] = '7a3e5f1b8c2d'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'report',
        sa.Column('status', sa.VARCHAR(), nullable=False, server_default='pending'),
    )
    op.add_column(
        'report',
        sa.Column('resolved_at', sa.VARCHAR(), nullable=True),
    )
    op.add_column(
        'report',
        sa.Column('admin_notes', sa.VARCHAR(), nullable=True),
    )


def downgrade() -> None:
    op.drop_column('report', 'admin_notes')
    op.drop_column('report', 'resolved_at')
    op.drop_column('report', 'status')
