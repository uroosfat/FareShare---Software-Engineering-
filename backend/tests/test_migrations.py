"""Database: every migration file is safe to run twice.
Run from the backend folder:  python -m pytest tests/test_migrations.py -v

This reads the SQL text. It does not need a database, so it also runs on SQLite-only machines.
(Running each file twice in Neon is the manual check in the Testing sheet.)"""
import re
from pathlib import Path

import pytest

DB_FOLDER = Path(__file__).resolve().parent.parent / "db"
MIGRATIONS = sorted(DB_FOLDER.glob("migration_*.sql"))


def sql_without_comments(path):
    """The file's SQL with the -- comments removed."""
    return "\n".join(line.split("--")[0] for line in path.read_text().splitlines())


def statements(path):
    return [s.strip() for s in sql_without_comments(path).split(";") if s.strip()]


def test_the_migration_files_were_found():
    assert len(MIGRATIONS) >= 5


@pytest.mark.parametrize("path", MIGRATIONS, ids=lambda p: p.name)
def test_create_table_and_create_index_use_if_not_exists(path):
    for sql in statements(path):
        if re.match(r"CREATE\s+(UNIQUE\s+)?(TABLE|INDEX)", sql, re.I):
            assert re.search(r"IF\s+NOT\s+EXISTS", sql, re.I), f"{path.name}: {sql[:60]}"


@pytest.mark.parametrize("path", MIGRATIONS, ids=lambda p: p.name)
def test_add_column_uses_if_not_exists(path):
    for sql in statements(path):
        if re.search(r"ADD\s+COLUMN", sql, re.I):
            assert re.search(r"ADD\s+COLUMN\s+IF\s+NOT\s+EXISTS", sql, re.I), f"{path.name}: {sql[:60]}"


@pytest.mark.parametrize("path", MIGRATIONS, ids=lambda p: p.name)
def test_migration_never_deletes_data_or_tables(path):
    # A migration only adds things. Dropping or emptying anything would lose data on Neon.
    for sql in statements(path):
        assert not re.match(r"(DROP|TRUNCATE|DELETE)\b", sql, re.I), f"{path.name}: {sql[:60]}"
