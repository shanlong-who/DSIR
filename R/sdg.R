#' Normalise an SDG `area` argument
#'
#' Detects whether `area` contains ISO3 codes or UN M49 codes and
#' returns M49 in either case. Rejects mixed formats and inputs that
#' are neither ISO3 nor M49. Unknown ISO3 codes are dropped with a
#' warning.
#'
#' @noRd
.resolve_area <- function(area) {
  if (is.null(area)) return(NULL)
  if (!is.character(area)) {
    cli::cli_abort(
      "{.arg area} must be a character vector, not {.cls {class(area)}}."
    )
  }
  if (length(area) == 0L) return(area)

  is_iso3 <- grepl("^[A-Za-z]{3}$", area)
  is_m49  <- grepl("^[0-9]+$", area)

  if (!all(is_iso3 | is_m49)) {
    bad <- area[!is_iso3 & !is_m49]
    cli::cli_abort(c(
      "Invalid {.arg area} value{?s}: {.val {bad}}",
      "i" = "Use ISO3 codes (e.g. {.val PHL}) or UN M49 numeric codes (e.g. {.val 608})."
    ))
  }

  if (any(is_iso3) && any(is_m49)) {
    cli::cli_abort(c(
      "{.arg area} mixes ISO3 and M49 codes.",
      "i" = "Use one format consistently within a single call."
    ))
  }

  if (all(is_m49)) return(area)

  converted <- .dsi_area_m49(area)
  bad <- area[is.na(converted)]
  if (length(bad) > 0L) {
    cli::cli_warn(
      "{length(bad)} ISO3 code{?s} did not match a known area and {?was/were} dropped: {.val {bad}}"
    )
    converted <- converted[!is.na(converted)]
  }
  if (length(converted) == 0L) {
    cli::cli_abort("No valid area codes remain after conversion.")
  }
  converted
}


#' List SDG Goals
#'
#' Fetches the list of Sustainable Development Goals from the UN
#' SDG API.
#'
#' @param include_children Logical. Include targets and indicators
#'   nested under each goal? Default `FALSE`.
#'
#' @return A list (or [tibble][tibble::tibble]) of SDG goals, or
#'   `NULL` when the service is unreachable.
#' @seealso [sdg_targets()], [sdg_indicators()], [sdg_data()].
#' @export
#'
#' @examples
#' # List the goals represented in the bundled indicator catalog.
#' sort(unique(as.integer(sdg_catalog$goal)))
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' sdg_goals()
#' sdg_goals(include_children = TRUE)
#' @inheritSection dsir_metadata Retrieval metadata
sdg_goals <- function(include_children = FALSE) {
  url <- paste0(
    "https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Goal/List",
    "?includechildren=", tolower(as.character(include_children))
  )
  .dsi_result(.sdg_get(url), "sdg", "goals", query = list(include_children = include_children))
}


#' List SDG Targets
#'
#' Fetches the list of SDG targets from the UN SDG API.
#'
#' @param include_children Logical. Include indicators nested under
#'   each target? Default `FALSE`.
#'
#' @return A list (or [tibble][tibble::tibble]) of SDG targets, or
#'   `NULL` when the service is unreachable.
#' @seealso [sdg_goals()], [sdg_indicators()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' sdg_targets()
#' @inheritSection dsir_metadata Retrieval metadata
sdg_targets <- function(include_children = FALSE) {
  url <- paste0(
    "https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Target/List",
    "?includechildren=", tolower(as.character(include_children))
  )
  .dsi_result(.sdg_get(url), "sdg", "targets", query = list(include_children = include_children))
}


