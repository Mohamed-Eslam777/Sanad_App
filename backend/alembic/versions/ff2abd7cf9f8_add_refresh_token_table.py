"""add refresh token table

Revision ID: ff2abd7cf9f8
Revises: a1b2c3d4e5f6
Create Date: 2026-06-03

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa
from sqlalchemy.engine.reflection import Inspector

revision: str = 'ff2abd7cf9f8'
down_revision: Union[str, Sequence[str], None] = 'a1b2c3d4e5f6'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    inspector = Inspector.from_engine(bind)
    existing_tables = inspector.get_table_names()

    if 'refreshtoken' not in existing_tables:
        op.create_table(
            'refreshtoken',
            sa.Column('id', sa.Integer, primary_key=True),
            sa.Column('user_id', sa.Integer, sa.ForeignKey('user.id', ondelete='CASCADE'), nullable=False),
            sa.Column('token_hash', sa.String(64), nullable=False, unique=True),
            sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
            sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now()),
            sa.Column('is_revoked', sa.Boolean, nullable=False, server_default='false'),
        )

    existing_indexes = [i['name'] for i in inspector.get_indexes('refreshtoken')] if 'refreshtoken' in existing_tables else []

    if 'ix_refreshtoken_user_id' not in existing_indexes:
        op.create_index('ix_refreshtoken_user_id', 'refreshtoken', ['user_id'])
    if 'ix_refreshtoken_token_hash' not in existing_indexes:
        op.create_index('ix_refreshtoken_token_hash', 'refreshtoken', ['token_hash'])


def downgrade() -> None:
    op.drop_index('ix_refreshtoken_token_hash', table_name='refreshtoken')
    op.drop_index('ix_refreshtoken_user_id', table_name='refreshtoken')
    op.drop_table('refreshtoken')
