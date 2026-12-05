# Coverage is a summary of a verified retrieval, including matching rows
# whose estimate is missing. It is never a summary of the pages received so far.
.dsi_coverage <- function(df, source, backend, query, location, year,
                          decode_location = identity) {
  sdg <- source == "sdg"
  keys <- tibble::tibble(location = character())
  if (sdg) keys$series <- character()
  out <- tibble::add_column(keys, year_min = integer(), year_max = integer(),
                            n_years = integer(), n_obs = integer())
  result <- attr(df, "dsir_metadata", exact = TRUE)$result
  status <- result$status %||% "failed"
  if (status %in% c("partial", "incomplete")) status <- "incomplete"
  if (!status %in% c("success", "empty", "incomplete")) status <- "failed"
  fields <- c(location, year, if (sdg) "series")
  if (status %in% c("success", "empty")) {
    missing <- setdiff(fields, names(df))
    if (nrow(df) && length(missing)) {
      cli::cli_warn("Cannot summarise coverage: missing column{?s} {.val {missing}}.")
      status <- "failed"
    } else if (!isTRUE(result$complete)) {
      cli::cli_warn("Coverage completeness could not be verified. No summary returned.")
      status <- "incomplete"
    } else if (nrow(df)) {
      keys <- tibble::tibble(location = as.character(decode_location(df[[location]])))
      if (sdg) keys$series <- as.character(df$series)
      if (anyNA(keys$location) || any(!nzchar(keys$location))) {
        cli::cli_warn("Coverage locations could not be identified. No summary returned.")
        status <- "failed"
      } else {
        groups <- vctrs::vec_group_loc(keys)
        years <- suppressWarnings(as.integer(df[[year]]))
        known <- lapply(groups$loc, function(i) sort(unique(years[i]), na.last = NA))
        out <- groups$key
        out$year_min <- vapply(known, function(x) x[1L], integer(1))
        out$year_max <- vapply(known, function(x) if (length(x)) max(x) else NA_integer_, integer(1))
        out$n_years <- lengths(known)
        out$n_obs <- lengths(groups$loc)
        out <- out[do.call(order, groups$key), , drop = FALSE]
      }
    }
  }
  out <- .dsi_result(out, source, "coverage", query, origin = df,
                     backend = backend, status = status)
  class(out) <- c("dsir_coverage", class(out))
  out
}

#' @export
print.dsir_coverage <- function(x, ...) {
  status <- attr(x, "dsir_metadata", exact = TRUE)$result$status
  cat(switch(status,
    success = "Coverage query complete.",
    empty = "Coverage query complete. No matching observations.",
    failed = "Coverage query failed. Coverage is unknown.",
    incomplete = "Coverage download incomplete. No summary returned."), "\n", sep = "")
  NextMethod("print")
  invisible(x)
}