#' List SDG Indicators
#'
#' Fetches the list of SDG indicators from the UN SDG API, with
#' optional keyword filtering on the indicator description.
#'
#' @param search Optional character. Search keywords matched against
#'   the `description` column (case-insensitive). All terms must
#'   match (AND semantics). Accepts either:
#'   * a single string, which is split on whitespace into terms
#'     (e.g. `"mortality cancer"` keeps rows whose description
#'     contains both "mortality" and "cancer"), or
#'   * a character vector, whose elements are used as terms verbatim
#'     (so a term may itself contain whitespace, e.g.
#'     `c("mortality rate", "attributed")`).
#'
#'   The filter is applied client-side using
#'   [grepl()] with `fixed = TRUE` because the UN SDG
#'   `/Indicator/List` endpoint is not OData and exposes no
#'   server-side search parameter; the full list is small
#'   (~250 rows) so this is cheap.
#'
#' @return A list (or [tibble][tibble::tibble]) of SDG indicators,
#'   or `NULL` when the service is unreachable. When `search` matches
#'   no rows, an empty tibble with the same columns as the unfiltered
#'   response is returned.
#' @seealso [sdg_targets()], [sdg_data()].
#' @export
#'
#' @examples
#' head(sdg_catalog[sdg_catalog$goal == "3", c("code", "description")])
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # Full list
#' sdg_indicators()
#'
#' # Single keyword
#' sdg_indicators("mortality")
#'
#' # Multi-keyword — AND semantics
#' sdg_indicators("mortality cancer")
#' sdg_indicators(c("maternal", "mortality"))
#' @inheritSection dsir_metadata Retrieval metadata
sdg_indicators <- function(search = NULL) {
  terms <- if (is.null(search)) NULL else .sdg_indicators_parse_terms(search)

  res <- .sdg_get(
    "https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Indicator/List"
  )
  res <- .dsi_result(res, "sdg", "indicators", query = list(search = search))
  if (is.null(terms) || is.null(res)) return(res)
  if (!"description" %in% names(res)) return(.dsi_result(res[integer(0), , drop = FALSE],
    "sdg", "indicators", query = list(search = search), origin = res, status = "invalid"))

  haystack <- tolower(res$description)
  keep <- rep(TRUE, length(haystack))
  for (term in tolower(terms)) {
    keep <- keep & grepl(term, haystack, fixed = TRUE)
  }
  .dsi_result(res[which(keep), , drop = FALSE], "sdg", "indicators", query = list(search = search), origin = res)
}


#' @noRd
.sdg_indicators_parse_terms <- function(search) {
  stopifnot(
    is.character(search),
    length(search) >= 1L,
    !anyNA(search),
    all(nzchar(search))
  )

  terms <- if (length(search) == 1L) {
    strsplit(search, "\\s+")[[1]]
  } else {
    search
  }
  terms <- terms[nzchar(terms)]
  stopifnot(length(terms) >= 1L)
  terms
}


#' List SDG Geographic Areas
#'
#' Fetches the list of geographic areas available from the UN SDG
#' database.
#'
#' @return A [tibble][tibble::tibble] with area codes and names, or
#'   `NULL` when the service is unreachable.
#' @seealso [sdg_data()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' sdg_areas()
#' @inheritSection dsir_metadata Retrieval metadata
sdg_areas <- function() {
  .dsi_result(.sdg_get("https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/GeoArea/List"), "sdg", "areas")
}


