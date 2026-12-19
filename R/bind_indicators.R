#' Bind Cleaned Indicator Tibbles
#'
#' Combines two or more tibbles produced by [gho_clean()] or
#' [sdg_clean()] or [ghe_clean()] into a single tibble. All cleaners output the
#' same 15-column core schema. The result is a uniform table that can be
#' filtered, joined, or visualised without source-specific code paths;
#' use the `source` column to identify GHO, SDG and GHE rows.
#'
#' Inputs do not need to be in any particular order. `NULL` inputs are
#' silently dropped, which makes it ergonomic to write code like
#' `bind_indicators(maybe_gho, maybe_sdg)` where some sources may not
#' have been fetched.
#'
#' Additional columns, including named dimensions from
#' `sdg_clean(keep_dimensions = TRUE)`, are preserved. Columns absent
#' from an input are filled with typed missing values. Binding rows
#' does not harmonise dimension codes or indicator definitions across
#' sources.
#' `gho_clean(keep_metadata = TRUE)` retains a row-level `provider` column
#' so GHO providers remain distinguishable after binding.
#' Binding does not merge the input `who_provenance` attributes; preserve raw
#' pulls or snapshots when request-level provenance is needed.
#'
#' An input with a failed, invalid, incomplete or partial retrieval, or
#' explicit `complete = FALSE`, raises a `dsir_bind_incomplete` warning.
#' Available rows are retained. A valid empty result or unknown completeness
#' alone does not trigger the warning.
#'
#' @param ... Two or more tibbles returned by [gho_clean()] or
#'   [sdg_clean()] or [ghe_clean()] (or any data frame containing the core columns). `NULL`
#'   arguments are dropped. Calling with no inputs — or only `NULL`
#'   inputs — returns the empty 15-column tibble.
#'
#' @return A single [tibble][tibble::tibble] with the unified cleaned-
#'   indicator schema (15 core columns), followed by any additional
#'   columns in first-seen order. Row order is `c(input_1, input_2, ...)`,
#'   preserving within-input order. When a retrieval warning is raised,
#'   `attr(out, "dsir_input_status")` records each non-`NULL` argument's
#'   original position, source, requested indicator and release, retrieval
#'   status, completeness and supplied row count. Unknown fields are `NA`.
#'   This describes the inputs and does not assign provenance to output rows.
#' @seealso [gho_clean()], [sdg_clean()], [ghe_clean()].
#' @export
#'
#' @examples
#' # Two illustrative records in different source formats
#' gho <- gho_clean(data.frame(
#'   IndicatorCode = "A", IndicatorName = "Example A", SpatialDim = "PHL",
#'   TimeDim = 2020L, NumericValue = 42, Value = "42"
#' ))
#' sdg <- sdg_clean(data.frame(
#'   indicator = "B", seriesDescription = "Example B", geoAreaCode = "608",
#'   timePeriodStart = 2020L, value = "27"
#' ))
#' bind_indicators(gho, sdg)[c("source", "id", "iso3", "year", "value_num")]
bind_indicators <- function(...) {
  dfs <- list(...)
  positions <- unname(which(!vapply(dfs, is.null, logical(1))))
  dfs <- unname(dfs[positions])
  if (length(dfs) == 0L) return(.dsi_empty_clean())

  for (i in seq_along(dfs)) {
    if (!is.data.frame(dfs[[i]])) {
      cli::cli_abort(c(
        "Argument {positions[i]} must be a data frame, not {.cls {class(dfs[[i]])[1]}}.",
        "i" = "All inputs should come from {.fn gho_clean}, {.fn sdg_clean} or {.fn ghe_clean}."
      ))
    }
  }

  records <- lapply(dfs, attr, which = "dsir_metadata", exact = TRUE)
  schema_cols <- names(.dsi_clean_schema())
  for (i in seq_along(dfs)) {
    missing_cols <- setdiff(schema_cols, names(dfs[[i]]))
    if (length(missing_cols) > 0L) {
      cli::cli_abort(c(
        "Argument {positions[i]} is missing required column{?s}: {.val {missing_cols}}.",
        "i" = "Did you forget to call {.fn gho_clean}, {.fn sdg_clean} or {.fn ghe_clean} first?"
      ))
    }
    # Keep the core first without discarding optional dimension columns.
    extra_cols <- setdiff(names(dfs[[i]]), schema_cols)
    dfs[[i]] <- dfs[[i]][, c(schema_cols, extra_cols), drop = FALSE]
  }

  out <- .dsi_data_plain(do.call(vctrs::vec_rbind, dfs))
  status <- vapply(records, function(x) x$result$status %||% NA_character_, character(1))
  complete <- vapply(records, function(x) x$result$complete %||% NA, logical(1))
  problem <- status %in% c("failed", "invalid", "incomplete", "partial") | complete %in% FALSE
  if (any(problem)) {
    field <- function(x) {
      if (length(x) && !all(is.na(x))) paste(x, collapse = ", ") else NA_character_
    }
    attr(out, "dsir_input_status") <- tibble::tibble(
      argument = positions,
      source = vapply(records, function(x) field(x$source), character(1)),
      indicator = vapply(records, function(x) field(x$query[["indicator"]]), character(1)),
      release_id = vapply(records, function(x) field(x$query[["release_id"]]), character(1)),
      status = status, complete = complete, rows = vapply(dfs, nrow, integer(1))
    )
    affected <- positions[problem]
    cli::cli_warn(c(
      "Failed or incomplete retrieval in {.fn bind_indicators}.",
      "x" = "Affected argument positions: {affected}.",
      "i" = 'Check {.code attr(out, "dsir_input_status")} for input details.'
    ), class = "dsir_bind_incomplete")
  }
  out
}
