#' Cite the Data Behind a DSIR Analysis
#'
#' Generate English source citations offline from the original acquisition
#' records. Use `citation("DSIR")` separately to cite the software.
#'
#' @param x Raw or cleaned observations from [gho_data()], [ghe_data()] or
#'   [sdg_data()] with acquisition metadata, a batch from [gho_download()],
#'   [ghe_download()] or [sdg_download()],
#'   or a [data_snapshot()] object or trusted local snapshot file.
#' @param format Return one English string per acquisition (`"text"`) or a
#'   tibble suitable for a source table (`"table"`).
#' @return A character vector or a tibble. The table reports the source,
#'   provider, dataset, indicator, label, unit, backend, original UTC
#'   retrieval time, public endpoint, query scope and reported release.
#'   Unknown fields remain missing. A missing core citation field sets
#'   `status` to `"incomplete"` and is listed in `missing_fields`.
#'   Current row count and processing state are separate from the original
#'   selection. Delivery, refresh outcome, and any comparison reference and
#'   verification time are separate from the recorded data source.
#' @details
#' This function never refreshes a cache, resolves labels online or uses the
#' date of a cache read as the retrieval date. API timestamps and verification
#' editions do not establish the source release. The scope describes the
#' request, which may include years or areas without observations.
#' For programme releases, citations identify the edition and source file
#' retrieved, even when the request did not pin an edition.
#' Review changes made after retrieval, especially edits to plain tables
#' where DSIR cannot track modifications.
#'
#' Pass the whole batch. The combined data table lacks the individual
#' acquisition records. Failed items are omitted with a warning. A failed
#' request or a table without acquisition records cannot be cited on its own.
#' Only recognized public endpoints and non-sensitive filter fields are shown.
#' @seealso [dsir_metadata()], [compare_snapshots()]
#' @export
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' x <- gho_data("MCV2", area = "PHL", year_from = 2022, backend = "xmart")
#' if (isTRUE(dsir_metadata(x)$result$complete)) {
#'   dsir_citation(x)
#'   dsir_citation(x, format = "table")
#' }
dsir_citation <- function(x, format = c("text", "table")) {
  format <- match.arg(format)
  if (inherits(x, c("gho_batch", "ghe_batch", "sdg_batch"))) {
    ok <- x$status$status %in% c("success", "empty", "status_only")
    if (!any(ok)) cli::cli_abort("The batch has no completed acquisitions to cite.")
    if (!all(ok)) cli::cli_warn("Omitting failed or unfinished batch items from the citations.")
    codes <- x$status$code[ok]
    items <- lapply(codes, function(code) {
      .dsi_cite_one(x$items[[code]], x$metadata[[code]], expected = code)
    })
    # Never merge independent acquisitions just because printed text matches.
    keys <- vapply(items, function(item) item$key, character(1))
    rows <- lapply(items[!duplicated(keys)], function(item) item$row)
    out <- do.call(vctrs::vec_rbind, rows)
  } else {
    snapshot <- NULL
    if (is.character(x) || inherits(x, "dsir_data_snapshot")) {
      if (is.character(x) && (!rlang::is_string(x) ||
          grepl("^[a-zA-Z][a-zA-Z0-9+.-]+:|^[/\\\\]{2}", x))) {
        cli::cli_abort("Supply a trusted local snapshot file.")
      }
      snapshot <- .dsi_snapshot_read(x, "x")
      x <- snapshot$data
    }
    out <- .dsi_cite_one(x, attr(x, "dsir_metadata", exact = TRUE), snapshot)$row
  }
  if (format == "table") return(out)
  vapply(seq_len(nrow(out)), function(i) .dsi_cite_text(out[i, ]), character(1))
}

