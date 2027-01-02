import json
from importlib.metadata import version as _version
from threading import Lock

import duckdb

from . import _native

__version__ = _version("bb3")
__all__ = ["context", "query"]

_lock = Lock()
_database: duckdb.DuckDBPyConnection | None = None


def context(name: str | None = None) -> dict:
    return json.loads(_native.context_json(name))


def query(sql: str) -> duckdb.DuckDBPyRelation:
    global _database
    if not isinstance(sql, str):
        raise TypeError("Expected a SQL string")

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

    return _database.cursor().sql("FROM query(?)", params=[sql])