#' Fetch SDG Data
#'
#' Retrieves data for one or more SDG indicators from the UN SDG
#' API, with optional filters by area, year, series, and named dimensions.
#'
#' @param indicator Character vector of indicator codes
#'   (e.g. `"1.1.1"`). Use [sdg_indicators()] to find codes.
#'   For a shared series, the cleaned `id` uses the first linked code in
#'   source order that matches the request. See [sdg_clean()] for details.
#' @param area Character vector of country/area codes. Accepts either
#'   ISO3 codes (e.g. `c("PHL", "FRA")`) — converted automatically via
#'   [who_areas] — or UN M49 numeric codes (e.g. `c("608", "250")`)
#'   as returned by [sdg_areas()]. Do not mix the two formats in a
#'   single call. Default `NULL` returns all areas.
#' @param ... Older positional arguments retain their original meaning. Use
#'   named arguments such as `year = 2024` for exact years.
#'
#' @param year_from Numeric. Start year filter (inclusive).
#'   Default `NULL`.
#' @param year_to Numeric. End year filter (inclusive).
#'   Default `NULL`.
#' @param year Exact calendar year or numeric vector of years. Use
#'   `year = c(2015, 2024)` for just those two years. Supply either
#'   `year` or the bounds `year_from` and/or `year_to`. Filtering uses
#'   `timePeriodStart` after pagination checks. If the column is absent,
#'   an explicit `year` selection warns and returns no rows.
#' @param page_size Integer. Number of records per page.
#'   Default `1000`, maximum `10000`.
#' @param series Optional character vector of series codes to keep.
#'   Default `NULL` keeps all series. Applied client-side after all pages
#'   have been retrieved.
#' @param dimensions Optional named list of character vectors, using the
#'   exact names and codes in the returned `dimensions` column, for example
#'   `list(Sex = "BOTHSEX", Quantile = "_T")`. Values within a dimension
#'   are OR-ed; different dimensions are AND-ed. Matching is case-sensitive.
#'   Missing dimension values do not match. An absent requested dimension
#'   warns and returns no rows. Default `NULL` keeps all strata. Like year
#'   and series filters, these filters run client-side and do not reduce
#'   the number of downloaded pages.
#'
#' @param clean Logical. Return cleaned observations as a `dsir_data` tibble
#'   by default. Use `FALSE` for the original observation columns.
#' @inheritParams sdg_clean
#' @return A cleaned [dsir_data][as_dsir_data] table, or the original
#'   observation tibble with `clean = FALSE`. Empty cleaned results have
#'   the same core schema. The raw `dimensions` and `attributes` columns retain
#'   the API's named breakdowns and attributes (usually packed data-frame
#'   columns). Inspect `unique(df$dimensions)` to discover observed strata.
#'   Use `sdg_clean(df, keep_dimensions = TRUE)` to retain named dimensions
#'   as flat columns when cleaning. If reported page numbers, page counts,
#'   or total row counts are inconsistent, warns and returns no rows. Counts
#'   are checked before local filters. Counts omitted by the API cannot be
#'   verified; a response without `totalPages` is treated as one page.
#' @seealso [sdg_indicators()], [sdg_areas()], [sdg_clean()],
#'   [sdg_dimensions()], [iso3_to_m49()].
#' @export
#'
#' @examples
#' # Look up a code and its linked series before requesting observations.
#' sdg_catalog[sdg_catalog$code == "3.2.1", c("description", "series")]
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # One indicator, one country — the typical entry point
#' sdg_data("1.1.1", area = "PHL", year_from = 2018, year_to = 2022)
#'
#' # Keep two observation years from the same series
#' sdg_data("3.2.1", area = "PHL", series = "SH_DYN_MORT",
#'          year = c(2015, 2024), keep_dimensions = TRUE)
#'
#' # Specific area and year range (M49 code)
#' sdg_data("3.2.1", area = "156", year_from = 2015, year_to = 2023)
#'
#' # ISO3 codes work directly — DSIR's regional vectors can be passed in
#' sdg_data("3.4.1", area = c("PHL", "FRA", "JPN"),
#'          year_from = 2019, year_to = 2020)
#' @inheritSection dsir_metadata Retrieval metadata
sdg_data <- function(indicator, area = NULL,
                     ..., year = NULL, year_from = NULL, year_to = NULL,
                     page_size = 1000L, series = NULL, dimensions = NULL,
                     clean = TRUE, keep_dimensions = FALSE, keep_metadata = FALSE) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  exact <- !is.null(year)
  years <- .dsi_year_selection(year, year_from, year_to)
  year <- years[["year"]]
  year_from <- years$year_from
  year_to <- years$year_to
  .dsi_check_clean_options(clean, keep_dimensions, keep_metadata)
  stopifnot(is.character(indicator), length(indicator) >= 1L)
  .sdg_validate_filters(series, dimensions)
  requested_area <- area
  area <- .resolve_area(area)

  # The SDG API expects multi-value parameters as repeated keys
  # (`indicator=3.4.1&indicator=3.4.2`) rather than comma-separated.
  # A comma-separated value is silently dropped and the filter is
  # ignored, returning all rows for the indicator.
  parts <- c(
    paste0("indicator=", indicator),
    paste0("pageSize=", page_size)
  )
  if (!is.null(area))      parts <- c(parts, paste0("areaCode=", area))

  # Year filtering is applied client-side,
  # not as `timePeriodStart` / `timePeriodEnd` server-side parameters.
  # The UN SDG API returns HTTP 500 and stalls (~30x slower) when
  # those parameters are sent for some indicator/area combinations.

  base_url <- "https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Indicator/Data"
  url <- paste0(base_url, "?", paste(parts, collapse = "&"))

  out <- .sdg_collect_pages(url, indicator)
  origin <- out
  query <- list(indicator = indicator, area = requested_area, area_codes = area,
    year_from = year_from, year_to = year_to, series = series,
    dimensions = dimensions, page_size = page_size,
    local_filters = c("year", "series", "dimensions"))
  if (!is.null(year)) query$year <- year
  finish <- function(data, status = NULL) {
    data <- .dsi_result(data, "sdg", "observations", query = query, origin = origin,
      backend = "unsdg", endpoint = base_url, status = status)
    if (clean) sdg_clean(data, keep_dimensions, keep_metadata) else data
  }
  if (nrow(out) == 0L) return(finish(out))
  status <- NULL

  # Client-side year filter — workaround for UN SDG API bug where
  # timePeriodStart / timePeriodEnd cause HTTP 500 server-side.
  if (!is.null(year) || !is.null(year_from) || !is.null(year_to)) {
    if (!"timePeriodStart" %in% names(out)) {
      # Preserve the original diagnostic rows for range-only calls.
      cli::cli_warn(c(
        "Cannot apply year filter: {.field timePeriodStart} column missing.",
        "i" = if (exact) "Returning no rows." else "Returning unfiltered data."
      ))
      if (exact) return(finish(out[0L, , drop = FALSE], status = "invalid"))
      status <- "invalid"
    } else {
      yr <- suppressWarnings(if (exact) as.numeric(out$timePeriodStart) else as.integer(out$timePeriodStart))
      keep <- is.finite(yr) & yr == trunc(yr)
      if (!is.null(year))      keep <- keep & yr %in% year
      if (!is.null(year_from)) keep <- keep & yr >= as.integer(year_from)
      if (!is.null(year_to))   keep <- keep & yr <= as.integer(year_to)
      out <- out[keep, , drop = FALSE]
    }
  }

  if ((!is.null(series) && !"series" %in% names(out)) ||
      (length(dimensions) && !all(names(dimensions) %in% names(.sdg_dimensions_frame(out))))) status <- "invalid"
  finish(.sdg_filter_observations(out, series, dimensions), status = status)
}


