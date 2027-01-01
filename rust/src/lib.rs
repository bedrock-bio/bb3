#![cfg_attr(feature = "native", doc = include_str!("../README.md"))]

const OPEN_URL: &str = "https://open.bedrock.bio";

#[derive(Debug, thiserror::Error, PartialEq, Eq)]
#[non_exhaustive]
pub enum Error {
    #[error("Check the DuckDB httpfs, avro and iceberg extension installation")]
    Extension,
    #[error("Could not configure the private DuckDB database")]
    Initialization,
    #[error("Could not reach Open. Check your connection and retry")]
    Network,
    #[error("Could not attach Open. Check your connection and retry")]
    Attachment,
    #[error("Open returned HTTP {0}. Retry later")]
    Service(u16),
    #[error("DuckDB query failed. Check the SQL, table name and connection")]
    Sql,
    #[error("Expected open, open.namespace or open.namespace.table")]
    InvalidName,
    #[error("Invalid Open discovery document")]
    InvalidDocument,
    #[error("Open discovery unavailable. Try querying a known table")]
    DiscoveryUnavailable,
    #[error("Unknown name in the discovery index")]
    UnknownContext,
}

#[cfg(feature = "native")]
mod native;
#[cfg(feature = "native")]
pub use duckdb::arrow::{datatypes::SchemaRef, record_batch::RecordBatch};
#[cfg(feature = "native")]
pub use native::{QueryResult, query};

mod discovery;
pub use discovery::{Context, context};

#[cfg(any(feature = "bindings", feature = "native"))]
mod attachment;
#[cfg(feature = "bindings")]
#[doc(hidden)]
pub mod bindings {
    pub use crate::attachment::setup_sql;

    pub fn context_json(name: Option<&str>) -> Result<String, crate::Error> {
        serde_json::to_string(&crate::context(name)?).map_err(|_| crate::Error::InvalidDocument)
    }
}
