#' Save Global Health Observations as an Auditable Data Snapshot
#'
#' Wraps an already retrieved GHO, GHE or SDG table with its identity, query context
#' and creation time. It makes no network requests and never fills, rounds,
#' aggregates or otherwise changes observations.
#'
#' @param data A data frame returned by [gho_data()] with `clean = FALSE`, or by
#'   `gho_clean(..., keep_dimensions = TRUE, keep_metadata = TRUE)`.
#'   The default 15-column GHO output has insufficient identity context.
#'   For GHE use [ghe_data()]. For SDG use [sdg_data()] with `clean = FALSE`.
#'   Each snapshot contains one indicator or GHE cause from one backend.
#' @param file Optional local RDS path. Parent directories are created as
#'   needed. With `NULL`, return an in-memory snapshot without writing a file.
#' @param source Optional source identifier, one of `"gho"`, `"ghe"` or
#'   `"sdg"`. It must agree with the observation layout and recorded origin.
#' @param indicator Optional indicator or GHE cause code, normally read from the data.
#'   Supply it for an explicitly declared, empty selection.
#' @param backend Optional backend identifier: `"legacy"`, `"xmart"` or `"release"` for
#'   GHO, `"xmart"` for GHE and `"unsdg"` for SDG. Session options are
#'   never used to guess an imported table's origin.
#' @param scope Optional, non-empty named list describing the complete query
#'   and any local filtering, for example
#'   `list(area = "PHL", year_from = 2020, year_to = NULL)`. Names and sets of
#'   values are canonicalized for comparison. With `NULL`, use the recorded
#'   request identity and selection from a complete DSIR retrieval whose
#'   recorded observation count still matches `data`. After local subsetting, supply
#'   an explicit scope; do not infer query limits from observed coverage.
#' @param key Optional additional semantic identity columns. Required source
#'   identity and dimension columns are always included. This argument can
#'   resolve a genuinely additional dimension, not hide duplicate observations.
#' @param value_fields Optional fields classified as values. Defaults to
#'   numeric value, bounds and the original display value, when present.
#'   The primary numeric field is always required.
#' @param overwrite Logical. Replace an existing file? Default `FALSE`.
#'
#' @details
#' The result is an ordinary R list, classed `dsir_data_snapshot`, with
#' `schema_version = 1L`, `created_at` (UTC POSIXct), `source`, `backend`,
#' `indicator`, `layout`, `origin`, `scope`, `provenance`, `retrieved_at`,
#' `source_timestamp_fields`, `key`, `value_fields`, `primary_value`,
#' `context_fields` and the complete, unmodified `data` frame. Read a saved
#' snapshot with [readRDS()]. This is distinct from [snapshot()], which caches
#' an expression and returns its value without this comparison contract.
#'
#' Default identity includes indicator, geographical type/code, temporal
#' type/value, all positional dimension type/code pairs and every named
#' `DIM_*` (or cleaned `dim_*`) column. Available detailed time coordinates,
#' unit and measure family also participate. A legacy data-source dimension
#' is identity; xMart's free-text source provenance is metadata. Row numbers,
#' service record IDs and modification timestamps are not matching keys.
#' Duplicate keys, untyped active dimensions and missing core identifiers
#' are errors. An inactive dimension may have both type and code missing.
#'
#' Programme releases require the original acquisition record. The programme
#' and series identify the source across editions. The requested and actual
#' releases are retained in the acquisition record and excluded from the
#' automatically recorded selection so editions can be compared.
#'
#' GHE identity includes country, year, sex, age, cause and measure, with the
#' unit required. SDG identity includes indicator, series, M49 area, native
#' period and all named dimensions. SDG dimensions and attributes are
#' exposed as `dim_*` and `attr_*` columns for comparison. The original
#' display value and derived numeric value (`value_num`) are compared separately.
#' The original SDG table in the snapshot keeps its nested columns intact.
#' If a source returns an empty table without its observation schema, the
#' query alone cannot establish keys and the snapshot is rejected.
#' The observation code must agree with the recorded query, including when
#' a local scope is supplied. Comparison checks this agreement again on read.
#' A cached extract retains any recorded delivery and freshness information.
#' After a failed refresh, use a new file to archive a fallback extract.
#'
#' Four different times must remain separate:
#' * Source modification time: a provider-reported field, if supplied.
#'   `Date` / `updated` is preserved verbatim. Its presence does not establish
#'   an authoritative observation revision time; xMart system commits can
#'   reflect processing.
#' * Retrieval time: the original DSIR acquisition record
#'   (recorded in UTC by the clients), or `NA` when unavailable.
#' * Snapshot creation time: when this wrapper was made, explicitly UTC.
#' * Latest observation year: a property of the data, never an update time.
#'
#' Only information present in the supplied frame and declared arguments is
#' recorded. No credentials, environment variables, session options or HTTP
#' request objects are collected. Credential-like field names, authenticated
#' URLs and unsupported objects are rejected. Callers remain responsible for
#' checking their own free-text observations and metadata before saving.
#'
#' A declared scope is an auditable caller assertion, not proof of completeness.
#' Local edits that preserve the original row count cannot be detected from
#' provenance alone. Always declare a new scope after changing selection.
#' Snapshots record what DSIR returned; fields already discarded upstream or
#' by a cleaner cannot be recovered. No content hash is used: comparison
#' operates on keys and values rather than R serialization bytes.
#'
#' @return The snapshot, invisibly when written to `file` and visibly otherwise.
#' @seealso [compare_snapshots()], [snapshot()], [gho_data()],
#'   [gho_last_updated()].
#' @export
#'
#' @examples
#' x <- data.frame(
#'   IndicatorCode = "EXAMPLE", SpatialDimType = "COUNTRY",
#'   SpatialDim = "PHL", TimeDimType = "YEAR", TimeDim = 2020L,
#'   Dim1Type = "SEX", Dim1 = "SEX_BTSX",
#'   Dim2Type = NA_character_, Dim2 = NA_character_,
#'   Dim3Type = NA_character_, Dim3 = NA_character_, NumericValue = 10
#' )
#' old <- data_snapshot(x, backend = "legacy",
#'                      scope = list(area = "PHL", year_from = 2020))
#' x$NumericValue <- 12
#' new <- data_snapshot(x, backend = "legacy",
#'                      scope = list(area = "PHL", year_from = 2020))
#' compare_snapshots(old, new)$modified
#'
#' \dontrun{
#' old_data <- gho_data("WHS4_100", clean = FALSE)
#' data_snapshot(old_data, file = "snapshots/gho_old.rds")
#'
#' # Later, repeat exactly the same query using the same backend.
#' new_data <- gho_data("WHS4_100", clean = FALSE)
#' data_snapshot(new_data, file = "snapshots/gho_new.rds")
#' result <- compare_snapshots("snapshots/gho_old.rds",
#'                             "snapshots/gho_new.rds")
#' result$summary
#' result$modified
#' }
data_snapshot <- function(data, file = NULL, source = NULL, indicator = NULL,
                          backend = NULL, scope = NULL, key = NULL,
                          value_fields = NULL, overwrite = FALSE) {
  if (inherits(data, "dsir_data")) {
    metadata <- dsir_metadata(data)
    if (metadata$processing$semantics == "needs_review") {
      cli::cli_abort("DSIR metadata needs review after field changes; snapshot the original observations instead.")
    }
    if (is.null(scope) && metadata$processing$row_scope != "input") {
      cli::cli_abort("Supply an explicit {.arg scope} for a row-selected DSIR object.")
    }
    data <- .dsi_data_plain(data)
    if (length(metadata$provenance$retrieval)) {
      attr(data, "who_provenance") <- metadata$provenance$retrieval
    }
    if (!is.null(metadata$sources) || !is.null(metadata$cleaning)) {
      fields <- intersect(c("schema_version", .dsi_acquisition_fields), names(metadata))
      acquisition <- metadata[fields]
      acquisition$layout <- if (is.null(metadata$cleaning)) "retrieval" else "cleaning"
      fields <- c("schema_version", "layout", setdiff(fields, "schema_version"))
      attr(data, "dsir_metadata") <- acquisition[fields]
    }
  }
  .dsi_check_flag(overwrite, "overwrite")
  if (!is.null(file)) {
    .dsi_snapshot_scalar(file, "file")
    if (dir.exists(file)) cli::cli_abort("{.arg file} is a directory.")
    if (file.exists(file) && !overwrite) {
      cli::cli_abort("Snapshot file already exists; choose another path or set {.code overwrite = TRUE}.")
    }
  }
  .dsi_snapshot_frame(data)
  layout <- .dsi_snapshot_layout(data)
  source <- .dsi_snapshot_identity(source,
    c(sub("_.*$", "", layout), data[["source"]][layout != "sdg_raw"],
      attr(data, "dsir_metadata", exact = TRUE)$source), "source")
  provenance <- attr(data, "who_provenance", exact = TRUE)
  if (is.null(provenance)) provenance <- list()
  if (!is.list(provenance) || is.data.frame(provenance)) {
    cli::cli_abort("The recorded {.code who_provenance} must be a list.")
  }
  if (!is.null(provenance$retrieved) &&
      (!is.character(provenance$retrieved) || length(provenance$retrieved) != 1L)) {
    cli::cli_abort("Recorded retrieval time must be a single character string or missing.")
  }
  for (field in intersect(c("base_url", "table", "query_url", "filter"), names(provenance))) {
    .dsi_snapshot_scalar(provenance[[field]], field)
  }
  acquisition <- attr(data, "dsir_metadata", exact = TRUE)
  if (isFALSE(acquisition$result$complete) ||
      any(acquisition$result$status %in% c("failed", "invalid", "incomplete", "partial"))) {
    cli::cli_abort("The retrieval is marked incomplete; do not snapshot a failed download.")
  }
  if (!is.null(file) && file.exists(file) && .dsi_snapshot_blocked(acquisition)) {
    cli::cli_abort("A failed refresh cannot replace an existing snapshot. Use a new file to archive a fallback.")
  }
  provider <- intersect(c("Provider", "provider"), names(data))
  if (length(provider) && is.null(backend) &&
      any(vapply(data[provider], function(x) any(is.na(x) | !nzchar(trimws(as.character(x)))), logical(1)))) {
    cli::cli_abort("Missing recorded backend codes; supply an explicit {.arg backend} only if all rows have that origin.")
  }
  backends <- .dsi_snapshot_backends(source)
  backend_values <- c(unlist(data[provider], use.names = FALSE),
    provenance$backend, acquisition$sources$backend)
  backend <- .dsi_snapshot_identity(backend, backend_values, "backend",
    if (length(backends) == 1L) backends)
  if (!backend %in% backends) cli::cli_abort("Unsupported snapshot source or backend.")
  comparison <- .dsi_snapshot_view(data, layout)
  recorded_code <- if (source == "ghe") acquisition$query$cause else acquisition$query$indicator
  indicator <- .dsi_snapshot_identity(indicator,
    comparison[[.dsi_snapshot_code_field(layout)]], "indicator",
    if ((source != "gho" || backend == "release") && !nrow(comparison) &&
        length(recorded_code) == 1L) as.character(recorded_code))
  .dsi_snapshot_check_query(indicator, source, backend, acquisition, provenance, data)
  definition <- .dsi_snapshot_definition(comparison, layout, backend, key, value_fields)
  .dsi_snapshot_check_keys(comparison, definition$key, layout, backend)
  if (!is.null(provenance$complete) && !isTRUE(provenance$complete)) {
    cli::cli_abort("The retrieval is marked incomplete; do not snapshot a failed download.")
  }
  if (is.null(scope) && (source != "gho" || backend == "release")) {
    if (!identical(acquisition$kind, "observations") || !isTRUE(acquisition$result$complete) ||
        !isTRUE(acquisition$result$rows == nrow(data)) || !length(acquisition$query)) {
      cli::cli_abort("Query scope cannot be verified; supply the explicit query and local filters in {.arg scope}.")
    }
    query <- acquisition$query
    if (backend == "release") query[c("release", "release_id")] <- NULL
    if (source == "sdg") {
      query[c("area", "page_size", "local_filters")] <- NULL
      if (!is.null(query$area_codes)) query$area_codes <- as.integer(query$area_codes)
    }
    scope <- list(kind = "recorded", query = .dsi_snapshot_scope(query))
  } else if (is.null(scope)) {
    if (!isTRUE(provenance$complete) || !identical(as.numeric(provenance$rows), as.numeric(nrow(data)))) {
      cli::cli_abort(c("Query scope cannot be verified from this data frame.",
        "i" = "Supply {.arg scope} with the full query and local filters. A recorded row count must match the supplied frame."))
    }
    query <- if (backend == "legacy") {
      if (is.null(provenance$query_url)) cli::cli_abort("Recorded legacy scope lacks a query URL; supply {.arg scope}.")
      # Requesting an OData row count does not change the observation scope.
      list(query_url = sub("[?&][$]count=true$", "", provenance$query_url))
    } else {
      if (is.null(provenance$table) || is.null(provenance$filter)) {
        cli::cli_abort("Recorded xMart scope lacks its table/filter; supply {.arg scope}.")
      }
      list(table = provenance$table, filter = provenance$filter)
    }
    scope <- list(kind = "recorded", query = .dsi_snapshot_scope(query))
  } else {
    scope <- list(kind = "declared", query = .dsi_snapshot_scope(scope))
  }
  origin <- provenance[intersect(c("base_url", "table"), names(provenance))]
  if ((source != "gho" || backend == "release") && length(acquisition$sources$endpoint)) {
    if (backend == "release") {
      # File names and URLs can change with the edition.
      origin <- acquisition$release[c("programme", "series")]
    } else {
      origin$endpoint <- sort(unique(acquisition$sources$endpoint))
    }
    provenance$retrieved <- .dsi_snapshot_identity(NULL,
      acquisition$sources$retrieved_at, "retrieved_at", NA_character_)
    provenance$acquisition <- acquisition
  }
  if (length(origin)) origin <- origin[order(names(origin))]
  created_at <- Sys.time()
  attr(created_at, "tzone") <- "UTC"
  out <- c(list(schema_version = 1L, created_at = created_at, source = source,
    backend = backend, indicator = indicator, layout = layout, origin = origin,
    scope = scope, provenance = provenance,
    retrieved_at = if (is.null(provenance$retrieved)) NA_character_ else provenance$retrieved,
    source_timestamp_fields = intersect(c("Date", "updated", "Sys_CommitDateUtc"), names(data))),
    definition, list(data = data))
  class(out) <- "dsir_data_snapshot"
  if (is.null(file)) return(out)
  .dsi_snapshot_write(out, file, overwrite)
  invisible(out)
}

