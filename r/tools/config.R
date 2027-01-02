source("tools/msrv.R")

is_debug <- nzchar(Sys.getenv("DEBUG"))
.profile <- ifelse(is_debug, "", "--release")
.libdir <- ifelse(is_debug, "debug", "release")

is_windows <- .Platform[["OS.type"]] == "windows"

mv_ofp <- if (is_windows) "src/Makevars.win" else "src/Makevars"
mv_txt <- readLines(paste0(mv_ofp, ".in"))
new_txt <- gsub("@PROFILE@", .profile, mv_txt) |>
  gsub("@LIBDIR@", .libdir, x = _)

con <- file(mv_ofp, open = "wb")
writeLines(new_txt, con, sep = "\n")
close(con)

message("`tools/config.R` has finished.")
