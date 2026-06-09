"""add_refresh_token_table

Revision ID: ff2abd7cf9f8
Revises: a1b2c3d4e5f6
Create Date: 2026-06-03 17:02:07.813401

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa
import sqlmodel

revision: str = 'ff2abd7cf9f8'
down_revision: Union[str, Sequence[str], None] = 'a1b2c3d4e5f6'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # refreshtoken table already created by init_db() at startup
    # This migration is a no-op to register the revision in alembic_version
    pass


def downgrade() -> None:
    op.drop_table('refreshtoken')
