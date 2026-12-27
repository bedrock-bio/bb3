# Local integration tests

Run from the client repository root with a current stable Rust toolchain, uv and R. Building the packages needs access to dependency registries. The queries use only synthetic tables on a loopback server. No Bedrock credentials or live data are required.

1. Extract the [DuckDB 2.0.1 shared library](https://github.com/duckdb/duckdb/releases/tag/v2.0.1) for your platform. Set `DUCKDB_LIB_DIR` to its absolute directory.
2. Install duckdb 2.0.1, DBI, jsonlite, dplyr and dbplyr in R. Set `R_LIBS` for a separate library. To check the engine and platform, run `DBI::dbGetQuery(con, "PRAGMA version")` and `DBI::dbGetQuery(con, "PRAGMA platform")` on an R DuckDB connection.
3. Set `BB_EXT` to an absolute directory containing `v2.0.1/<platform>/` with the signed httpfs, avro, iceberg and json extensions. Built-in extensions need no extra files. All runtimes must use the same platform. The [CI workflow](../.github/workflows/client.yml) downloads and verifies the library and downloads the extensions for `linux_amd64` and `osx_arm64`.

```sh
r/tools/vendor.sh
UV_PYTHON=3.13 fixtures/check.sh
```

The script packages both crates, builds a [standalone Rust consumer](consumer/src/main.rs) against the extracted crate and installs the CLI, Python wheel and R source archive under `target/`. The fixture builds use `--cfg bb_fixture` to route discovery, catalog and object requests to one server, with HTTP retries and extension installation disabled. Production builds ignore the test port and use HTTPS and virtual-host addressing. Never distribute fixture builds.

## Installed interfaces

All four clients run the following SQL without prior discovery and return IDs 1 and 2 in order.

```sql
SELECT id FROM open.example.genes WHERE taxon_id = 9606 ORDER BY id LIMIT 5
```

The server supplies the REST prefix through catalog configuration. The suite checks unsigned requests with dummy AWS credentials present, partition pruning, byte ranges, cached discovery, streaming, lazy composition, CLI formatting and recovery after errors. The binding dependency trees must exclude DuckDB. Python and R each load their own native DuckDB package.

## Local results

On 27 December 2026 all four examples passed on macOS arm64 with DuckDB 2.0.1, CPython 3.13.9 and R 4.6.0. Timing the installed Python wheel from `bb.query(sql)` through `.fetchall()` on one private database gave the following loopback results.

| Call | Elapsed | HTTP requests | Named table loads | Parquet ranges | Parquet bytes |
|---|---:|---:|---:|---:|---:|
| First | 67.6 ms | 7 | 2 | 2 | 23,968 |
| Repeat, median of 10 | 1.49 ms | 2 | 2 | 0 | 0 |

Only the 9606 partition was read. DuckDB reused object data while refreshing the table metadata. These timings exclude process startup and measure a synthetic local workload. Live HTTPS queries and comparison with a direct scan of an approved public Iceberg fixture remain outstanding.

## Offline R check

Install testthat and the R dependencies first. Run after vendoring from the repository root.

```sh
mkdir -p target/r-check/empty
(
  cd target/r-check
  export CARGO_HOME="$PWD/empty" CARGO_NET_OFFLINE=true
  R CMD build --no-manual ../../r
  R CMD check --as-cran --no-manual bedrockbio_3.0.0.tar.gz
)
```

The source package is about 14 MiB. The macOS check installed it offline and passed the tests. One compiled-code warning remains for references to `assert`, `stderr` and `abort` in the linked Rust library. The incoming check also notes the archive size. Install Pandoc and checkbashisms for the top-level file checks.