.dsi_snapshot_check_query <- function(indicator, source, backend, acquisition, provenance, data = NULL) {
  if (backend == "release") {
    .dsi_check_release_record(acquisition, data)
    if ((!is.null(provenance$release_id) && !identical(provenance$release_id, acquisition$release$release_id)) ||
        (!is.null(provenance$source) && !identical(provenance$source, acquisition$release$url))) {
      cli::cli_abort("Recorded release provenance conflicts with the acquisition.")
    }
  }
  query <- acquisition$query
  code <- if (source == "ghe") query$cause else query$indicator
  if (length(code) && (!indicator %in% as.character(code) ||
      (source == "gho" && length(unique(code)) != 1L))) {
    cli::cli_abort("The observation indicator or cause does not match the recorded query.")
  }
  # Version 1 legacy extracts may only carry a query URL.
  if (source == "gho" && backend == "legacy" && !is.null(provenance$query_url)) {
    path <- sub("[?#].*$", "", provenance$query_url)
    if (grepl("^https://ghoapi[.]azureedge[.]net/api/[^/]+$", path) &&
        !identical(utils::URLdecode(basename(path)), unname(indicator))) {
      cli::cli_abort("The observation indicator does not match the recorded query URL.")
    }
  }
  invisible(NULL)
}


.dsi_snapshot_scalar <- function(x, name) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    cli::cli_abort("{.arg {name}} must be a single non-empty string.")
  }
  invisible(x)
}


