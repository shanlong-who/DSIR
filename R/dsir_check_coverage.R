#' Check Country and Year Coverage Before Comparing Estimates
#'
#' Use a downloaded and cleaned GHO, GHE or SDG table to check an expected
#' country-year grid. This function works offline. The source-specific
#' coverage helpers summarize available years, while this check keeps each
#' requested cell and explains whether its estimate can enter a comparison.
#'
#' @param data A DSIR cleaned observation table for one indicator or GHE
#'   cause. Retain dimensions and metadata for GHO and SDG, or use
#'   `ghe_clean(..., keep_dimensions = TRUE)` for GHE.
#' @param area Non-empty vector of uppercase ISO3 country codes.
#' @param year Non-empty vector of finite integer years.
#'
#' @return A tibble with one row per requested area and year, including source,
#'   backend, indicator or cause, series or measure, unit, population context,
#'   the recorded retrieval status, observation count, estimate and a reason.
#'   `status` is one of:
#'   * `observed`: one finite estimate with a common definition and unit,
#'     including a true zero.
#'   * `no_observation`: a complete in-scope retrieval had no matching row.
#'   * `missing_value`: a matching row has no finite estimate.
#'   * `request_failed`: the source recorded an unsuccessful or partial
#'     retrieval, or discarded an invalid response.
#'   * `needs_review`: a duplicate, incomparable definition, unresolved
#'     stratum, outside-scope or unverified absence.
#'
#' @details
#' Recorded source and retrieval fields come from [dsir_metadata()]. Absence
#' cannot be verified after subsetting, without a complete recorded query,
#' or outside that query's country and year selection. Pass the original result
#' and use `area` and `year` to select the grid. Observed estimates with
#' comparable recorded fields can also be screened in manually supplied tables.
#' Finite values from unambiguous rows remain visible for investigation even
#' when the status requires review. Use only `observed` rows in a comparison.
#' No weights, automatic source substitution, or unit conversion are applied.
#' @seealso [dsir_metadata()], [gho_coverage()], [ghe_coverage()], [sdg_coverage()]
#' @export
dsir_check_coverage <- function(data, area, year) {
  if (!is.character(area) || !length(area) || anyNA(area) ||
      any(!grepl("^[A-Z]{3}$", area))) {
    cli::cli_abort("{.arg area} must contain uppercase ISO3 codes.")
  }
  if (!is.numeric(year) || !length(year) || anyNA(year) ||
      any(!is.finite(year) | year != trunc(year) | abs(year) > .Machine$integer.max)) {
    cli::cli_abort("{.arg year} must contain finite integer years.")
  }
  data <- as_dsir_data(data)
  metadata <- dsir_metadata(data)
  data <- .dsi_data_plain(data)
  grid <- tibble::tibble(iso3 = rep(unique(area), each = length(unique(year))),
    year = rep(as.integer(unique(year)), times = length(unique(area))))
  query <- metadata$query
  retrieval <- metadata$result$status %||% "unverified"
  failed <- retrieval %in% c("failed", "invalid", "incomplete", "partial")
  source <- .dsi_coverage_code(c(metadata$source, data$source))
  backend <- .dsi_coverage_code(c(metadata$sources$backend, data[["provider"]],
    metadata$provenance$retrieval$backend))
  complete <- isTRUE(metadata$result$complete) &&
    isTRUE(metadata$result$rows == nrow(data)) && identical(metadata$kind, "observations") &&
    identical(metadata$processing$row_scope, "input")
  in_scope <- .dsi_coverage_scope(grid, query, source)
  keys <- data[c("iso3", "year")]
  # Older cleaned GHO tables carry territories only in the location field.
  if (identical(source, "gho")) {
    missing <- is.na(keys$iso3) & data$location %in% DSIR::who_areas$iso3
    keys$iso3[missing] <- data$location[missing]
  }
  if (identical(source, "sdg")) {
    missing <- is.na(keys$iso3)
    keys$iso3[missing] <- .dsi_area_iso(data$location[missing])
  }
  cell <- vctrs::vec_match(keys, grid)
  groups <- split(which(!is.na(cell)), cell[!is.na(cell)])
  rows <- unname(groups[as.character(seq_len(nrow(grid)))])
  n <- lengths(rows)
  selected <- vapply(rows, function(i) if (length(i) == 1L) i else NA_integer_, integer(1))
  context <- NULL
  problem <- NULL
  eligible <- which(!is.na(cell) & (in_scope %in% TRUE)[cell])
  if (!length(query)) eligible <- which(!is.na(cell))
  if (!failed && length(eligible)) {
    context <- tryCatch(.dsi_plot_context(data[eligible, , drop = FALSE], metadata,
      mapped = character(), interval = FALSE), error = identity)
    if (inherits(context, "error")) {
      problem <- conditionMessage(context)
      context <- NULL
    } else if (context$unit == "Value (unit not recorded)") {
      problem <- "The unit is not recorded."
      context <- NULL
    }
  }

  status <- rep("needs_review", nrow(grid))
  reason <- rep("The absence cannot be verified from this result.", nrow(grid))
  out_of_scope <- in_scope %in% FALSE
  no_row <- n == 0L & in_scope %in% TRUE & isTRUE(complete)
  value <- data$value_num[selected]
  value[!is.finite(value)] <- NA_real_
  reason[out_of_scope] <- "Outside the recorded country or year selection."
  status[no_row] <- "no_observation"
  reason[no_row] <- "No matching row in the complete retrieval."
  observed <- n == 1L & !out_of_scope
  if (!is.null(context)) {
    status[observed] <- ifelse(is.na(value[observed]), "missing_value", "observed")
    reason[observed] <- ifelse(is.na(value[observed]), "The estimate is missing or non-finite.", NA_character_)
  }
  if (!is.null(problem)) reason[observed] <- problem
  reason[n > 1L & !out_of_scope] <- "Multiple observations match this country and year."
  if (failed) {
    status[!out_of_scope] <- "request_failed"
    reason[!out_of_scope] <- paste("Recorded retrieval status", retrieval)
  }
  value[out_of_scope | failed] <- NA_real_
  tibble::add_column(grid, source = source, backend = backend,
    indicator = .dsi_coverage_code(c(data$id, query$indicator, query$cause)),
    series = .dsi_coverage_code(c(data$series, query$series, query$measure)),
    unit = if (is.null(context)) NA_character_ else context$unit,
    strata = if (is.null(context) || !length(context$strata)) NA_character_ else
      paste(context$strata, collapse = " | "),
    retrieval_status = retrieval, status = status, n_obs = n,
    value_num = value, reason = reason)
}

