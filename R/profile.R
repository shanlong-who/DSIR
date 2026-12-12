#' Profile a Cleaned Indicator Before Analysis
#'
#' Check a single indicator offline. Inspect geography, usable years, text
#' responses and unresolved breakdowns before comparing countries.
#'
#' @param x Cleaned DSIR observations for one source, indicator and series.
#' @param area Optional ISO3 vector defining the locations required for a
#'   common year. Defaults to all recorded ISO3 locations in the table.
#' @return A list of class `dsir_profile`. `coverage` describes available rows
#'   by location. `latest_common_year` requires one usable row per requested
#'   location in that year. `multiple` lists location-years with more than
#'   one row, including legitimate breakdowns. `responses` counts text-only
#'   answers and status labels separately. `dimensions` lists observed codes,
#'   and `metadata` retains the original query and its status.
#' @details A finite estimate, including zero, or a nonblank text response
#'   counts as usable. Recognized missing labels are NA, N/A, Not available,
#'   Not applicable and No data, ignoring case. Check local conventions.
#'   A common year describes availability only. Use [dsir_check_coverage()]
#'   to assess numeric comparability. Counts refer to the current rows and
#'   cannot establish absence after a failed request or filtering.
#' @seealso [gho_info()], [dsir_metadata()], [plot.dsir_data()]
#' @export
#' @examples
#' x <- gho_clean(data.frame(IndicatorCode = "X", IndicatorName = "Policy",
#'   SpatialDim = c("PHL", "LAO"), TimeDim = 2024L, Value = c("Yes", "No")))
#' dsir_profile(x)
dsir_profile <- function(x, area = NULL) {
  x <- as_dsir_data(x)
  metadata <- dsir_metadata(x)
  if (nrow(metadata$indicators) > 1L) {
    cli::cli_abort("Select a single indicator, provider, series and unit before profiling.")
  }
  if (!is.null(area)) {
    area <- unique(toupper(.who_codes(area, "area")))
    if (!all(grepl("^[A-Z]{3}$", area))) cli::cli_abort("Supply three-letter area codes.")
    x <- x[x$iso3 %in% area, ]
  } else {
    area <- .dsi_data_values(x$iso3)
  }
  usable <- .dsi_usable(x)
  text <- !is.finite(x$value_num) & !is.na(x$value) & nzchar(trimws(x$value))
  response <- tibble::tibble(answer = trimws(x$value[text]), usable = usable[text])
  responses <- vctrs::vec_count(response, sort = "count")
  responses <- tibble::add_column(responses$key, n = responses$count)
  cells <- vctrs::vec_group_loc(tibble::tibble(iso3 = x$iso3, year = x$year))
  multiple <- tibble::add_column(cells$key, rows = lengths(cells$loc))
  multiple <- multiple[multiple$rows > 1L & !is.na(multiple$iso3), ]
  coverage <- tibble::tibble(iso3 = area)
  groups <- split(seq_len(nrow(x)), x$iso3)
  indices <- unname(groups[area])
  coverage$rows <- lengths(indices)
  coverage$usable <- vapply(indices, function(i) sum(usable[i]), integer(1))
  years <- lapply(indices, function(i) {
    observed <- x$year[i]
    observed[usable[i] & !is.na(observed)]
  })
  coverage$latest_usable <- vapply(years, function(y) if (length(y)) max(y) else NA_integer_, integer(1))
  common <- Reduce(intersect, lapply(years, unique))
  common <- setdiff(common, multiple$year)
  failed <- metadata$result$status %in% c("failed", "invalid", "incomplete", "partial")
  latest <- if (length(common) && !isTRUE(failed)) max(common) else NA_integer_
  structure(list(coverage = coverage, latest_common_year = latest, multiple = multiple,
    responses = responses, dimensions = .dsi_breakdowns(x), rows = nrow(x),
    missing_numeric = sum(!is.finite(x$value_num)), usable = sum(usable),
    metadata = metadata), class = "dsir_profile")
}

#' @export
print.dsir_profile <- function(x, ...) {
  cat("Indicator:", paste(unique(x$metadata$indicators$id), collapse = ", "),
      "| Retrieval:", x$metadata$result$status %||% "unverified", "\n")
  cat("Requested or recorded areas:", nrow(x$coverage), "| Rows:", x$rows,
      "| Usable responses:", x$usable, "| Without a finite estimate:", x$missing_numeric, "\n")
  cat("Latest common year:", x$latest_common_year,
      "| Area-years with multiple rows:", nrow(x$multiple), "\n")
  .dsi_print_dimensions(x$dimensions, NULL, limit = 6L)
  if (nrow(x$responses)) print(x$responses, ...)
  invisible(x)
}

.dsi_selection_hint <- function(data, fields) {
  codes <- .dsi_breakdowns(data)
  fields <- intersect(fields, names(codes))
  suggestions <- vapply(fields, function(field) {
    values <- codes[[field]]
    paste0(field, ": ", paste(utils::head(values, 5L), collapse = ", "),
           if (length(values) > 5L) ", ..." else "")
  }, character(1))
  totals <- intersect(fields, c("dim_sex", "dim_age"))
  totals <- totals[vapply(codes[totals], function(x) "TOTAL" %in% x, logical(1))]
  if (length(totals) && any(Reduce(`&`, lapply(data[totals], function(x) x %in% "TOTAL")))) {
    filters <- paste(paste0(totals, ' == "TOTAL"'), collapse = ", ")
    suggestions <- c(suggestions, paste0("For recorded totals try dplyr::filter(x, ", filters, ")."))
  }
  paste(c(suggestions, "Inspect dsir_profile(x)$dimensions before selecting strata."), collapse = "\n")
}