# Only include public source URLs. Never echo a full query or local file name.
.dsi_cite_url <- function(url, reference = FALSE) {
  if (!rlang::is_string(url)) return(NA_character_)
  url <- sub("[?#].*$", "", url)
  allowed <- if (reference) {
    "(raw[.]githubusercontent[.]com/GTB-TME/|github[.]com/GTB-TME/|([a-z0-9.-]+[.])?(who[.]int|unicef[.]org)/)"
  } else {
    "(ghoapi[.]azureedge[.]net/api/|xmart-api-public[.]who[.]int/(DATA_|DEX_CMS)/|unstats[.]un[.]org/sdgs/)"
  }
  if (grepl(paste0("^https://", allowed, "[a-zA-Z0-9._/,+-]+$"), url)) url else NA_character_
}

.dsi_cite_value <- function(x) {
  if (!is.atomic(x)) return(NA_character_)
  values <- unique(trimws(as.character(x)))
  values <- values[!is.na(values) & nzchar(values)]
  private <- paste0("([[:cntrl:]]|[\\\\@]|://|(^|[[:space:]])[~/]|[a-z]:/|",
                    "(token|key|password|secret|authorization)[[:space:]]*[=:]|bearer )")
  if (!length(values) || any(grepl(private, values, ignore.case = TRUE))) return(NA_character_)
  paste(values, collapse = ", ")
}

.dsi_cite_scope <- function(query) {
  fields <- c("spatial_type", "area", "area_codes", "year", "year_from", "year_to",
              "age", "sex", "measure", "series", "dim1", "dim2", "dim3")
  selected <- query[intersect(fields, names(query))]
  dims <- query[["dimensions"]]
  if (length(dims)) {
    valid <- grepl("^[a-zA-Z0-9_]+$", names(dims)) &
      !grepl("token|password|secret|key|auth", names(dims), ignore.case = TRUE)
    if (any(valid)) selected <- c(selected, dims[valid])
  }
  selected <- Filter(Negate(is.null), selected)
  if (!length(selected)) {
    if (length(intersect(fields, names(query)))) return("No additional filters")
    return(NA_character_)
  }
  values <- vapply(selected, .dsi_cite_value, character(1))
  if (anyNA(values)) return(NA_character_)
  paste(paste(names(values), values, sep = "="), collapse = ", ")
}

