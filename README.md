# bb3

Explore and query [Bedrock Bio](https://bedrock.bio) datasets from the command line, [Python](python/README.md), [R](r/README.md), or [Rust](rust/README.md). No account required.

**Development preview.** Live catalog access is still being verified. To build the CLI from this checkout with Rust and a C++17 compiler, run `cargo install --locked --path rust`.

## Find and query a table

Use `bb3 context` to browse the catalog. Replace the example table below with one from the catalog.

```sh
bb3 context
bb3 context open.example.genes
bb3 query "SELECT * FROM open.example.genes LIMIT 5"
```

DuckDB runs locally and can access files and the network. Only run SQL you trust.

## Install bb3

Use these commands once packages are published.

| Interface | Command |
|---|---|
| CLI on Linux x64 or Apple Silicon | `curl -fsSL https://pkgs.bedrock.bio/install.sh \| sh` |
| CLI on Windows x64 (PowerShell) | `irm https://pkgs.bedrock.bio/install.ps1 \| iex` |
| Python 3.11+ | `pip install bb3` |
| Rust | `cargo add bb3` with a C++17 compiler |

### R

Requires R 4.5 or later. Windows currently supports discovery only.

On Apple Silicon or Windows x64, install the binary.

```r
install.packages("bb3", repos = c("https://pkgs.bedrock.bio/latest/r", "https://cloud.r-project.org"), type = "binary")
```

On Linux x64, select the build for your R version.

```r
repo <- paste0("https://pkgs.bedrock.bio/latest/r/linux-x86_64/", getRversion()[, 1:2])
install.packages("bb3", repos = c(repo, "https://cloud.r-project.org"))
```
