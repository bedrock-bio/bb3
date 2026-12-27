
# bedrockbio

Open-Access Computational Biology Datasets

## Description

Efficiently access a curated library of open-access computational biology
datasets. Tables support predicate pushdown and projection to the cloud
storage backend, enabling quick, iterative access to otherwise massive,
unwieldy tables.

## Open preview in 3.0.0

These examples use synthetic tables. The live discovery format remains provisional. Run only trusted SELECT statements. SQL runs locally and can access files and the network. Queries return lazy dbplyr tables on one private connection.

```r
bedrockbio::context("open.example.genes")
bedrockbio::query("SELECT * FROM open.example.genes") |>
  dplyr::filter(taxon_id == 9606L) |>
  dplyr::select(id) |>
  dplyr::collect()
```

## Install from source

Use R 4.2 or later on Unix, a C compiler and tar with xz support, and rustc and Cargo 1.88 or newer. Install the R dependencies first.

```r
install.packages(c("DBI", "dbplyr", "dplyr", "duckdb", "jsonlite"))
```

Use DuckDB 2.0.1 with matching extensions to reproduce the integration tests. The extendr binding compiles the shared Rust core with native DuckDB disabled. DBI runs queries through the R duckdb package.

From the client repository root, prepare the archive with network access.

```sh
r/tools/vendor.sh
R CMD build r
```

R copies the linked Rust core into the package. The vendor script bundles the locked Cargo dependencies in the ignored `r/tools/vendor.tar.xz` archive. Rerun it whenever the Rust dependencies change. Distribute the resulting source package as a single file.

```sh
R CMD INSTALL bedrockbio_3.0.0.tar.gz
```

Installation extracts the bundled crates into a temporary directory and runs Cargo offline. The compiler toolchain and R dependencies must already be installed. Running a query still needs access to Open and the DuckDB extensions.

## Dataset Requests

To request the addition of a new table to the library, open an
[issue](https://github.com/bedrock-bio/bb3/issues).