.dsi_snapshot_identity <- function(supplied, recorded, name, default = NULL) {
  recorded <- unique(as.character(recorded[!is.na(recorded)]))
  recorded <- recorded[nzchar(trimws(recorded))]
  if (length(recorded) > 1L) cli::cli_abort("A snapshot must contain one {.arg {name}}.")
  if (!is.null(supplied)) {
    .dsi_snapshot_scalar(supplied, name)
    if (length(recorded) && supplied != recorded) {
      cli::cli_abort("Declared {.arg {name}} disagrees with the recorded data.")
    }
    return(supplied)
  }
  if (length(recorded)) return(recorded)
  if (!is.null(default)) return(default)
  cli::cli_abort("No recorded {.arg {name}} is available; supply it explicitly.")
}


.dsi_snapshot_safe <- function(x, depth = 0L) {
  if (depth > 20L || !(is.null(x) || is.atomic(x) || is.list(x)) ||
      inherits(x, c("httr2_request", "httr2_response", "connection"))) {
    cli::cli_abort("Snapshots cannot contain environments, request objects or other unsupported objects.")
  }
  sensitive <- "(^|[_.-])(api[_.-]?key|access[_.-]?token|refresh[_.-]?token|token|password|secret|credential[s]?|authorization|cookie)([_.-]|$)"
  if (!is.null(names(x)) && any(grepl(sensitive, names(x), ignore.case = TRUE))) {
    cli::cli_abort("Credential-like field names are not allowed in snapshots; remove sensitive fields before saving.")
  }
  if (is.character(x)) {
    pattern <- paste0("https?://[^[:space:]/]+@|",
      "[?&](api[_-]?key|access[_-]?token|token|password|secret|authorization)=|",
      "(^|[[:space:]])Bearer[[:space:]]+[A-Za-z0-9+/_.=-]{8,}")
    if (any(grepl(pattern, x[!is.na(x)], ignore.case = TRUE)) ||
        .dsi_snapshot_basic_auth(x[!is.na(x)])) {
      cli::cli_abort("Credential-like content or an authenticated URL was found; remove it before saving.")
    }
  }
  if (is.list(x)) for (item in x) .dsi_snapshot_safe(item, depth + 1L)
  attrs <- attributes(x)
  if (length(attrs)) {
    if (any(grepl(sensitive, names(attrs), ignore.case = TRUE))) {
      cli::cli_abort("Credential-like attributes are not allowed in snapshots.")
    }
    for (item in attrs) .dsi_snapshot_safe(item, depth + 1L)
  }
  invisible(NULL)
}


