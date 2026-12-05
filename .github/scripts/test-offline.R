# Run the default test suite from the package root. Individual tests may
# install their own response fixtures. Record any request that lacks one,
# even when a fail-soft download catches its error.
library(testthat)

Sys.unsetenv("DSIR_RUN_LIVE_TESTS")
Sys.setenv(NOT_CRAN = "true")
blocked <- character()
reject_request <- function(req) {
  endpoint <- sub("[?].*$", "", req$url)
  blocked <<- c(blocked, endpoint)
  stop("Unmocked HTTP request to ", endpoint, call. = FALSE)
}

results <- httr2::with_mocked_responses(reject_request, test_local(
  reporter = "summary", stop_on_failure = FALSE, stop_on_warning = FALSE
))
counts <- colSums(as.data.frame(results)[c("passed", "failed", "warning", "skipped", "error")])
print(counts)
if (length(blocked)) {
  stop("Unmocked HTTP requests: ", paste(unique(blocked), collapse = ", "), call. = FALSE)
}
stopifnot(counts[["passed"]] > 0, all(counts[c("failed", "warning", "error")] == 0))
message("Unmocked HTTP requests: 0")
