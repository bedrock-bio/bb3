use bb3::bindings;
use extendr_api::prelude::*;

#[extendr]
fn setup_sql() -> Vec<String> {
    bindings::setup_sql().into()
}

#[extendr]
fn context_json(name: Option<String>) -> List {
    match bindings::context_json(name.as_deref()) {
        Ok(text) => list!(json = text),
        Err(e) => list!(error = e.to_string()),
    }
}

extendr_module! {
    mod bb3;
    fn setup_sql;
    fn context_json;
}
