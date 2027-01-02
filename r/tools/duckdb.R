archive <- tempfile(fileext = ".tar.gz")
url <- "https://github.com/duckdb/duckdb/releases/download/v2.0.1/duckdb-shared-libs-windows-amd64.tar.gz"
sha256 <- "d51f23831423b82418ee1d5bae324484f9fbe4a2c2424fa5b6be3392453c62ce"

download.file(url, archive, mode = "wb")
stopifnot(tools::sha256sum(archive) == sha256)
dir.create("inst/adbc", recursive = TRUE, showWarnings = FALSE)
untar(archive, files = "duckdb.dll", exdir = "inst/adbc")
stopifnot(
  file.rename("inst/adbc/duckdb.dll", "inst/adbc/bb3_duckdb.dll"),
  file.copy("../LICENSE.duckdb", "inst/adbc", overwrite = TRUE)
)
