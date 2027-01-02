
# bb3

Open-Access Computational Biology Datasets

## Description

Efficiently access a curated library of open-access computational biology
datasets. Tables support predicate pushdown and projection to the cloud
storage backend, enabling quick, iterative access to otherwise massive,
unwieldy tables.

## Open preview in 0.0.1

These examples use synthetic tables. The live discovery format remains provisional. Run only trusted SELECT statements. SQL runs locally and can access files and the network. Queries return lazy dbplyr tables on one private connection.

```r
bb3::context("open.example.genes")
bb3::query("SELECT * FROM open.example.genes") |>
  dplyr::filter(taxon_id == 9606L) |>
  dplyr::select(id) |>
  dplyr::collect()
```

## Install a binary

Once published, use the [R installation commands](https://github.com/bedrock-bio/bb3#r) for Windows x64, macOS ARM64 or Linux x64. These builds include the compiled Rust code. The Windows x64 binary includes DuckDB 2.0.1 and uses ADBC for experimental query support. On Linux, the native archive requires an environment compatible with the Ubuntu build runner.

## Build from a checkout

Use R 4.5 or later, a C compiler, and rustc and Cargo 1.88.0 or newer. Install the R dependencies first.

```r
install.packages(c("DBI", "dbplyr", "dplyr", "duckdb", "jsonlite"))
```

The extendr binding compiles the shared Rust core with native DuckDB disabled. On macOS and Linux, DBI runs queries through the R duckdb package.

On Windows x64, install [Rtools](https://cran.r-project.org/bin/windows/Rtools/) for your R version and run `rustup target add x86_64-pc-windows-gnu`. Also run `install.packages(c("adbi", "adbcdrivermanager"))` for a source build. The build verifies and bundles the official DuckDB MSVC DLL so DuckDB can load the Windows Avro and Iceberg extensions. The published binary declares the ADBC packages as dependencies.

Run from the repository root with the full checkout. The R binding shares the root Cargo workspace and lockfile with Python and the Rust core.

```sh
R CMD INSTALL --clean r
```

Cargo fetches missing dependencies. Add `--build` to create an installable binary for your platform and R version. We distribute binaries through `pkgs.bedrock.bio`. Running a query requires access to Open and the DuckDB extensions.

## Developing the R bindings

Define native functions in [src/rust/src/lib.rs](src/rust/src/lib.rs) with `#[extendr]` and register them in `extendr_module!`. Run `R CMD INSTALL --clean r` from the repository root to regenerate [R/extendr-wrappers.R](R/extendr-wrappers.R). Commit wrapper changes with the Rust bindings. Keep the public R functions in [R/open.R](R/open.R).

The build scripts use the [rextendr 0.5.0 scaffold](https://extendr.rs/development/package-structure/). To refresh it, run `rextendr::update_scaffold(lib_name = "bb3_r")` from `r/`. Review the changes to `tools/config.R` and both Makevars templates. Preserve the workspace build, platform linker flags and single locked Cargo invocation for the library and wrapper generator. Only scaffold maintenance requires installing rextendr.

## Dataset Requests

To request the addition of a new table to the library, open an
[issue](https://github.com/bedrock-bio/bb3/issues).
