#' Download Global Health Estimates by Cause
#'
#' Run [ghe_data()] once per distinct cause. Retain the cleaned results,
#' sex, age and cause details, with a separate outcome for every cause.
#' A cause total can overlap with its subcategories. Do not add them together.
#'
#' @param cause Numeric or character cause codes, a data frame with
#'   `cause_code`, `cause` or `code`, or an earlier `ghe_batch` to retry.
#'   Blank and missing codes are dropped. Duplicate codes are requested once.
#' @inheritParams ghe_data
#' @param progress Show a progress message before each request.
#' @param checkpoint Optional new or empty local directory for this job.
#'   Use one trusted directory per batch. Each completed item is saved.
#' @param resume Use `TRUE` with the same directory, codes in the same order
#'   and matching filters to continue a job. Failed or unfinished items are
#'   retried. A request interrupted during pagination starts from page one.
#' @details
#' Pass the original batch alone to retry failures in memory. This does
#' not update a checkpoint. Pass the entire batch to [snapshot()] or
#' [dsir_citation()] so that incomplete acquisitions can be detected.
#' [gho_download()] observation caching and release filters are specific to GHO.
#' @return A `ghe_batch` list. `data` combines the complete observations.
#'   `status` gives the code, backend, row count, latest year, latest usable
#'   year and diagnostics, with one of `success`, `empty`, `status_only` or
#'   `failed` for each request. `items` and `metadata` are named by code.
#'   `selection`, `records`, `checkpoint` and `retrieval_range` retain
#'   settings, retry information and acquisition times.
#' @seealso [ghe_causes()], [ghe_coverage()], [sdg_download()]
#' @export
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' deaths <- ghe_download(c(0, 10), area = "PHL", year = 2021,
#'                        sex = "TOTAL", age = "TOTAL", measure = "deaths")
#' deaths$status
#' deaths$items[["0"]]
ghe_download <- function(cause, area = NULL, year = NULL, year_from = NULL,
                         year_to = NULL, sex = NULL, age = NULL, measure = NULL,
                         progress = interactive(), checkpoint = NULL, resume = FALSE) {
  selection <- list(area = area, year = year, year_from = year_from, year_to = year_to,
                    sex = sex, age = age, measure = measure, clean = TRUE, keep_dimensions = TRUE)
  .dsi_source_batch("ghe", cause, selection, progress, checkpoint, resume, names(match.call())[-1L])
}

#' Download SDG Data by Indicator
#'
#' Run [sdg_data()] once per distinct indicator with shared filters, retaining
#' cleaned observations, dimensions and metadata. A series linked to several
#' indicators may occur in more than one item. Check the series and dimensions
#' before aggregating. For a single joint query use [sdg_data()] instead.
#'
#' @param indicator Character indicator codes, a data frame with `indicator`,
#'   `indicator_code`, `IndicatorCode` or `code`, or an earlier `sdg_batch`
#'   to retry. Blank and missing codes are dropped. Each code is requested once.
#' @inheritParams sdg_data
#' @inheritParams ghe_download
#' @details Pass the batch alone to retry failed indicators in memory.
#' This leaves any checkpoint unchanged. Pass the full batch to [snapshot()]
#' or [dsir_citation()] to detect incomplete downloads.
#' @return An `sdg_batch` list with combined complete observations in `data`,
#'   per-code `status` (`success`, `empty`, `status_only` or `failed`), named
#'   `items` and `metadata`, `selection`, `records`, `checkpoint` and
#'   `retrieval_range` as in [ghe_download()].
#' @seealso [sdg_dimensions()], [sdg_coverage()], [gho_download()]
#' @export
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' child <- sdg_download(c("3.2.1", "3.2.2"), area = "PHL", year = c(2015, 2024))
#' child$status
#' if (any(child$status$status == "failed")) child <- sdg_download(child)
sdg_download <- function(indicator, area = NULL, year = NULL, year_from = NULL,
                         year_to = NULL, page_size = 1000L, series = NULL, dimensions = NULL,
                         progress = interactive(), checkpoint = NULL, resume = FALSE) {
  selection <- list(area = area, year = year, year_from = year_from, year_to = year_to,
                    page_size = page_size, series = series, dimensions = dimensions,
                    clean = TRUE, keep_dimensions = TRUE, keep_metadata = TRUE)
  .dsi_source_batch("sdg", indicator, selection, progress, checkpoint, resume, names(match.call())[-1L])
}

