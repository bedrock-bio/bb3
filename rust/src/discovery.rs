use crate::Error;
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::collections::BTreeMap;
use std::sync::{LazyLock, Mutex};
use std::time::{Duration, Instant};

#[derive(Debug, Serialize)]
#[serde(tag = "scope", rename_all = "snake_case")]
pub enum Context {
    Root {
        namespaces: Vec<String>,
    },
    Catalog {
        namespaces: BTreeMap<String, Vec<String>>,
    },
    Namespace {
        name: String,
        source: Value,
        interpretation: Value,
        tables: BTreeMap<String, Value>,
    },
    Table {
        name: String,
        source: Value,
        interpretation: Value,
        details: Value,
    },
}

#[derive(Deserialize)]
struct Index {
    schema_version: u32,
    catalog: String,
    release: String,
    namespaces: BTreeMap<String, Entry>,
}
#[derive(Deserialize)]
struct Entry {
    context: String,
    #[serde(skip)]
    document: Option<Document>,
    source: Value,
    tables: BTreeMap<String, Value>,
}
#[derive(Deserialize)]
struct Document {
    #[serde(default)]
    interpretation: Value,
    tables: BTreeMap<String, Value>,
}

fn identifier(s: &str) -> bool {
    s.as_bytes().first().is_some_and(u8::is_ascii_lowercase)
        && s.bytes()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == b'_')
}

impl Index {
    fn validate(&self) -> Result<(), Error> {
        let id = &self.release;
        if self.schema_version != 1
            || self.catalog != "open"
            || matches!(id.as_str(), "" | "." | "..")
            || !id
                .bytes()
                .all(|c| c.is_ascii_alphanumeric() || b"_-.".contains(&c))
        {
            return Err(Error::InvalidDocument);
        }
        for (name, entry) in &self.namespaces {
            if !identifier(name)
                || !entry.tables.keys().all(|t| identifier(t))
                || !entry.source.is_object()
                || entry.context != format!("releases/{id}/context/{name}.json")
            {
                return Err(Error::InvalidDocument);
            }
        }
        Ok(())
    }
}

impl Entry {
    fn load(&mut self, bytes: &[u8]) -> Result<(), Error> {
        let mut doc: Document =
            serde_json::from_slice(bytes).map_err(|_| Error::InvalidDocument)?;
        if !doc.tables.keys().eq(self.tables.keys()) || !doc.tables.values().all(Value::is_object) {
            return Err(Error::InvalidDocument);
        }
        for (name, details) in &mut doc.tables {
            if details.get("partition_fields").is_none()
                && let Some(fields) = self.tables[name].get("partition_fields")
            {
                details["partition_fields"] = fields.clone();
            }
        }
        self.document = Some(doc);
        Ok(())
    }
}

fn lookup(
    cache: &mut Option<(Instant, Index)>,
    name: Option<&str>,
    fetch: impl Fn(&str) -> Result<Vec<u8>, Error>,
) -> Result<Context, Error> {
    let scope = name.unwrap_or("open");
    let mut parts = scope.split('.');
    if parts.next() != Some("open") {
        return Err(Error::InvalidName);
    }
    let namespace = parts.next();
    let table = parts.next();
    if namespace.is_some_and(|s| !identifier(s))
        || table.is_some_and(|s| !identifier(s))
        || parts.next().is_some()
    {
        return Err(Error::InvalidName);
    }

    let index = match cache {
        Some((time, index)) if time.elapsed() < Duration::from_secs(60) => index,
        _ => {
            let index: Index = serde_json::from_slice(&fetch("release.json")?)
                .map_err(|_| Error::InvalidDocument)?;
            index.validate()?;
            &mut cache.insert((Instant::now(), index)).1
        }
    };
    let namespaces = &mut index.namespaces;
    if name.is_none() {
        return Ok(Context::Root {
            namespaces: namespaces.keys().cloned().collect(),
        });
    }
    let Some(ns) = namespace else {
        return Ok(Context::Catalog {
            namespaces: namespaces
                .iter()
                .map(|(ns, entry)| (ns.clone(), entry.tables.keys().cloned().collect()))
                .collect(),
        });
    };

    let entry = namespaces.get_mut(ns).ok_or(Error::UnknownContext)?;
    if table.is_some_and(|t| !entry.tables.contains_key(t)) {
        return Err(Error::UnknownContext);
    }
    if entry.document.is_none() {
        entry.load(&fetch(&entry.context)?)?;
    }
    let doc = entry.document.as_ref().ok_or(Error::InvalidDocument)?;
    let name = scope.to_owned();
    let source = entry.source.clone();
    let interpretation = doc.interpretation.clone();
    Ok(match table {
        Some(t) => Context::Table {
            name,
            source,
            interpretation,
            details: doc.tables.get(t).ok_or(Error::InvalidDocument)?.clone(),
        },
        None => Context::Namespace {
            name,
            source,
            interpretation,
            tables: doc.tables.clone(),
        },
    })
}

