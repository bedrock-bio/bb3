state <- new.env(parent = emptyenv())

context <- function(name = NULL) {
  if (
    !is.null(name) &&
      (!is.character(name) || length(name) != 1L || is.na(name))
  ) {
    stop("name must be a single string", call. = FALSE)
  }
  response <- context_json(name)
  if (!is.null(response$error)) {
    stop(response$error, call. = FALSE)
  }
  jsonlite::fromJSON(response$json, simplifyVector = FALSE)
}

query <- function(sql) {
  if (!is.character(sql) || length(sql) != 1L || is.na(sql)) {
    stop("sql must be a single string", call. = FALSE)
  }

  con <- state$con
  if (is.null(con)) {
    home <- file.path(tools::R_user_dir("bb3", "cache"), "open")
    con <- DBI::dbConnect(duckdb::duckdb(home = home))
    on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
    setup <- setup_sql()
    message <- "Check the DuckDB httpfs, avro and iceberg extensions"
    tryCatch(
      {
        DBI::dbExecute(con, setup[[1]])
        message <- "Could not attach Open. Check your connection and retry"
        DBI::dbExecute(con, setup[[2]])
      },
      error = function(e) stop(message, call. = FALSE)
    )
    state$con <- con
    on.exit(NULL)
  }

  quoted <- DBI::dbQuoteString(con, sql)
  statement <- dbplyr::sql(paste0("SELECT * FROM query(", quoted, ")"))
  dplyr::tbl(con, statement)
}

.onUnload <- function(libpath) {
  if (!is.null(state$con)) DBI::dbDisconnect(state$con, shutdown = TRUE)
}