#' @noRd
.sdg_resolve_location_name <- function(iso3, raw_geo_area_name) {
  if (length(iso3) == 0L) return(character(0))

  out <- rep(NA_character_, length(iso3))

  iso3_match <- match(iso3, DSIR::who_areas$iso3)
  has_iso3 <- !is.na(iso3_match)
  out[has_iso3] <- DSIR::who_areas$name_short[iso3_match[has_iso3]]

  if (!is.null(raw_geo_area_name)) {
    still_na <- is.na(out)
    out[still_na] <- as.character(raw_geo_area_name[still_na])
  }

  out
}


#' Tidy an SDG Data Frame
#'
#' Selects, renames, and type-casts the most useful columns from an
#' SDG observation table returned by [sdg_data()], producing a compact
#' tibble in the **unified DSIR cleaned-indicator schema** — the same
#' schema produced by [gho_clean()], so the two outputs can be combined
#' directly with [bind_indicators()].
#'
#' The mapping (SDG source → unified column) is:
#' * `indicator` (linked codes) → `id` (e.g. `"3.4.1"`)
#' * `seriesDescription`                  → `indicator` (human-readable
#'   label; `NA` if the API response does not include it)
#' * `geoAreaCode`                        → `location` (UN M49 numeric,
#'   as character) and `iso3` via [who_areas]. Aggregates retain `iso3 = NA`.
#' * `location_name` is resolved by looking up `iso3` against
#'   [who_areas] (so a recognized location has the same
#'   `location_name` here and in [gho_clean()] output), with a
#'   fallback to the SDG API's raw `geoAreaName` for non-Member-State
#'   rows (e.g. regional / world aggregates)
#' * `timePeriodStart`                    → `year` (integer)
#' * `value`                              → `value` (character; raw)
#'   and `value_num` (numeric; `NA` for non-numeric entries like
#'   `"<0.1"` or aggregate notes)
#' * `lowerBound`, `upperBound`           → `low`, `high` (numeric)
#' * `series`                             → `series`
#'
#' For a series linked to several indicators, `id` is the first code in
#' source order that matches the recorded [sdg_data()] request. If there
#' is no recorded request or no match, the first linked code is used.
#' Observations are never duplicated to represent additional links. Set
#' `keep_metadata = TRUE` to retain every link in `indicator_codes`.
#'
#' Three columns are always present but never populated for SDG
#' output: `dim1`, `dim2`, `dim3` (GHO-only positions). SDG uses named
#' dimensions, potentially more than three, with no general mapping to
#' those positions. Set `keep_dimensions = TRUE` to retain all observed
#' SDG dimensions as additional columns. The default compact output omits
#' them, so filter to the required strata before using it for analysis.
#'
#' @param df Raw observations from [sdg_data()] with `clean = FALSE`, or an
#'   already cleaned SDG table. Repeated cleaning preserves retained fields.
#'   Request additional fields at download time or clean the raw observations.
#' @param keep_dimensions Logical. Append the named SDG dimensions as
#'   character columns? Default `FALSE` preserves the 15-column format.
#'   With `TRUE`, names are converted to snake_case and prefixed with
#'   `dim_`, e.g. `Age` becomes `dim_age`, `Reporting Type` becomes
#'   `dim_reporting_type`, and `Type_of_household` becomes
#'   `dim_type_of_household`. Codes are kept unchanged; absent values
#'   remain `NA`. Conflicting names after conversion cause an error.
#'   No dimensions, total-population codes, or GHO component codes are
#'   inferred. Use [sdg_dimensions()] to look up official codes and labels.
#' @param keep_metadata Logical. Retain observation attributes and source
#'   context? Default `FALSE`. With `TRUE`, all returned attributes become
#'   character columns prefixed with `attr_` (e.g. `attr_units`,
#'   `attr_nature`). Also appends `data_source`, `time_detail`,
#'   `time_coverage`, `base_period`, `value_type`, and `geo_info_url` as
#'   character columns. `footnotes`, `indicator_codes`, `goal_codes`, and
#'   `target_codes` are list-columns of character vectors, preserving all
#'   entries rather than just the first. Missing scalar fields are `NA`;
#'   missing list fields are empty character vectors. This option is
#'   independent of `keep_dimensions` and makes no extra network requests.
#'
#' @inheritParams gho_clean
#' @return A [dsir_data][as_dsir_data] tibble, or a plain tibble when requested,
#'   with 15 core columns: `source` (always
#'   `"sdg"`), `id`, `indicator`, `location`, `iso3`, `location_name`,
#'   `year`, `value`, `value_num`, `low`, `high`, `series`, `dim1`
#'   (`NA`), `dim2` (`NA`), `dim3` (`NA`). Sorted by `location` then
#'   `year`. Empty input returns an empty tibble with the same columns
#'   and types. With `keep_dimensions = TRUE`, available named dimensions
#'   follow the core columns, including on zero-row subsets of raw data.
#'   With `keep_metadata = TRUE`, source context follows those columns.
#' @seealso [sdg_data()], [gho_clean()], [bind_indicators()],
#'   [sdg_dimensions()], [m49_to_iso3()].
#' @export
#'
#' @examples
#' # Synthetic SDG records use M49 area codes and text values.
#' raw <- data.frame(
#'   indicator = "B", seriesDescription = "Example B", geoAreaCode = "156",
#'   timePeriodStart = 2019:2020, value = c("17.4", "16.8")
#' )
#' sdg_clean(raw)[c("location", "iso3", "year", "value_num")]
#' @inheritSection dsir_metadata Retrieval metadata
sdg_clean <- function(df, keep_dimensions = FALSE, keep_metadata = FALSE,
                      output = c("dsir_data", "tibble")) {
  output <- match.arg(output)
  if (!is.data.frame(df)) {
    cli::cli_abort("{.arg df} must be a data frame.")
  }
  .dsi_check_flag(keep_dimensions, "keep_dimensions")
  .dsi_check_flag(keep_metadata, "keep_metadata")

  if (.dsi_is_clean_table(df)) {
    return(.dsi_reclean(df, "sdg", keep_dimensions, keep_metadata, output))
  }

  n <- nrow(df)
  if (n == 0L) {
    out <- .dsi_empty_clean()
    if (keep_dimensions) out <- .sdg_append_dimensions(out, df)
    if (keep_metadata) out <- .sdg_append_metadata(out, df)
    return(.dsi_finish_clean(out, df, "sdg", output,
      list(keep_dimensions = keep_dimensions, keep_metadata = keep_metadata)))
  }

  pick_chr <- function(src) {
    if (src %in% names(df)) as.character(df[[src]]) else .fill_na(n, "chr")
  }
  pick_num <- function(src) {
    if (src %in% names(df)) {
      suppressWarnings(as.numeric(.dsi_factor_labels(df[[src]])))
    } else {
      .fill_na(n, "num")
    }
  }
  pick_int <- function(src) {
    if (src %in% names(df)) {
      suppressWarnings(as.integer(.dsi_factor_labels(df[[src]])))
    } else {
      .fill_na(n, "int")
    }
  }

  location <- pick_chr("geoAreaCode")
  iso3 <- .dsi_area_iso(location)
  value_chr <- pick_chr("value")

  out <- tibble::tibble(
    source        = rep("sdg", n),
    id            = .sdg_indicator_id(df),
    indicator     = pick_chr("seriesDescription"),
    location      = location,
    iso3          = iso3,
    location_name = .sdg_resolve_location_name(
      iso3,
      if ("geoAreaName" %in% names(df)) df[["geoAreaName"]] else NULL
    ),
    year          = pick_int("timePeriodStart"),
    value         = value_chr,
    value_num     = suppressWarnings(as.numeric(value_chr)),
    low           = pick_num("lowerBound"),
    high          = pick_num("upperBound"),
    series        = pick_chr("series"),
    dim1          = .fill_na(n, "chr"),
    dim2          = .fill_na(n, "chr"),
    dim3          = .fill_na(n, "chr")
  )
  if (keep_dimensions) out <- .sdg_append_dimensions(out, df)
  if (keep_metadata) out <- .sdg_append_metadata(out, df)

  .dsi_finish_clean(out, df, "sdg", output,
    list(keep_dimensions = keep_dimensions, keep_metadata = keep_metadata))
}