.dsi_snapshot_basic_auth <- function(x) {
  # Ordinary health labels contain phrases such as "basic sanitation".
  # A Basic credential must instead decode to a printable user:password pair.
  x <- x[grepl("Basic", x, ignore.case = TRUE)]
  if (!length(x)) return(FALSE)
  tokens <- unlist(regmatches(x, gregexpr(
    "(^|[[:space:]])Basic[[:space:]]+[A-Za-z0-9+/]+={0,2}",
    x, ignore.case = TRUE)), use.names = FALSE)
  if (!length(tokens)) return(FALSE)
  alphabet <- strsplit("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", "", fixed = TRUE)[[1L]]
  any(vapply(tokens, function(token) {
    token <- sub("^[[:space:]]*Basic[[:space:]]+", "", token, ignore.case = TRUE)
    valid <- grepl("^([A-Za-z0-9+/]{4})*([A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$", token)
    if (!valid || nchar(token) < 4L) return(FALSE)
    padding <- nchar(token) - nchar(sub("=+$", "", token))
    chars <- strsplit(gsub("=", "A", token, fixed = TRUE), "", fixed = TRUE)[[1L]]
    values <- matrix(match(chars, alphabet) - 1L, nrow = 4L)
    bytes <- as.vector(rbind(
      bitwOr(bitwShiftL(values[1L, ], 2L), bitwShiftR(values[2L, ], 4L)),
      bitwOr(bitwShiftL(bitwAnd(values[2L, ], 15L), 4L), bitwShiftR(values[3L, ], 2L)),
      bitwOr(bitwShiftL(bitwAnd(values[3L, ], 3L), 6L), values[4L, ])
    ))
    bytes <- bytes[seq_len(length(bytes) - padding)]
    any(bytes == 58L) && all(bytes >= 32L & bytes != 127L)
  }, logical(1)))
}


