#' Inspect a GHO Code Across Directories
#'
#' Compare provider names and optional country coverage without combining
#' estimates. Each directory is queried separately through [gho_indicators()].
#'
#' @param indicator One exact, case-sensitive GHO code.
#' @inheritParams gho_data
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
#' # Compare bundled directory entries before checking live coverage.
#' gho_catalog[gho_catalog$IndicatorCode == "MH_6", c("backend", "IndicatorName")]
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' gho_info("MH_6")
#' gho_info("SDGSUICIDE", area = c("PHL", "VNM"),
#'          year_from = 2019, year_to = 2020, details = TRUE)
gho_info <- function(indicator, area = NULL, ..., year = NULL, year_from = NULL, year_to = NULL,
                     coverage = !is.null(area) || !is.null(year_from) ||
                       !is.null(year_to) || !is.null(year),
                     details = FALSE) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  .dsi_check_flag(coverage, "coverage")
  .dsi_check_flag(details, "details")
  if (!rlang::is_string(indicator) || !nzchar(trimws(indicator))) {
    cli::cli_abort("{.arg indicator} must be one non-empty GHO code.")
  }
  .who_codes(area, "area")
  .who_year(year_from, "year_from")
  .who_year(year_to, "year_to")
  selection <- list(indicator = indicator, spatial_type = "country", area = area,
                    year_from = year_from, year_to = year_to)
  selection <- Filter(Negate(is.null), .gho_year_args(selection, year))
  catalog <- gho_indicators(indicator, backend = "both")
  sources <- dsir_metadata(catalog)$sources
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
#' @param checkpoint Optional directory dedicated to this job. Use a new or
#'   empty local directory. Save one self-contained record per indicator.
#' @param resume Reopen a checkpoint using the original ordered inventory,
#'   filters, backend and cache settings. Only use trusted local checkpoints.
#' @inheritParams gho_data
#' @details
#' Save the manifest before the first request. Each committed item includes
#' its data and metadata, independent of the observation cache. On restart,
#' verified items (including empty and status-only responses) are kept.
#' Restart interrupted indicators from page one. Missing, damaged and failed
#' items, including failed online refreshes, are retried. Compare acquisition
#' times and releases before combining estimates across a long-running job.
#'
#' A directory error before starting stops the job. If saving fails during a
#' batch, scheduling stops and completed results remain available in memory.
#' Use the same call with `resume = TRUE` to continue from disk. Passing a
#' previous batch alone retries in memory without updating the checkpoint.
#' @return A `gho_batch` list. `data` is a combined table, `status` has one
#'   row per code with actual backend, row counts, last recorded year
#'   (`latest_year`), last usable year (`latest_usable`) and diagnostics.
#'   `items` retains named [dsir_data][as_dsir_data] objects,
#'   `metadata` retains their retrieval records and `selection` records the
#'   settings. Outcomes are `success`, `empty`, `status_only` (rows without
#'   usable responses) or `failed` (including incomplete requests). Only
#'   complete results enter the combined table. Numeric zero and text such as
#'   Yes and No are valid. Review other provider-specific response codes.
#'   Inspect `progress`, `delivery`, `refresh`, `freshness`, `retrieved_at`
#'   and `release` in the status table. `expired` flags data older than the
#'   age limit at delivery. A cached item can accompany a failed
#'   refresh. `retrieval_range` covers the first and last known UTC times.
#'   The optional `checkpoint` reports `durable` and `saved_codes`. After a
#'   write failure `saved_codes` gives the last confirmed manifest position.
#' @seealso [gho_info()], [bind_indicators()]
#' @export
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' batch <- gho_download(c("MH_6", "SDGSUICIDE"), area = "PHL", backend = "legacy")
#' batch$status
#' summary(batch$items[["MH_6"]])
#' batch <- gho_download(batch)
#' @examples
#' \dontrun{
#' job <- file.path(tools::R_user_dir("DSIR", "data"), "coverage-run")
#' codes <- c("MCV2", "NCDMORT3070")
#' gho_download(codes, area = "PHL", backend = "xmart", checkpoint = job)
#' gho_download(codes, area = "PHL", backend = "xmart", checkpoint = job, resume = TRUE)
#' }
gho_download <- function(indicator, spatial_type = "country", area = NULL,
                         ..., year = NULL, year_from = NULL, year_to = NULL, dim1 = NULL, dim2 = NULL,
                         dim3 = NULL, dimensions = NULL, backend = NULL, progress = interactive(),
                         cache = "off", cache_dir = NULL, max_age = 7, on_failure = "fail",
                         max_stale = 30, check_freshness = FALSE, checkpoint = NULL, resume = FALSE,
                         release = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  .dsi_check_flag(progress, "progress")
  .dsi_check_flag(resume, "resume")
  .dsi_check_flag(check_freshness, "check_freshness")
  if (resume && is.null(checkpoint)) cli::cli_abort("Supply {.arg checkpoint} to resume.")
  cp <- NULL
  if (inherits(indicator, "gho_batch")) {
    if (length(setdiff(names(match.call())[-1L], c("indicator", "progress")))) {
      cli::cli_abort("Retry the batch with its original selection or start a new download.")
    }
    selection <- indicator$selection
    records <- indicator$records
    codes <- names(records)
  } else {
    if (is.data.frame(indicator)) {
      indicator <- indicator[["indicator_code"]] %||% indicator[["IndicatorCode"]]
      if (is.factor(indicator)) indicator <- as.character(indicator)
    }
    if (!is.character(indicator)) cli::cli_abort("Supply codes or an indicator_code column.")
    codes <- unique(trimws(indicator))
    codes <- codes[!is.na(codes) & !codes %in% c("", "NA")]
    if (!length(codes)) cli::cli_abort("No indicator codes supplied.")
    config <- .gho_cache_config(cache, cache_dir, max_age, on_failure, max_stale, backend)
    selection <- list(spatial_type = spatial_type, area = area, year_from = year_from,
      year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, dimensions = dimensions,
      backend = config$backend, keep_dimensions = TRUE, keep_metadata = TRUE,
      cache = cache, cache_dir = cache_dir, max_age = max_age, on_failure = on_failure,
      max_stale = max_stale, check_freshness = check_freshness)
    selection <- .gho_year_args(selection, year)
    if (!is.null(release) || config$backend == "release") {
      for (code in codes)
        .gho_release_validate(c(list(indicator = code), selection), config$backend,
          release, check_freshness)
      if (!is.null(checkpoint) && endsWith(release, "-latest"))
        cli::cli_abort("Choose a fixed release for a resumable checkpoint.")
      selection$release <- release
    }
    records <- stats::setNames(vector("list", length(codes)), codes)
    if (!is.null(checkpoint)) {
      .who_auto_validate("data", c(list(indicator = codes[1L]), selection))
      unlock <- .gho_checkpoint_lock(checkpoint, resume)
      on.exit(unlock(), add = TRUE)
      if (cache != "off" && dir.exists(config$cache_dir) &&
          identical(normalizePath(checkpoint), normalizePath(config$cache_dir))) {
        cli::cli_abort("Use separate {.arg cache_dir} and {.arg checkpoint} directories.")
      }
      cp <- .gho_checkpoint_open(checkpoint, codes, selection, resume)
      records <- cp$records
      cp$records <- NULL
    }
  }
  .dsi_run_batch("gho", indicator, codes, selection, records, cp, progress)
}

