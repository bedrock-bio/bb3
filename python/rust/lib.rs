use bb3::bindings;
use pyo3::prelude::*;

#[pymodule]
mod _native {
    use super::*;

    #[pyfunction]
    fn setup_sql() -> Vec<String> {
        bindings::setup_sql().into()
    }

    #[pyfunction]
    fn context_json(py: Python<'_>, name: Option<String>) -> PyResult<String> {
        py.detach(move || bindings::context_json(name.as_deref()))
            .map_err(|error| match error {
                bb3::Error::InvalidName | bb3::Error::UnknownContext => {
                    pyo3::exceptions::PyValueError::new_err(error.to_string())
                }
                _ => pyo3::exceptions::PyRuntimeError::new_err(error.to_string()),
            })
    }
}