.dsi_snapshot_frame <- function(data) {
  if (!is.data.frame(data) || !ncol(data) || is.null(names(data)) ||
      anyNA(names(data)) || any(!nzchar(names(data))) || anyDuplicated(names(data))) {
    cli::cli_abort("{.arg data} must be a data frame with unique, non-empty column names and an observation identity schema.")
  }
  .dsi_snapshot_safe(data)
  supported <- vapply(data, function(x) {
    is.data.frame(x) || (is.null(dim(x)) && (is.character(x) || is.logical(x) ||
      (is.numeric(x) && !is.object(x)) || is.factor(x) ||
      inherits(x, "Date") || inherits(x, "POSIXct") || is.list(x)))
  }, logical(1))
  if (any(!supported)) {
    cli::cli_abort("Unsupported snapshot column types: {.val {names(data)[!supported]}}.")
  }
  invisible(NULL)
}


.dsi_snapshot_layout <- function(data) {
  if (all(c("IndicatorCode", "SpatialDim", "TimeDim", "NumericValue") %in% names(data))) return("gho_raw")
  if (all(c("indicator", "series", "geoAreaCode", "timePeriodStart", "value") %in% names(data))) return("sdg_raw")
  if (all(c("iso3", "year", "sex", "age", "cause_code", "measure", "value") %in% names(data))) return("ghe_raw")
  if (all(c("source", "id", "location", "year", "value_num") %in% names(data))) return("gho_clean")
  cli::cli_abort("Supply GHO observations with identity fields, or raw observations from {.fn sdg_data} or {.fn ghe_data}.")
}

.dsi_snapshot_backends <- function(source) {
  switch(source, gho = c("legacy", "xmart", "release"), ghe = "xmart", sdg = "unsdg", character())
}

.dsi_snapshot_code_field <- function(layout) {
  switch(layout, gho_raw = "IndicatorCode", gho_clean = "id",
    ghe_raw = "cause_code", sdg_raw = "indicator")
}

.dsi_snapshot_view <- function(data, layout) {
  if (layout != "sdg_raw") return(data)
  if (!all(c("dimensions", "attributes") %in% names(data))) {
    cli::cli_abort("Keep the raw SDG dimensions and attributes columns for observation identity.")
  }
  dims <- .sdg_dimensions_frame(data)
  attrs <- .sdg_nested_frame(data, "attributes")
  names(dims) <- .sdg_field_names(names(dims), "dim_")
  names(attrs) <- .sdg_field_names(names(attrs), "attr_")
  view <- data[, setdiff(names(data), c("dimensions", "attributes")), drop = FALSE]
  if (any(c("value_num", names(dims), names(attrs)) %in% names(view))) {
    cli::cli_abort("Raw SDG columns conflict with normalized comparison fields.")
  }
  view$indicator <- vapply(as.list(view$indicator), function(code) {
    if (length(code) != 1L) cli::cli_abort("Select one recorded SDG indicator code per observation.")
    as.character(code)
  }, character(1))
  code <- as.character(view$geoAreaCode)
  if (anyNA(code) || any(!grepl("^[0-9]{1,3}$", code))) {
    cli::cli_abort("SDG observation identity requires a UN M49 area code.")
  }
  view$geoAreaCode <- sprintf("%03d", as.integer(code))
  view$value_num <- suppressWarnings(as.numeric(view$value))
  tibble::as_tibble(c(as.list(view), as.list(dims), as.list(attrs)))
}

