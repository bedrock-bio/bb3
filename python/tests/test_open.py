from concurrent.futures import ThreadPoolExecutor
from threading import local

import duckdb
import pytest

import bb3 as bb
from bb3 import _native


def test_open_configuration():
    attach = _native.setup_sql()
    assert "https://open.bedrock.bio" in attach
    assert "READ_ONLY" in attach
    assert "enable_global_s3_configuration = false" in attach


def test_open_arguments_before_network():
    with pytest.raises(ValueError, match="Expected open"):
        bb.context("plus")


@pytest.mark.parametrize("invalid_sql", [None, 42])
def test_non_string_sql(invalid_sql):
    with pytest.raises(TypeError, match="SQL string"):
        bb.query(invalid_sql)


@pytest.fixture
def database(monkeypatch):
    with duckdb.connect() as db:
        monkeypatch.setattr(bb, "_database", db)
        monkeypatch.setattr(bb, "_local", local())
        yield


def test_join_separate_queries(database):
    genes = bb.query("SELECT 1 AS id, 'gene' AS name")
    proteins = bb.query("SELECT 1 AS id, 'protein' AS product")
    assert genes.join(proteins, "id").fetchall() == [(1, "gene", "protein")]


def test_thread_local_cursors(database):
    def connection_id():
        return bb.query("SELECT current_connection_id()").fetchall()[0][0]

    with ThreadPoolExecutor(max_workers=1) as worker:
        other = worker.submit(connection_id)
        assert connection_id() != other.result()
        assert worker.submit(connection_id).result() == other.result()
