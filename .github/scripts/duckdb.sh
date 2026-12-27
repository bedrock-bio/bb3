#!/usr/bin/env bash
set -euo pipefail

case "$1" in
  linux-amd64) sha=e25502612fed533a243b61f23a2a574daad030e7e88906222a5f0ab30d06769e ;;
  osx-arm64) sha=d71e4800350f1135bc3f80a2e5cbcc01e199ca03759edf5a376db308b514b341 ;;
  *) exit 1 ;;
esac
version=v2.0.1
mkdir -p "$DUCKDB_LIB_DIR"
curl -fsSL --retry 3 "https://github.com/duckdb/duckdb/releases/download/$version/duckdb-shared-libs-$1.tar.gz" -o "$DUCKDB_LIB_DIR/duckdb.tar.gz"
(cd "$DUCKDB_LIB_DIR" && echo "$sha  duckdb.tar.gz" | shasum -a 256 -c - && tar -xzf duckdb.tar.gz)

if [[ -n "${BB_EXT:-}" ]]; then
  extensions="$BB_EXT/$version/${1/-/_}"
  mkdir -p "$extensions"
  for name in httpfs avro iceberg json; do
    curl -fsSL --retry 3 "https://extensions.duckdb.org/$version/${1/-/_}/$name.duckdb_extension.gz" |
      gzip -dc > "$extensions/$name.duckdb_extension"
  done
fi
