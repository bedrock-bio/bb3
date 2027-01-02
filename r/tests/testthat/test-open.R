test_that("Open arguments are validated before network access", {
  expect_error(bb3::context("plus"), "Expected open")
  expect_error(bb3::context(NA_character_), "single string")
  expect_error(bb3::query(c("SELECT 1", "SELECT 2")), "single string")
})

test_that("extendr returns the DuckDB setup SQL", {
  setup <- setup_sql()
  expect_type(setup, "character")
  expect_length(setup, 1L)
  expect_match(setup, "READ_ONLY", fixed = TRUE)
})

test_that("Windows queries use the bundled DuckDB driver and stay lazy", {
  skip_if_not(.Platform$OS.type == "windows")
  local_mocked_bindings(setup_sql = function() "SELECT 1")
  rows <- bb3::query("SELECT i AS id FROM range(3000000000, 3000000005) t(i)")
  on.exit(
    {
      DBI::dbDisconnect(state$con)
      state$con <- NULL
    },
    add = TRUE
  )

  rows <- rows |>
    dplyr::filter(id > 3000000002) |>
    dplyr::select(id)
  expect_s3_class(rows, "tbl_lazy")
  expect_equal(
    DBI::dbGetQuery(state$con, "PRAGMA platform")$platform,
    "windows_amd64"
  )
  expect_equal(dplyr::collect(rows)$id, 3000000003:3000000004, tolerance = 0)
})