.dsi_snapshot_core <- function(layout) {
  switch(layout,
    gho_raw = c("IndicatorCode", "SpatialDimType", "SpatialDim", "TimeDimType", "TimeDim"),
    gho_clean = c("id", "spatial_type", "location", "time_type", "year"),
    ghe_raw = c("iso3", "year", "sex", "age", "cause_code", "measure", "unit"),
    sdg_raw = c("indicator", "series", "geoAreaCode", "timePeriodStart"))
}

.dsi_snapshot_columns <- function(x, available, name) {
  if (!is.character(x) || !length(x) || anyNA(x) || any(!nzchar(x)) ||
      anyDuplicated(x) || !all(x %in% available)) {
    cli::cli_abort("{.arg {name}} must name unique columns present in the data.")
  }
  x
}


.dsi_snapshot_definition <- function(data, layout, backend, key = NULL, value_fields = NULL) {
  if (layout %in% c("sdg_raw", "ghe_raw")) {
    required <- .dsi_snapshot_core(layout)
    fields <- if (layout == "sdg_raw") c("value_num", "lowerBound", "upperBound", "value") else
      c("value", "low", "high")
    context <- if (layout == "sdg_raw") c("attr_units", "attr_unit_mult", "attr_unit_multiplier") else
      "unit"
    context <- intersect(context, names(data))
    missing <- setdiff(required, names(data))
    if (length(missing)) cli::cli_abort("Missing source observation identity columns: {.val {missing}}.")
    extra <- if (layout == "sdg_raw") sort(grep("^dim_", names(data), value = TRUE)) else character()
    return(.dsi_snapshot_fields(data, c(required, extra, context), fields, context,
      key, value_fields))
  }
  raw <- layout == "gho_raw"
  required <- if (raw) {
    c("IndicatorCode", "SpatialDimType", "SpatialDim", "TimeDimType", "TimeDim",
      paste0("Dim", rep(1:3, each = 2L), rep(c("Type", ""), 3L)))
  } else {
    c("id", "spatial_type", "location", "time_type", "year",
      paste0("dim", rep(1:3, each = 2L), rep(c("_type", ""), 3L)))
  }
  # Annual country releases do not require unused positional dimensions.
  if (backend == "release" && raw && !any(grepl("^Dim[1-3](Type)?$", names(data)))) {
    required <- .dsi_snapshot_core(layout)
  }
  missing <- setdiff(required, names(data))
  if (length(missing)) {
    cli::cli_abort(c("Missing GHO identity columns: {.val {missing}}.",
      "i" = "Prefer raw {.fn gho_data} output, or use {.code gho_clean(..., keep_dimensions = TRUE, keep_metadata = TRUE)}."))
  }
  extra <- if (raw) grep("^DIM_|^Dim[0-9]+(Type)?$", names(data), value = TRUE) else
    grep("^dim_|^dim[0-9]+(_type)?$", names(data), value = TRUE)
  time <- if (raw) c("TimeDimensionValue", "TimeDimensionBegin", "TimeDimensionEnd", "SpatialDimTypeOriginal") else
    c("time_detail", "time_start", "time_end", "spatial_type_source", "series")
  context <- intersect(if (raw) c("Unit", "MeasureField") else c("unit", "measure_field"), names(data))
  source_dim <- if (backend == "legacy") {
    intersect(if (raw) c("DataSourceDimType", "DataSourceDim") else c("data_source_type", "data_source"), names(data))
  } else character()
  fields <- if (raw) c("NumericValue", "Low", "High", "Value") else c("value_num", "low", "high", "value")
  .dsi_snapshot_fields(data, c(required, sort(extra), intersect(time, names(data)),
    context, source_dim), fields, context, key, value_fields)
}

