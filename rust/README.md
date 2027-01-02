# Bedrock Bio for Rust

Development preview. The example uses synthetic names. Live named-table access and the publisher's discovery format still need verification.

```rust,no_run
fn main() -> Result<(), bb3::Error> {
    let result = bb3::query(
        "SELECT id FROM open.example.genes WHERE taxon_id = 9606 ORDER BY id LIMIT 5"
    )?;
    for batch in result {
        let batch = batch?;
        println!("{batch:?}");
    }
    println!("{:?}", bb3::context(Some("open.example.genes"))?);
    Ok(())
}
```

Use trusted analytical SQL only. DuckDB can read local files and access the network. The Open catalog is attached read-only in a private in-memory database on first query. Each call gets its own connection to that database. DuckDB's parameterized `query(?)` function accepts a single SELECT, including CTEs. The returned `QueryResult` owns its connection and exposes `schema` even when there are no rows. Iterate over `Result<RecordBatch, Error>` on the calling thread. Dropping the iterator releases the statement and connection. A fetch error ends iteration. The client fetches one batch at a time. DuckDB can still buffer data for operators such as sorting. The crate re-exports `SchemaRef` and `RecordBatch` from the Arrow version supplied by duckdb-rs. Separate threads can call `query` concurrently. Consume each iterator on the thread that created it.

DuckDB reports failures through `Error::Attachment` during extension loading or catalog setup and `Error::Sql` during query execution or batch retrieval. Match on the error variant. Only discovery requests expose HTTP status codes via `Error::Service`.

Discovery is independent of DuckDB. Use `context(None)` for namespaces, or pass `Some("open")`, a namespace or a table. The provisional implementation reads `release.json` at most once per minute after success and fetches versioned namespace documents on demand. The synthetic documents contain a `tables` object keyed by table name. Queries use the catalog head and can see changes before discovery refreshes.

## Development

Rust 1.88.0 or later and a C++17 compiler are required. Cargo compiles DuckDB 2.0.1 into the CLI and native Rust applications. DuckDB automatically installs and loads the signed HTTPFS, Avro and Iceberg extensions on first use. The first query requires access to the DuckDB extension repository.

For a library-only dependency, use `cargo add bb3 --no-default-features --features native`. Run these tests from the workspace root.

```sh
cargo test --locked --workspace
cargo test --locked -p bb3 --no-default-features --features bindings
```

To install the CLI from crates.io after publication, run `cargo install --locked bb3`. Python and R use the bindings feature for discovery and setup SQL without linking DuckDB.