# Share the retry and durable-write rules across all three data sources.
.dsi_run_batch <- function(source, previous, codes, selection, records, cp, progress) {
  needs_request <- function(record) {
    is.null(record) || identical(record$status$status, "failed") ||
      (identical(record$status$refresh, "failed") && !identical(selection$cache, "only"))
  }
  todo <- which(vapply(records, needs_request, logical(1)))
  if (!length(todo) && inherits(previous, paste0(source, "_batch"))) return(previous)
  if (isTRUE(selection$check_freshness) || identical(selection$backend, "release")) {
    cleanup <- .dsi_gho_batch_references()
    on.exit(cleanup(), add = TRUE)
  }
  durable <- TRUE
  for (i in todo) {
    code <- codes[i]
    if (progress) cli::cli_inform("[{i}/{length(codes)}] {code}")
    # A failure to persist progress must not silently allow later requests.
    ok <- tryCatch({
      if (!is.null(cp)) cp <- .gho_checkpoint_save(cp, i)
      records[[i]] <- .dsi_download_one(source, code, selection)
      if (!is.null(cp)) cp <- .gho_checkpoint_save(cp, i, records[[i]])
      TRUE
    }, error = function(e) {
      if (is.null(cp)) stop(e)
      msg <- conditionMessage(e)
      cli::cli_warn(c("Batch stopped at {.val {code}}. Check the saved progress before resuming.",
                      "x" = "{msg}"))
      FALSE
    })
    if (!ok) {
      durable <- FALSE
      break
    }
  }
  saved <- NULL
  if (!is.null(cp)) {
    for (i in which(!lengths(records))) {
      records[[i]] <- .gho_batch_record(codes[i], NULL, "Not completed", cp$job$state[i])
    }
    saved <- list(id = cp$job$id, started_at = cp$job$started_at, durable = durable,
                  saved_codes = codes[cp$job$state == "completed"])
  }
  .gho_batch_result(records, selection, saved, source)
}

