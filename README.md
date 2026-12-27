# Bedrock Bio Open client 3.0.0

Development preview. Use `context` to find and describe tables. Use `query` to run one trusted DuckDB SELECT locally. SQL can read files and access the network. The Open catalog is read-only and needs no account or credentials.

The examples use a synthetic table. Live named-table reads and the publisher's discovery format still need verification.

## Compatibility

| Interface | Build and runtime | Query result |
|---|---|---|
| [Rust](rust/README.md) · `bedrock-bio` | Rust 2024, duckdb-rs 1.20001.0, DuckDB 2.0.1 shared library | Iterator of Arrow record batches |
| CLI · `bb` | Same native engine as Rust | Up to 20 rows as text or JSON |
| [Python](python/README.md) · `bedrock_bio` | CPython 3.11+, PyO3 abi3, Python duckdb ≥ 2.0.0 | Lazy `DuckDBPyRelation` on its own cursor |
| [R](r/README.md) · `bedrockbio` | R ≥ 4.2 on Unix, extendr, DBI, R duckdb ≥ 2.0.0 | Lazy dbplyr `tbl` on a shared private connection |

All four interfaces use version 3.0.0. Python and R build the Rust core with only the `bindings` feature. Rust handles discovery and generates setup SQL. Each binding runs that SQL and user queries in its own language's DuckDB package. Put Python joins in one SQL statement. R tables can be joined with dplyr.

The [integration suite](fixtures/README.md) targets Linux x64 and macOS arm64 with DuckDB 2.0.1 and matching signed extensions. The installed examples have been verified locally on macOS arm64.

## CLI packages

For a 3.0.0 preview build, download the `linux-packages` artifact from a successful [Client run](https://github.com/bedrock-bio/bb3/actions/workflows/client.yml) and extract it. Run `sha256sum -c SHA256SUMS` in the extracted directory. Choose one command for Linux x86-64 with glibc 2.31 or newer.

| Manager | Install the local package |
|---|---|
| apt | `sudo apt install ./bedrock-bio_3.0.0_amd64.deb` |
| dnf | `sudo dnf install ./bedrock-bio-3.0.0-1.x86_64.rpm` |
| yum | `sudo yum install ./bedrock-bio-3.0.0-1.x86_64.rpm` |
| pacman | `sudo pacman -U ./bedrock-bio-3.0.0-1-x86_64.pkg.tar.zst` |

After the formula lands on main and the `v3.0.0` tag exists, use Homebrew on Apple Silicon or Linux x86-64.

```sh
brew tap bedrock-bio/bb3 https://github.com/bedrock-bio/bb3.git
brew install bedrock-bio/bb3/bedrock-bio
```

Run `bb --version` to verify the installation. These packages include a private DuckDB shared library. Queries also need the matching signed DuckDB extensions. See [release checks](RELEASING.md) for registry and package distribution.

## Install from this checkout

Use a current stable Rust toolchain and Cargo. For Rust and the CLI, set `DUCKDB_LIB_DIR` to the extracted [DuckDB 2.0.1 shared library](https://github.com/duckdb/duckdb/releases/tag/v2.0.1) directory. Set `DYLD_LIBRARY_PATH` on macOS or `LD_LIBRARY_PATH` on Linux to include that directory when running the executable.

| Interface | From the repository root |
|---|---|
| Rust | Add `bedrock-bio = { path = "/absolute/path/to/bb3/rust" }` under `[dependencies]` in the consuming project |
| CLI | `cargo install --locked --path cli` and put Cargo's bin directory on PATH |
| Python | `uv pip install ./python` in an active virtual environment |
| R | Install the [R dependencies](r/README.md), then run `r/tools/vendor.sh && R CMD build r && R CMD INSTALL bedrockbio_3.0.0.tar.gz` |

## CLI

```sh
bb --version
bb context
bb context open.example.genes --json
bb query "SELECT id FROM open.example.genes WHERE taxon_id = 9606 ORDER BY id LIMIT 5" --json
```

The CLI preserves query order and checks for a 21st row. The preview limit does not limit data scanned. JSON includes `columns`, Arrow `types`, positional `rows` and `truncated`. Nulls are JSON null. Decimals, timestamps, integers outside the safe JSON range and complex values use strings. Errors go to stderr with a nonzero exit status.

## Troubleshooting

- If discovery is unavailable or stale, query a known qualified table directly. DuckDB loads the current catalog head independently of the discovery index.
- For an unknown table, check the spelling of `open.namespace.table`. Retry throttling and temporary service failures later.
- If setup fails, check connectivity to Open and the availability of matching `httpfs`, `avro` and `iceberg` extensions. A subsequent query retries initialization.

See [bedrock.bio](https://bedrock.bio) for the dataset catalog. Request a dataset by opening an [issue](https://github.com/bedrock-bio/bb3/issues).