.dsi_snapshot_fields <- function(data, required, fields, context, key, value_fields) {
  if (!is.null(key)) key <- .dsi_snapshot_columns(key, names(data), "key")
  non_identity <- c("Id", "observation_id", "Date", "updated", "Sys_CommitDateUtc",
    "NumericValue", "Low", "High", "Value", "value_num", "low", "high", "value", fields)
  if (any(key %in% non_identity)) {
    cli::cli_abort("Record IDs, update timestamps and value columns cannot be observation keys.")
  }
  key <- unique(c(required, key))
  if (any(vapply(data[key], is.list, logical(1)))) cli::cli_abort("Observation keys must use scalar columns, not list-columns.")
  primary <- fields[[1L]]
  if (!(is.numeric(data[[primary]]) && !is.object(data[[primary]])) &&
      !(is.logical(data[[primary]]) && all(is.na(data[[primary]])))) {
    cli::cli_abort("The primary value column {.val {primary}} must be numeric (or entirely missing).")
  }
  if (is.null(value_fields)) value_fields <- intersect(fields, names(data))
  value_fields <- .dsi_snapshot_columns(value_fields, names(data), "value_fields")
  if (!primary %in% value_fields || any(value_fields %in% key)) {
    cli::cli_abort("{.arg value_fields} must include the primary numeric value and must not overlap the observation key.")
  }
  reserved <- c("old_value", "new_value", "absolute_change", "relative_change",
                "value_changed", "metadata_changed", "change_type", "changed_fields", "old", "new")
  if (any(key %in% reserved)) cli::cli_abort("Key columns conflict with comparison output names.")
  list(key = key, value_fields = value_fields, primary_value = primary, context_fields = context)
}


.dsi_snapshot_key_frame <- function(data, key) {
  out <- lapply(data[key], function(x) {
    if (inherits(x, "POSIXct") || (is.numeric(x) && !is.object(x))) {
      # Round-trip precision prevents distinct numeric keys being rounded
      # together by default character/date-time formatting.
      # Positive and negative zero have the same observation identity.
      value <- sprintf("%.17g", as.numeric(x) + 0)
      value[is.na(x)] <- NA_character_
      return(value)
    }
    as.character(x)
  })
  tibble::as_tibble(out)
}


.dsi_snapshot_check_keys <- function(data, key, layout, backend) {
  raw <- layout == "gho_raw"
  core <- .dsi_snapshot_core(layout)
  keys <- .dsi_snapshot_key_frame(data, key)
  for (field in core) {
    if (any(is.na(keys[[field]]) | !nzchar(trimws(keys[[field]])))) {
      cli::cli_abort("Missing core observation identity in {.val {field}}.")
    }
  }
  period <- switch(layout, sdg_raw = "timePeriodStart", ghe_raw = "year")
  if (length(period)) {
    time <- suppressWarnings(as.numeric(as.character(data[[period]])))
    if (any(!is.finite(time)) || (layout == "ghe_raw" && any(time != trunc(time)))) {
      cli::cli_abort("Invalid native observation period in {.val {period}}.")
    }
  }
  pair_types <- switch(layout,
    gho_raw = grep("^Dim[0-9]+Type$|^DIM_[0-9]+_CODE$", names(data), value = TRUE),
    gho_clean = grep("^dim[0-9]+_type$|^dim_[0-9]+_code$", names(data), value = TRUE),
    character())
  if (backend == "legacy") pair_types <- c(pair_types,
    intersect(if (raw) "DataSourceDimType" else "data_source_type", names(data)))
  for (field in pair_types) {
    value <- if (raw) sub("Type$", "", field) else sub("_type$", "", field)
    if (grepl(if (raw) "^DIM_[0-9]+_CODE$" else "^dim_[0-9]+_code$", field)) {
      value <- sub(if (raw) "^DIM_" else "^dim_", if (raw) "DIM_MEMBER_" else "dim_member_", field)
      if (!value %in% names(data)) value <- sub(if (raw) "DIM_MEMBER_" else "dim_member_", if (raw) "DIM_MEMBER" else "dim_member", value, fixed = TRUE)
    }
    if (!value %in% names(data)) cli::cli_abort("Dimension {.val {field}} lacks its matching code column.")
    type_missing <- is.na(keys[[field]]) | !nzchar(trimws(keys[[field]]))
    code_missing <- is.na(keys[[value]]) | !nzchar(trimws(keys[[value]]))
    if (any(xor(type_missing, code_missing))) {
      cli::cli_abort("Dimension {.val {field}} has a missing type or code; observation identity is ambiguous.")
    }
  }
  measure <- intersect(if (raw) "MeasureField" else "measure_field", key)
  if (length(measure) && any(is.na(keys[[measure]]) | !nzchar(keys[[measure]]))) {
    cli::cli_abort("A missing measure family prevents safe matching; retain an unambiguous measure identifier.")
  }
  duplicate <- which(vctrs::vec_duplicate_detect(keys))
  if (length(duplicate)) {
    cli::cli_abort(c("Duplicate observation key at rows {.val {utils::head(duplicate, 6L)}}.",
      "i" = "Inspect dimensions and query completeness. Use {.arg key} only to add a genuine semantic dimension; do not use row numbers or record IDs to force uniqueness."))
  }
  invisible(keys)
}