.gho_batch_result <- function(records, selection, saved, source = "gho") {
  status <- do.call(vctrs::vec_rbind, unname(lapply(records, `[[`, "status")))
  items <- lapply(records, `[[`, "item")
  metadata <- lapply(records, `[[`, "metadata")
  data <- do.call(bind_indicators, unname(items[status$status != "failed"]))
  if (any(status$status == "failed")) {
    label <- toupper(source)
    retry <- paste0(source, "_download")
    cli::cli_warn("Some {label} requests failed. Inspect the status table and retry with {.fn {retry}}.")
  }
  if (any(status$delivery %in% "fallback")) {
    cli::cli_warn("Some GHO results used fallback data. Review retrieval times and refresh outcomes.")
  } else if (any(status$expired %in% TRUE)) {
    cli::cli_warn("Some cached GHO results were expired at delivery. Review retrieval times.")
  }
  if (any(status$freshness %in% c("unverified", "mismatch"))) {
    cli::cli_warn("Some GHO reference checks did not confirm agreement. Inspect the status table.")
  }
  if (length(unique(stats::na.omit(status$release))) > 1L) {
    cli::cli_warn("The batch contains different source releases. Review before comparing.")
  } else if (identical(selection$backend, "release")) {
    hashes <- vapply(metadata, function(x) x$release$sha256 %||% NA_character_, character(1))
    if (length(unique(stats::na.omit(hashes))) > 1L)
      cli::cli_warn("Different source files were acquired for the same release. Review the file digests.")
  }
  times <- stats::na.omit(status$retrieved_at)
  structure(list(data = data, status = status, items = items, metadata = metadata,
                 selection = selection, records = records, checkpoint = saved,
                 retrieval_range = if (length(times)) range(times) else rep(NA_character_, 2L)),
            class = paste0(source, "_batch"))
}

.dsi_download_one <- function(source, code, selection) {
  fetch <- switch(source, gho = gho_data, ghe = ghe_data, sdg = sdg_data)
  key <- if (source == "ghe") list(cause = code) else list(indicator = code)
  diagnostics <- character()
  item <- tryCatch(withCallingHandlers(
    do.call(fetch, c(key, selection)),
    warning = function(w) {
      diagnostics <<- c(diagnostics, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = identity)
  if (inherits(item, "error")) {
    diagnostics <- c(diagnostics, conditionMessage(item))
    item <- NULL
  }
  .gho_batch_record(code, item, diagnostics, "completed")
}

.gho_batch_record <- function(code, item, diagnostics, progress) {
  metadata <- if (!is.null(item)) dsir_metadata(item)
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
  row <- tibble::tibble(code = code,
    backend = metadata$query$actual_backend %||% metadata$sources$backend[1L] %||% NA_character_,
    status = status, rows = if (complete) nrow(item) else NA_integer_,
    latest_year = if (complete && any(!is.na(item$year))) max(item$year, na.rm = TRUE) else NA_integer_,
    latest_usable = if (complete) .dsi_last_usable(item) else NA_integer_,
    message = paste(unique(diagnostics), collapse = " | "),
    progress = progress,
    delivery = metadata$delivery$mode %||% metadata$sources$retrieval_status[1L] %||% NA_character_,
    expired = metadata$delivery$expired %||% FALSE,
    refresh = metadata$refresh$status %||% NA_character_,
    freshness = metadata$freshness$status %||% NA_character_,
    retrieved_at = metadata$sources$retrieved_at[1L] %||% NA_character_,
    release = metadata$sources$source_release[1L] %||% NA_character_)
  list(item = item, metadata = metadata, status = row)
}

#' @export
print.gho_batch <- function(x, ...) {
  print(x$status, ...)
  invisible(x)
}
