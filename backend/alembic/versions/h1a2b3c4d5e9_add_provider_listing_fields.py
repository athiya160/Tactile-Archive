"""add_provider_listing_fields_to_books

Revision ID: h1a2b3c4d5e9
Revises: g1a2b3c4d5e8
Create Date: 2026-11-30 13:10:00.000000

"""
from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = 'h1a2b3c4d5e9'
down_revision = 'g1a2b3c4d5e8'
branch_labels = None
depends_on = None


def upgrade():
    conn = op.get_bind()
    columns = [c['name'] for c in sa.inspect(conn).get_columns('books')]

    if 'video_url' not in columns:
        op.add_column('books', sa.Column('video_url', sa.String(), nullable=True))
    if 'listing_type' not in columns:
        op.add_column('books', sa.Column('listing_type', sa.String(), nullable=True, server_default='sell'))
    if 'rental_price' not in columns:
        op.add_column('books', sa.Column('rental_price', sa.Float(), nullable=True, server_default='0.0'))
    if 'rental_duration' not in columns:
        op.add_column('books', sa.Column('rental_duration', sa.String(), nullable=True, server_default='weekly'))
    if 'min_rental_days' not in columns:
        op.add_column('books', sa.Column('min_rental_days', sa.Integer(), nullable=True, server_default='7'))
    if 'max_rental_days' not in columns:
        op.add_column('books', sa.Column('max_rental_days', sa.Integer(), nullable=True, server_default='30'))
    if 'security_deposit' not in columns:
        op.add_column('books', sa.Column('security_deposit', sa.Float(), nullable=True, server_default='0.0'))
    if 'rental_terms' not in columns:
        op.add_column('books', sa.Column('rental_terms', sa.String(), nullable=True))
    if 'lending_duration_days' not in columns:
        op.add_column('books', sa.Column('lending_duration_days', sa.Integer(), nullable=True, server_default='14'))
    if 'lending_terms' not in columns:
        op.add_column('books', sa.Column('lending_terms', sa.String(), nullable=True))
    if 'is_price_negotiable' not in columns:
        op.add_column('books', sa.Column('is_price_negotiable', sa.Boolean(), nullable=True, server_default='0'))
    if 'shipping_preference' not in columns:
        op.add_column('books', sa.Column('shipping_preference', sa.String(), nullable=True, server_default='both'))
    if 'defects_description' not in columns:
        op.add_column('books', sa.Column('defects_description', sa.String(), nullable=True))
    if 'binding_type' not in columns:
        op.add_column('books', sa.Column('binding_type', sa.String(), nullable=True))


def downgrade():
    op.drop_column('books', 'binding_type')
    op.drop_column('books', 'defects_description')
    op.drop_column('books', 'shipping_preference')
    op.drop_column('books', 'is_price_negotiable')
    op.drop_column('books', 'lending_terms')
    op.drop_column('books', 'lending_duration_days')
    op.drop_column('books', 'rental_terms')
    op.drop_column('books', 'security_deposit')
    op.drop_column('books', 'max_rental_days')
    op.drop_column('books', 'min_rental_days')
    op.drop_column('books', 'rental_duration')
    op.drop_column('books', 'rental_price')
    op.drop_column('books', 'listing_type')
    op.drop_column('books', 'video_url')