.dsi_coverage_code <- function(x) {
  x <- unique(as.character(x[!is.na(x) & nzchar(x)]))
  if (length(x) == 1L) x else NA_character_
}

.dsi_coverage_scope <- function(grid, query, source) {
  if (!length(query) || is.na(source)) return(rep(NA, nrow(grid)))
  if (source == "sdg") {
    codes <- .dsi_area_m49(grid$iso3)
    requested <- query$area_codes
    if (!is.null(requested)) {
      # UN requests can use bare or zero-padded M49 identifiers.
      codes <- suppressWarnings(as.integer(codes))
      requested <- suppressWarnings(as.integer(requested))
    }
    area <- !is.na(codes) & (is.null(requested) | codes %in% requested)
  } else {
    requested <- toupper(as.character(query$area))
    m49 <- grepl("^[0-9]{1,3}$", requested)
    requested[m49] <- .dsi_area_iso(requested[m49])
    area <- !length(requested) | grid$iso3 %in% requested
    if (source == "gho") {
      country <- tolower(query$spatial_type %||% if (length(requested)) "country" else "")
      if (!identical(country, "country")) area[] <- NA
    }
  }
  area[!grid$iso3 %in% DSIR::who_areas$iso3] <- NA
  area & (is.null(query[["year"]]) | grid$year %in% query[["year"]]) &
    grid$year >= (query$year_from %||% -Inf) & grid$year <= (query$year_to %||% Inf)
}
