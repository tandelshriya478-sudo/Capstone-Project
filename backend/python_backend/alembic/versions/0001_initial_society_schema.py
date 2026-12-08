"""Initial SocietyAI PostgreSQL schema creation (non-destructive).

Revision ID: 0001_initial_society_schema
Revises:
Create Date: 2026-12-08 00:00:00
"""

from typing import Sequence, Union

from alembic import op
from sqlalchemy import inspect

from app.database.database import Base
import app.models.db_models  # noqa: F401

revision: str = "0001_initial_society_schema"
down_revision: Union[str, None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Create missing SocietyAI tables without modifying or dropping existing ones."""
    bind = op.get_bind()
    existing_tables = set(inspect(bind).get_table_names())
    for table in Base.metadata.sorted_tables:
        if table.name not in existing_tables:
            table.create(bind=bind, checkfirst=True)


def downgrade() -> None:
    """Drop tables managed by the initial SocietyAI schema in reverse FK order."""
    bind = op.get_bind()
    existing_tables = set(inspect(bind).get_table_names())
    for table in reversed(Base.metadata.sorted_tables):
        if table.name in existing_tables:
            table.drop(bind=bind, checkfirst=True)
