test_that("Open arguments are validated before network access", {
  expect_error(bb3::context("plus"), "Expected open")
  expect_error(bb3::context(NA_character_), "single string")
  expect_error(bb3::query(c("SELECT 1", "SELECT 2")), "single string")
})

test_that("extendr returns the DuckDB setup statements in execution order", {
  setup <- setup_sql()
  expect_type(setup, "character")
  expect_length(setup, 2L)
  expect_match(setup[[1]], "LOAD iceberg", fixed = TRUE)
  expect_match(setup[[2]], "READ_ONLY", fixed = TRUE)
})
