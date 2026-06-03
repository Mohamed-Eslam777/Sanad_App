"""add missing performance indexes

Revision ID: 4f8c1a9e2b7d
Revises: 99b85d700e91
Create Date: 2026-06-03

Adds the five indexes that were absent from d99aa476b095:
  - ix_helprequest_individual_id       (helprequest.individual_id)
  - ix_user_phone                      (user.phone)
  - ix_rating_individual_id            (rating.individual_id)
  - ix_helprequest_status_created_at   (helprequest.status, helprequest.created_at)  composite
  - ix_passwordreset_phone_expires     (passwordreset.phone_number, passwordreset.expires_at)  composite

Already covered by d99aa476b095 (NOT duplicated here):
  - ix_chat_message_request_id_timestamp
  - ix_chatmessage_request_id
  - ix_helprequest_status
  - ix_helprequest_volunteer_id
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '4f8c1a9e2b7d'
down_revision: Union[str, Sequence[str], None] = '99b85d700e91'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Single-column index: helprequest.individual_id
    # Speeds up queries that filter help requests by the needy user who created them.
    op.create_index(
        'ix_helprequest_individual_id',
        'helprequest',
        ['individual_id'],
        unique=False,
    )

    # Single-column index: user.phone
    # Speeds up OTP lookup and forgot-password flows that query by phone number.
    op.create_index(
        'ix_user_phone',
        'user',
        ['phone'],
        unique=False,
    )

    # Single-column index: rating.individual_id
    # Speeds up fetching all ratings given by a particular needy user.
    op.create_index(
        'ix_rating_individual_id',
        'rating',
        ['individual_id'],
        unique=False,
    )

    # Composite index: helprequest(status, created_at)
    # Supports paginated queries that filter by status and order by creation time —
    # the most common access pattern on the help-request listing endpoints.
    op.create_index(
        'ix_helprequest_status_created_at',
        'helprequest',
        ['status', 'created_at'],
        unique=False,
    )

    # Composite index: passwordreset(phone_number, expires_at)
    # Speeds up OTP validation and expired-token cleanup queries.
    op.create_index(
        'ix_passwordreset_phone_expires',
        'passwordreset',
        ['phone_number', 'expires_at'],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index('ix_passwordreset_phone_expires', table_name='passwordreset')
    op.drop_index('ix_helprequest_status_created_at', table_name='helprequest')
    op.drop_index('ix_rating_individual_id', table_name='rating')
    op.drop_index('ix_user_phone', table_name='user')
    op.drop_index('ix_helprequest_individual_id', table_name='helprequest')