.dsi_batch_codes <- function(x, source) {
  fields <- if (source == "ghe") c("cause_code", "cause", "code") else
    c("indicator_code", "IndicatorCode", "indicator", "code")
  if (is.data.frame(x)) {
    key <- intersect(fields, names(x))
    if (!length(key)) cli::cli_abort("Supply a data frame with a code column, e.g. {.field {fields[1]}}.")
    x <- x[[key[1L]]]
  }
  if (is.factor(x)) x <- as.character(x)
  if (!is.null(dim(x)) || !(is.character(x) || (source == "ghe" && is.numeric(x)))) {
    cli::cli_abort("Supply a vector of codes or a matching download batch.")
  }
  codes <- unique(trimws(as.character(x)))
  codes <- codes[!is.na(codes) & !codes %in% c("", "NA")]
  if (!length(codes)) cli::cli_abort("Supply at least one non-missing code.")
  if (source == "ghe" && any(!grepl("^[0-9]+$", codes))) {
    cli::cli_abort("Supply non-negative integer cause codes.")
  }
  codes
}

.dsi_source_batch <- function(source, input, selection, progress, checkpoint, resume, supplied) {
  .dsi_check_flag(progress, "progress")
  .dsi_check_flag(resume, "resume")
  if (resume && is.null(checkpoint)) cli::cli_abort("Supply {.arg checkpoint} to resume.")
  if (inherits(input, paste0(source, "_batch"))) {
    field <- if (source == "ghe") "cause" else "indicator"
    if (length(setdiff(supplied, c(field, "progress")))) {
      cli::cli_abort("Retry the batch with its original selection or start a new download.")
    }
    return(.dsi_run_batch(source, input, names(input$records), input$selection,
                          input$records, NULL, progress))
  }
  codes <- .dsi_batch_codes(input, source)
  from <- .who_year(selection$year_from, "year_from")
  to <- .who_year(selection$year_to, "year_to")
  if (length(from) > 1L || length(to) > 1L || (length(from) && length(to) && from > to)) {
    cli::cli_abort("Supply an ordered, scalar year range.")
  }
  years <- .dsi_year_selection(selection$year, from, to)
  if (!is.null(selection$year)) selection$year <- sort(unique(as.integer(selection$year)))
  if (source == "ghe") {
    for (key in c("area", "sex", "age", "measure")) .who_codes(selection[[key]], key)
    if (any(!selection$measure %in% .ghe_measures()$code)) cli::cli_abort("Unknown GHE measure.")
  } else {
    if (!is.null(selection$area) && !length(selection$area)) cli::cli_abort("Supply a non-empty area selection.")
    .resolve_area(selection$area)
    .sdg_validate_filters(selection$series, selection$dimensions)
    size <- selection$page_size
    if (!rlang::is_integerish(size, n = 1L, finite = TRUE) || size < 1) {
      cli::cli_abort("{.arg page_size} must be a positive integer.")
    }
    selection$page_size <- as.integer(size)
  }
  records <- stats::setNames(vector("list", length(codes)), codes)
  cp <- NULL
  if (!is.null(checkpoint)) {
    # Match equivalent years on disk while retaining each client's exact query.
    scope <- selection
    scope[names(years)] <- years
    scope$source <- source
    scope$backend <- if (source == "ghe") "xmart" else "unsdg"
    unlock <- .gho_checkpoint_lock(checkpoint, resume)
    on.exit(unlock(), add = TRUE)
    cp <- .gho_checkpoint_open(checkpoint, codes, scope, resume)
    records <- cp$records
    cp$records <- NULL
  }
  .dsi_run_batch(source, input, codes, selection, records, cp, progress)
}

#' @export
print.ghe_batch <- function(x, ...) {
  print(x$status, ...)
  invisible(x)
}

#' @export
print.sdg_batch <- function(x, ...) {
  print(x$status, ...)
  invisible(x)
}