.dsi_cite_one <- function(x, meta, snapshot = NULL, expected = NULL) {
  if (!is.data.frame(x) || (is.null(snapshot) &&
      (!identical(meta$kind, "observations") || !identical(meta$schema_version, 1L)))) {
    cli::cli_abort("Supply observations with acquisition metadata, a snapshot or the original batch.")
  }
  if (isFALSE(meta$result$complete) ||
      any(meta$result$status %in% c("failed", "invalid", "incomplete", "partial"))) {
    cli::cli_abort("Cannot cite a failed or incomplete download.")
  }
  source <- meta$source %||% snapshot$source
  if (!rlang::is_string(source) || !source %in% c("gho", "ghe", "sdg")) {
    cli::cli_abort("Unknown acquisition source.")
  }
  query <- meta$query %||% snapshot$scope$query
  origin <- meta$sources
  backend <- .dsi_cite_value(c(origin[["backend"]], query[["actual_backend"]], snapshot$backend))
  if (!is.na(backend) && !backend %in% .dsi_snapshot_backends(source)) {
    cli::cli_abort("The acquisition backend conflicts with the data source.")
  }
  code <- if (source == "ghe") query[["cause"]] else query[["indicator"]]
  code <- .dsi_cite_value(code %||% snapshot$indicator)
  if (!is.null(expected) && !is.na(code) && !identical(expected, code)) {
    cli::cli_abort("Batch indicator does not match its recorded acquisition.")
  }
  provider <- if (source == "sdg") "United Nations Statistics Division" else "World Health Organization"
  dataset <- switch(source, gho = "Global Health Observatory", ghe = "Global Health Estimates",
                    sdg = "Global SDG Indicators Database")
  when <- .dsi_cite_value(origin[["retrieved_at"]] %||% snapshot$retrieved_at)
  retrieved <- .dsi_timestamp_utc(when)
  endpoint <- .dsi_cite_url(origin[["endpoint"]] %||% snapshot$origin$endpoint %||%
                              snapshot$provenance$query_url)
  if (identical(backend, "release")) {
    .dsi_check_release_record(meta, x)
    release <- meta$release
    if (release$programme == "wuenic") provider <- "WHO and UNICEF"
    dataset <- .dsi_cite_value(c(release$edition, release$dataset))
    endpoint <- .dsi_cite_url(release$url, reference = TRUE)
    if (!is.na(endpoint) && identical(release$url, paste0(endpoint, "?format=csv"))) {
      endpoint <- release$url
    }
  }
  state <- meta$processing$state %||% "untracked"
  if (isTRUE(meta$result$rows != nrow(x)) && state == "untracked") state <- "row count changed"
  label <- unit <- NA_character_
  if (!state %in% c("derived", "subset", "row count changed")) {
    label <- if ("id" %in% names(x)) x[["indicator"]] else
      switch(source, gho = x[["IndicatorName"]], ghe = x[["cause_name"]], sdg = x[["seriesDescription"]])
    unit <- x[["unit"]] %||% x[["Unit"]] %||% x[["attr_units"]]
    if (is.null(unit) && source == "sdg" && "attributes" %in% names(x)) {
      attrs <- .sdg_nested_frame(x, "attributes")
      index <- match("units", tolower(names(attrs)))
      if (!is.na(index)) unit <- attrs[[index]]
    }
    label <- .dsi_cite_value(label)
    unit <- .dsi_cite_value(unit)
  }
  fields <- meta$cleaning$fields
  if (is.na(unit) && is.data.frame(fields)) {
    unit <- .dsi_cite_value(fields$constant[fields$column %in% c("unit", "attr_units")])
  }
  scope <- .dsi_cite_scope(query)
  core <- c(indicator = code, backend = backend, retrieved_at = retrieved,
            endpoint = endpoint, scope = scope)
  missing <- names(core)[is.na(core)]
  check <- meta$freshness
  row <- tibble::tibble(
    source = source, provider = provider, dataset = dataset, indicator = code, label = label,
    unit = unit, backend = backend, retrieved_at = retrieved, endpoint = endpoint, scope = scope,
    release = .dsi_cite_value(origin[["source_release"]]),
    status = if (length(missing)) "incomplete" else "complete",
    missing_fields = .dsi_cite_value(missing), current_rows = nrow(x), processing = state,
    delivery = .dsi_cite_value(meta$delivery$mode), refresh = .dsi_cite_value(meta$refresh$status),
    acquisition_status = .dsi_cite_value(meta$result$status),
    verification = .dsi_cite_value(check$status), checked_at = .dsi_timestamp_utc(check$checked_at),
    reference = .dsi_cite_value(check$reference$edition),
    reference_url = .dsi_cite_url(check$reference$url, reference = TRUE)
  )
  list(key = digest::digest(list(source, query, origin, row), algo = "sha256"), row = row)
}

.dsi_cite_text <- function(row) {
  field <- function(value, prefix = "") {
    if (!is.na(value)) paste0(prefix, value)
  }
  parts <- c(row$provider, row$dataset, field(row$label), field(row$indicator, "Code "),
    field(row$unit, "Unit "), field(row$backend, "Backend "), field(row$release, "Release "),
    field(row$scope, "Original selection "), field(row$retrieved_at, "Retrieved "),
    field(row$endpoint), field(row$missing_fields, "Missing citation fields "),
    if (identical(row$acquisition_status, "empty")) "The query returned no records",
    if (identical(row$delivery, "fallback")) "Cached result after a failed refresh",
    if (row$processing %in% c("derived", "subset", "row count changed")) {
      paste0("Current data (", row$processing, "), ", row$current_rows, " rows")
    },
    field(row$verification, "Verification status "), field(row$checked_at, "Checked "),
    field(row$reference, "Comparison reference "),
    field(row$reference_url))
  text <- paste(parts, collapse = ". ")
  if (endsWith(text, ".")) text else paste0(text, ".")
}
