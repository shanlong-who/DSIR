#' Inspect a GHO Code Across Directories
#'
#' Compare provider names and optional country coverage without combining
#' estimates. Each directory is queried separately through [gho_indicators()].
#'
#' @param indicator One exact, case-sensitive GHO code.
#' @param area,year_from,year_to Country selection and inclusive years as in
#'   [gho_data()]. Supplying a filter requests coverage by default.
#' @param coverage Request [gho_coverage()] for listed providers. Without
#'   filters the default only checks the directories.
#' @param details If true, retrieve the selected observations to inspect
#'   actual dimension values, units, response types and the latest usable
#'   year. Also request the provider-wide timestamp via [gho_last_updated()].
#'   With no filters this can download large global series.
#' @return A tibble with one row per backend, listing status, catalog origin,
#'   country and year coverage, and a reusable download call. `latest_year`
#'   includes rows with missing estimates. `latest_usable` excludes missing
#'   values and recognized response-status text. List columns contain
#'   dimensions, units and update diagnostics when requested. Missing
#'   coverage means unknown or unchecked. Directory metadata are available
#'   through [dsir_metadata()]. Matching codes may use different definitions.
#' @seealso [gho_download()], [gho_dimensions()]
#' @export
#' @examples
#' \donttest{
#' gho_info("MH_6")
#' gho_info("SDGSUICIDE", area = c("PHL", "VNM"), details = TRUE)
#' }
gho_info <- function(indicator, area = NULL, year_from = NULL, year_to = NULL,
                     coverage = !is.null(area) || !is.null(year_from) || !is.null(year_to),
                     details = FALSE) {
  .dsi_check_flag(coverage, "coverage")
  .dsi_check_flag(details, "details")
  if (!rlang::is_string(indicator) || !nzchar(trimws(indicator))) {
    cli::cli_abort("{.arg indicator} must be one non-empty GHO code.")
  }
  .who_codes(area, "area")
  .who_year(year_from, "year_from")
  .who_year(year_to, "year_to")
  catalog <- gho_indicators(indicator, backend = "both")
  sources <- dsir_metadata(catalog)$sources
  selection <- list(indicator = indicator, spatial_type = "country", area = area,
                    year_from = year_from, year_to = year_to)
  selection <- Filter(Negate(is.null), selection)
  inspect <- function(provider) {
    origin <- sources$retrieval_status[match(provider, sources$backend)]
    hit <- which(catalog$IndicatorCode == indicator & catalog$backend == provider)
    listed <- if (origin == "not_retrieved") NA else length(hit) > 0L
    args <- c(selection, list(backend = provider))
    call <- as.call(c(list(as.name("gho_data")), args))
    row <- tibble::tibble(backend = provider, code = indicator,
      name = catalog$IndicatorName[hit[1L]], listed = listed, catalog_origin = origin,
      status = "unchecked", locations = NA_integer_, first_year = NA_integer_,
      latest_year = NA_integer_, latest_usable = NA_integer_, units = list(NULL),
      dimensions = list(NULL), update = list(NULL),
      download = if (isTRUE(listed)) deparse1(call) else NA_character_)
    if (!isTRUE(listed) || !(coverage || details)) return(row)
    if (details) {
      values <- do.call(gho_data, c(args, list(keep_dimensions = TRUE, keep_metadata = TRUE)))
      row$update <- list(gho_last_updated(indicator, backend = provider, diagnostics = TRUE))
    } else {
      values <- do.call(gho_coverage, args)
    }
    result <- dsir_metadata(values)$result
    row$status <- result$status
    if (!isTRUE(result$complete)) return(row)
    row$locations <- length(unique(stats::na.omit(values$location)))
    years <- if (details) values$year else c(values$year_min, values$year_max)
    if (any(!is.na(years))) {
      row$first_year <- min(years, na.rm = TRUE)
      row$latest_year <- max(years, na.rm = TRUE)
    }
    if (details) {
      row$dimensions <- list(.dsi_breakdowns(values))
      row$units <- list(.dsi_data_values(values[["unit"]]))
      row$latest_usable <- .dsi_last_usable(values)
      if (nrow(values) && !any(.dsi_usable(values))) row$status <- "status_only"
    }
    row
  }
  out <- vctrs::vec_rbind(inspect("xmart"), inspect("legacy"))
  .dsi_result(out, "gho", "directory_comparison", origin = catalog,
              query = c(selection, list(coverage = coverage, details = details)))
}

.dsi_usable <- function(x) {
  text <- tolower(trimws(x$value))
  is.finite(x$value_num) | (!is.na(text) &
    !text %in% c("", "na", "n/a", "not available", "not applicable", "no data"))
}

.dsi_last_usable <- function(x) {
  years <- x$year[.dsi_usable(x) & !is.na(x$year)]
  if (length(years)) max(years) else NA_integer_
}

.dsi_breakdowns <- function(x) {
  fields <- grep("^dim[123]$|^dim_", names(x), value = TRUE)
  codes <- lapply(x[fields], .dsi_data_values)
  codes[lengths(codes) > 0L]
}

