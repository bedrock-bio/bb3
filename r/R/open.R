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

connect_duckdb <- function(home) {
  if (.Platform$OS.type == "windows") {
    dll <- system.file(
      "adbc",
      "bb3_duckdb.dll",
      package = "bb3",
      mustWork = TRUE
    )
    driver <- adbcdrivermanager::adbc_driver(
      dll,
      entrypoint = "duckdb_adbc_init"
    )
    dir.create(home, recursive = TRUE, showWarnings = FALSE)
    return(DBI::dbConnect(
      adbi::adbi(driver),
      bigint = "numeric",
      extension_directory = home
    ))
  }

  DBI::dbConnect(duckdb::duckdb(home = home))
}

query <- function(sql) {
  if (!is.character(sql) || length(sql) != 1L || is.na(sql)) {
    stop("sql must be a single string", call. = FALSE)
  }

  con <- state$con
  if (is.null(con)) {
    home <- file.path(tools::R_user_dir("bb3", "cache"), "open")
    con <- connect_duckdb(home)
    on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
    tryCatch(
      DBI::dbExecute(con, setup_sql()),
      error = function(e) {
        stop(
          "Could not attach Open. Check your connection and retry",
          call. = FALSE
        )
      }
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
