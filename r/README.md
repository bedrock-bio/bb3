
# bb3

Open-Access Computational Biology Datasets

## Description

Efficiently access a curated library of open-access computational biology
datasets. Tables support predicate pushdown and projection to the cloud
storage backend, enabling quick, iterative access to otherwise massive,
unwieldy tables.

## Open preview in 3.0.0

These examples use synthetic tables. The live discovery format remains provisional. Run only trusted SELECT statements. SQL runs locally and can access files and the network. Queries return lazy dbplyr tables on one private connection.

```r
bb3::context("open.example.genes")
bb3::query("SELECT * FROM open.example.genes") |>
  dplyr::filter(taxon_id == 9606L) |>
  dplyr::select(id) |>
  dplyr::collect()
```

## Install a binary

Once published, use the [R installation commands](https://github.com/bedrock-bio/bb3#r) for Windows x64, macOS ARM64 or Linux x64. These builds include the compiled Rust code. On Windows and macOS, CRAN provides [DuckDB 2.0 or later](https://cran.r-project.org/package=duckdb) binaries for R 4.5 and 4.6. On Linux, the native archive requires an environment compatible with the Ubuntu build runner.

## Build from a checkout

Use R 4.5 or later, a C compiler, and rustc and Cargo 1.88.0 or newer. Install the R dependencies first.

```r
install.packages(c("DBI", "dbplyr", "dplyr", "duckdb", "jsonlite"))
```

The extendr binding compiles the shared Rust core with native DuckDB disabled. DBI runs queries through the R duckdb package.

On Windows x64, install [Rtools](https://cran.r-project.org/bin/windows/Rtools/) for your R version and run `rustup target add x86_64-pc-windows-gnu`. Discovery via `context()` is available. Queries require signed Avro and Iceberg extensions for `windows_amd64_mingw`, which were unavailable for DuckDB 2.0.1 when checked.

Run from the repository root with the full checkout. The R binding shares the root Cargo workspace and lockfile with Python and the Rust core.

```sh
R CMD INSTALL --clean r
```

Cargo fetches missing dependencies. Add `--build` to create an installable binary for your platform and R version. We distribute binaries through `pkgs.bedrock.bio`. Running a query requires access to Open and the DuckDB extensions.

## Developing the R bindings

Define native functions in [src/rust/src/lib.rs](src/rust/src/lib.rs) with `#[extendr]` and register them in `extendr_module!`. Run `R CMD INSTALL --clean r` from the repository root to regenerate [R/extendr-wrappers.R](R/extendr-wrappers.R). Commit wrapper changes with the Rust bindings. Keep the public R functions in [R/open.R](R/open.R).

The build scripts use the [rextendr 0.5.0 scaffold](https://extendr.rs/development/package-structure/). To refresh it, run `rextendr::update_scaffold(lib_name = "bedrock_bio_r")` from `r/`. Review the changes to `tools/config.R` and both Makevars templates. Preserve the workspace build, platform linker flags and single locked Cargo invocation for the library and wrapper generator. Only scaffold maintenance requires installing rextendr.

## Dataset Requests

To request the addition of a new table to the library, open an
[issue](https://github.com/bedrock-bio/bb3/issues).
