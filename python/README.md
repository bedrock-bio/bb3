
# bb3

Open-Access Computational Biology Datasets

## Description

Efficiently access a curated library of open-access computational biology
datasets. Tables support predicate pushdown and projection to the cloud
storage backend, enabling quick, iterative access to otherwise massive,
unwieldy tables.

## Open preview in 0.0.1

These examples use synthetic tables. The live discovery format remains provisional. Run only trusted SELECT statements. SQL runs locally and can access files and the network. Calls to `query()` on the same thread share a DuckDB cursor, so you can join their lazy relations before fetching any rows.

```python
import bb3 as bb

bb.context("open.example.genes")
genes = bb.query("SELECT * FROM open.example.genes")
proteins = bb.query("SELECT * FROM open.example.proteins")
genes.filter("taxon_id = 9606").join(proteins, "gene_id").select("gene_id").fetchall()
```

Create and consume relations on the same thread. Finish or close a streaming result before executing another query on that thread.

Once published to PyPI, install with `pip install bb3`. The prebuilt wheels require no Rust toolchain. Use `pip install --only-binary=bb3 bb3` to prevent a source build.

## Development build

From the Python project directory, run `uv build` to build the wheel from source. The native binding requires Rust and Cargo.

## Dataset Requests

To request the addition of a new table to the library, open an
[issue](https://github.com/bedrock-bio/bb3/issues).