.dsi_snapshot_scope <- function(scope) {
  .dsi_snapshot_safe(scope)
  normalize <- function(x) {
    if (is.null(x)) return(NULL)
    if (is.list(x)) {
      if (!length(x) || is.null(names(x)) || anyNA(names(x)) ||
          any(!nzchar(names(x))) || anyDuplicated(names(x))) {
        cli::cli_abort("{.arg scope} and nested lists must have unique, non-empty names.")
      }
      return(lapply(x[order(names(x))], normalize))
    }
    if (is.object(x) || !(is.character(x) || is.numeric(x) || is.logical(x)) ||
        !length(x) || anyNA(x) || (is.numeric(x) && any(!is.finite(x)))) {
      cli::cli_abort("Scope values must be non-missing code sets, numbers, logicals or NULL.")
    }
    if (is.character(x) && any(!nzchar(trimws(x)))) cli::cli_abort("Scope codes must not be empty.")
    if (is.numeric(x)) x <- as.numeric(x)
    sort(unique(unname(x)), method = "radix")
  }
  if (!is.list(scope) || is.data.frame(scope)) cli::cli_abort("{.arg scope} must be a non-empty named list.")
  normalize(scope)
}


.dsi_snapshot_read <- function(x, name) {
  if (is.character(x)) {
    .dsi_snapshot_scalar(x, name)
    if (!file.exists(x) || dir.exists(x)) cli::cli_abort("Snapshot file does not exist: {.file {x}}.")
    x <- readRDS(x)
  }
  required <- c("schema_version", "created_at", "source", "backend", "indicator",
    "layout", "origin", "scope", "provenance", "retrieved_at", "source_timestamp_fields",
    "key", "value_fields", "primary_value", "context_fields", "data")
  if (!inherits(x, "dsir_data_snapshot") || !is.list(x) ||
      !all(required %in% names(x)) || anyDuplicated(names(x)) ||
      !identical(x$schema_version, 1L)) {
    cli::cli_abort("{.arg {name}} must be a schema-version 1 snapshot made by {.fn data_snapshot}.")
  }
  if (!inherits(x$created_at, "POSIXct") || length(x$created_at) != 1L ||
      is.na(x$created_at) || !identical(attr(x$created_at, "tzone"), "UTC")) {
    cli::cli_abort("Snapshot creation time must be a non-missing UTC POSIXct value.")
  }
  .dsi_snapshot_safe(x)
  .dsi_snapshot_frame(x$data)
  if (!identical(x$layout, .dsi_snapshot_layout(x$data))) cli::cli_abort("Snapshot layout does not match its data.")
  for (field in c("source", "backend", "indicator")) .dsi_snapshot_scalar(x[[field]], field)
  if (!x$backend %in% .dsi_snapshot_backends(x$source)) cli::cli_abort("Unsupported snapshot source or backend.")
  acquisition <- attr(x$data, "dsir_metadata", exact = TRUE)
  .dsi_snapshot_identity(x$source,
    c(sub("_.*$", "", x$layout), x$data[["source"]][x$layout != "sdg_raw"], acquisition$source), "source")
  comparison <- .dsi_snapshot_view(x$data, x$layout)
  .dsi_snapshot_identity(x$indicator, comparison[[.dsi_snapshot_code_field(x$layout)]], "indicator")
  .dsi_snapshot_check_query(x$indicator, x$source, x$backend, acquisition, x$provenance, x$data)
  if (x$backend == "release" &&
      (!identical(x$origin, acquisition$release[c("programme", "series")]) ||
       !identical(x$provenance$acquisition, acquisition))) {
    cli::cli_abort("Snapshot release provenance does not match its acquisition record.")
  }
  provider <- intersect(c("Provider", "provider"), names(x$data))
  .dsi_snapshot_identity(x$backend, c(unlist(x$data[provider], use.names = FALSE),
    x$provenance$backend, acquisition$sources$backend), "backend")
  definition <- .dsi_snapshot_definition(comparison, x$layout, x$backend, x$key, x$value_fields)
  if (!all(vapply(names(definition), function(field) identical(x[[field]], definition[[field]]), logical(1)))) {
    cli::cli_abort("Snapshot identity specification does not match its data.")
  }
  .dsi_snapshot_check_keys(comparison, x$key, x$layout, x$backend)
  if (!is.list(x$scope) || !identical(names(x$scope), c("kind", "query")) ||
      !is.character(x$scope$kind) || length(x$scope$kind) != 1L ||
      is.na(x$scope$kind) || !x$scope$kind %in% c("recorded", "declared")) {
    cli::cli_abort("Malformed snapshot query scope.")
  }
  x$scope$query <- .dsi_snapshot_scope(x$scope$query)
  x
}