fn fetch(key: &str) -> Result<Vec<u8>, Error> {
    static HTTP: LazyLock<ureq::Agent> = LazyLock::new(|| {
        ureq::Agent::config_builder()
            .timeout_global(Some(Duration::from_secs(15)))
            .max_redirects(0)
            .build()
            .into()
    });
    let url = format!("{}/{key}", crate::open_url());
    let mut response = HTTP.get(url).call().map_err(|e| match e {
        ureq::Error::StatusCode(404) => Error::DiscoveryUnavailable,
        ureq::Error::StatusCode(code) => Error::Service(code),
        _ => Error::Network,
    })?;
    if response.status() != 200 {
        return Err(Error::InvalidDocument);
    }
    response
        .body_mut()
        .with_config()
        .limit(8 * 1024 * 1024)
        .read_to_vec()
        .map_err(|_| Error::DiscoveryUnavailable)
}

pub fn context(name: Option<&str>) -> Result<Context, Error> {
    static CACHE: Mutex<Option<(Instant, Index)>> = Mutex::new(None);
    let mut cache = CACHE.lock().map_err(|_| Error::DiscoveryUnavailable)?;
    lookup(&mut cache, name, fetch)
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn index(version: &str) -> Value {
        json!({
            "schema_version": 1, "catalog": "open", "release": version,
            "namespaces": {"example": {
                "context": format!("releases/{version}/context/example.json"),
                "source": {}, "tables": {"genes": {}}
            }}
        })
    }

    #[test]
    fn discovery_is_lazy_and_refreshes_with_the_index() {
        let mut cache = None;
        let no_fetch = |_: &str| panic!("unexpected fetch");
        let root = lookup(&mut cache, None, |key| {
            assert_eq!(key, "release.json");
            Ok(index("v1").to_string().into_bytes())
        })
        .unwrap();
        assert!(matches!(root, Context::Root { namespaces } if namespaces == ["example"]));
        let catalog = lookup(&mut cache, Some("open"), no_fetch).unwrap();
        assert!(
            matches!(catalog, Context::Catalog { namespaces } if namespaces["example"] == ["genes"])
        );
        assert_eq!(
            lookup(&mut cache, Some("open.example.missing"), no_fetch).unwrap_err(),
            Error::UnknownContext
        );

        let table = Some("open.example.genes");
        let err = lookup(&mut cache, table, |_| Ok(br#"{"tables":{}}"#.to_vec())).unwrap_err();
        assert_eq!(err, Error::InvalidDocument);
        lookup(&mut cache, table, |key| {
            assert_eq!(key, "releases/v1/context/example.json");
            Ok(br#"{"tables":{"genes":{}}}"#.to_vec())
        })
        .unwrap();
        lookup(&mut cache, Some("open.example"), no_fetch).unwrap();

        cache.as_mut().unwrap().0 -= Duration::from_secs(61);
        let mut refreshed = index("v1");
        refreshed["namespaces"]["example"]["tables"] = json!({"new_table":{}});
        let updated = lookup(
            &mut cache,
            Some("open.example.new_table"),
            |key| match key {
                "release.json" => Ok(refreshed.to_string().into_bytes()),
                "releases/v1/context/example.json" => {
                    Ok(br#"{"tables":{"new_table":{"grain":"one row"}}}"#.to_vec())
                }
                _ => panic!("unexpected path"),
            },
        )
        .unwrap();
        assert!(matches!(updated, Context::Table { details, .. } if details["grain"] == "one row"));
    }

    #[test]
    fn invalid_names_and_paths_never_trigger_detail_reads() {
        for name in [
            "",
            "plus",
            "Open",
            "open.1",
            "open..genes",
            "open.example.genes.extra",
            "open.example/genes",
        ] {
            assert_eq!(context(Some(name)).unwrap_err(), Error::InvalidName);
        }
        for key in [
            "https://elsewhere.invalid/x",
            "v1/config",
            "../private",
            "/root",
            "%2e%2e",
            "releases/v1/context/example.json?x",
        ] {
            let mut bad = index("v1");
            bad["namespaces"]["example"]["context"] = json!(key);
            let index: Index = serde_json::from_value(bad).unwrap();
            assert_eq!(index.validate(), Err(Error::InvalidDocument));
        }
        for version in ["..", "x/y", "x?token", "x%2fy"] {
            assert!(
                serde_json::from_value::<Index>(index(version))
                    .unwrap()
                    .validate()
                    .is_err()
            );
        }
    }
}
