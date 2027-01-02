import json
from importlib.metadata import version as _version
from threading import Lock, local

import duckdb

from . import _native

__version__ = _version("bb3")
__all__ = ["context", "query"]

_lock = Lock()
_local = local()
_database: duckdb.DuckDBPyConnection | None = None


def context(name: str | None = None) -> dict:
    return json.loads(_native.context_json(name))


def _new_cursor() -> duckdb.DuckDBPyConnection:
    global _database
    with _lock:
        if _database is None:
            db = duckdb.connect()
            try:
                db.execute(_native.setup_sql())
            except duckdb.Error:
                db.close()
                raise duckdb.IOException(
                    "Could not attach Open. Check your connection and retry"
                ) from None
            _database = db
        return _database.cursor()


def query(sql: str) -> duckdb.DuckDBPyRelation:
    if not isinstance(sql, str):
        raise TypeError("Expected a SQL string")

    if not hasattr(_local, "cursor"):
        _local.cursor = _new_cursor()
    return _local.cursor.sql("FROM query(?)", params=[sql])