.sdg_indicator_id <- function(df) {
  codes <- df[["indicator"]]
  if (is.matrix(codes)) codes <- .dsi_pick_list(df, "indicator")
  if (!is.list(codes)) return(.dsi_pick_chr(df, "indicator"))
  requested <- attr(df, "dsir_metadata", exact = TRUE)$query$indicator
  requested <- requested[!is.na(requested) & nzchar(requested)]
  vapply(codes, function(links) {
    if (!length(links)) return(NA_character_)
    links <- as.character(links)
    if (length(links) > 1L && length(requested)) {
      index <- match(TRUE, links %in% requested, nomatch = 1L)
      return(links[[index]])
    }
    links[[1L]]
  }, character(1), USE.NAMES = FALSE)
}


#' @noRd
.sdg_get <- function(url) {
  cli::cli_inform("Fetching: {.url {url}}")

  resp <- tryCatch(
    .dsi_request(url) |>
      httr2::req_perform(),
    error = function(e) {
      # Reference the message via a variable so cli does not glue-interpret
      # any literal braces the error message may carry (see body parse below).
      msg <- conditionMessage(e)
      cli::cli_warn(c(
        "SDG request failed.",
        "i" = "URL: {.url {url}}",
        "x" = "{msg}"
      ))
      NULL
    }
  )
  if (is.null(resp)) return(NULL)

  # Body parse must also fail soft: the UN SDG endpoint occasionally
  # returns a truncated response body (premature EOF), which jsonlite
  # surfaces as a parse error. Without this tryCatch the error would
  # propagate and break R CMD check examples (CRAN-blocking).
  out <- tryCatch(
    httr2::resp_body_json(resp, simplifyVector = TRUE),
    error = function(e) {
      # Reference the message via a variable: a jsonlite parse error
      # carries literal `{`/`}` from the offending JSON, which cli would
      # otherwise try to interpret as glue expressions and re-error.
      msg <- conditionMessage(e)
      cli::cli_warn(c(
        "SDG response could not be parsed as JSON.",
        "i" = "URL: {.url {url}}",
        "x" = "{msg}"
      ))
      NULL
    }
  )
  if (is.null(out)) return(NULL)
  if (is.data.frame(out)) out <- tibble::as_tibble(out)
  releases <- .dsi_sdg_releases(out)
  directory <- !grepl("/Data([?]|$)", url)
  verified_list <- is.data.frame(out) || identical(out, list())
  .dsi_record(out, "sdg", "unsdg", sub("[?].*$", "", url),
    query = list(url = url), retrieved_at = .dsi_timestamp(),
    status = if (directory && !verified_list) "unverified" else if (.dsi_record_count(out)) "success" else "empty",
    complete = if (directory && verified_list) TRUE else NA,
    api_version = "V5", source_release = if (length(releases)) paste(releases, collapse = "; ") else NA_character_)
}