#' Download Multiple GHO Indicators and Track Each Outcome
#'
#' Download distinct codes sequentially using the same filters. Each request
#' uses [gho_data()] with dimensions and provider metadata retained. The
#' usual bounded HTTP retry policy applies. A failed code does not interrupt
#' the rest of the batch.
#'
#' @param indicator Character vector, data frame with `indicator_code` or
#'   `IndicatorCode`, or an earlier batch to retry only its failed requests.
#'   Surrounding spaces, missing codes, blank cells and literal `"NA"` are
#'   removed. Duplicate codes are requested once, in first appearance order.
#' @param progress Show one progress message per request.
#' @inheritParams gho_data
#' @return A `gho_batch` list. `data` is a combined table, `status` has one
#'   row per code with actual backend, row counts, last recorded year
#'   (`latest_year`), last usable year (`latest_usable`) and diagnostics.
#'   `items` retains named [dsir_data][as_dsir_data] objects,
#'   `metadata` retains their retrieval records and `selection` records the
#'   settings. Outcomes are `success`, `empty`, `status_only` (rows without
#'   usable responses) or `failed` (including incomplete requests). Only
#'   complete results enter the combined table. Numeric zero and text such as
#'   Yes and No are valid. Review other provider-specific response codes.
#'   Retry using the previous batch alone, optionally changing progress.
#' @seealso [gho_info()], [bind_indicators()]
#' @export
#' @examples
#' \donttest{
#' batch <- gho_download(c("MH_6", "SDGSUICIDE"), area = "PHL", backend = "legacy")
#' batch$status
#' summary(batch$items[["MH_6"]])
#' batch <- gho_download(batch)
#' }
gho_download <- function(indicator, spatial_type = "country", area = NULL,
                         year_from = NULL, year_to = NULL, dim1 = NULL, dim2 = NULL,
                         dim3 = NULL, dimensions = NULL, backend = NULL, progress = interactive()) {
  .dsi_check_flag(progress, "progress")
  if (inherits(indicator, "gho_batch")) {
    if (length(setdiff(names(match.call())[-1L], c("indicator", "progress")))) {
      cli::cli_abort("Retry the batch with its original selection or start a new download.")
    }
    selection <- indicator$selection
    records <- indicator$records
    codes <- indicator$status$code[indicator$status$status == "failed"]
    if (!length(codes)) return(indicator)
  } else {
    if (is.data.frame(indicator)) {
      indicator <- indicator[["indicator_code"]] %||% indicator[["IndicatorCode"]]
      if (is.factor(indicator)) indicator <- as.character(indicator)
    }
    if (!is.character(indicator)) cli::cli_abort("Supply codes or an indicator_code column.")
    codes <- unique(trimws(indicator))
    codes <- codes[!is.na(codes) & !codes %in% c("", "NA")]
    if (!length(codes)) cli::cli_abort("No indicator codes supplied.")
    selection <- list(spatial_type = spatial_type, area = area, year_from = year_from,
      year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, dimensions = dimensions,
      backend = .who_config(backend)$backend, keep_dimensions = TRUE, keep_metadata = TRUE)
    records <- list()
  }
  for (i in seq_along(codes)) {
    code <- codes[i]
    if (progress) cli::cli_inform("[{i}/{length(codes)}] {code}")
    records[[code]] <- .gho_download_one(code, selection)
  }
  status <- do.call(vctrs::vec_rbind, unname(lapply(records, `[[`, "status")))
  items <- lapply(records, `[[`, "item")
  metadata <- lapply(records, `[[`, "metadata")
  data <- do.call(bind_indicators, unname(items[status$status != "failed"]))
  if (any(status$status == "failed")) {
    cli::cli_warn("Some GHO requests failed. Inspect the status table and retry with {.fn gho_download}.")
  }
  structure(list(data = data, status = status, items = items, metadata = metadata,
                 selection = selection, records = records), class = "gho_batch")
}

.gho_download_one <- function(code, selection) {
  diagnostics <- character()
  item <- tryCatch(withCallingHandlers(
    do.call(gho_data, c(list(indicator = code), selection)),
    warning = function(w) {
      diagnostics <<- c(diagnostics, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = identity)
  error <- inherits(item, "error")
  if (error) diagnostics <- c(diagnostics, conditionMessage(item))
  metadata <- if (!error) dsir_metadata(item)
  complete <- isTRUE(metadata$result$complete) &&
    metadata$result$status %in% c("success", "empty")
  status <- if (!complete) {
    "failed"
  } else if (!nrow(item)) {
    "empty"
  } else if (!any(.dsi_usable(item))) {
    "status_only"
  } else {
    "success"
  }
  row <- tibble::tibble(code = code, backend = metadata$query$actual_backend %||% NA_character_,
    status = status, rows = if (complete) nrow(item) else NA_integer_,
    latest_year = if (complete && any(!is.na(item$year))) max(item$year, na.rm = TRUE) else NA_integer_,
    latest_usable = if (complete) .dsi_last_usable(item) else NA_integer_,
    message = paste(unique(diagnostics), collapse = " | "))
  list(item = if (!error) item, metadata = metadata, status = row)
}

#' @export
print.gho_batch <- function(x, ...) {
  print(x$status, ...)
  invisible(x)
}
