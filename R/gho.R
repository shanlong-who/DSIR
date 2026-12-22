# Package-level cache for session-scoped data. Currently used to memoise
# the GHO indicator catalog (see .gho_indicator_catalog()).
.dsi_cache <- new.env(parent = emptyenv())


#' List GHO Indicators
#'
#' Fetches the catalog of indicators from the WHO Global Health
#' Observatory (GHO) OData API.
#'
#' @param search Optional character. Search keywords matched against
#'   `IndicatorName` (case-insensitive). All terms must match
#'   (AND semantics). Accepts either:
#'   * a single string, which is split on whitespace into terms
#'     (e.g. `"child mortality"` matches indicators containing both
#'     "child" and "mortality"), or
#'   * a character vector, whose elements are used as terms verbatim
#'     (whitespace inside an element is treated as part of the term).
#'
#'   In dual-directory mode a single string can also be an exact,
#'   case-sensitive indicator code.
#' @param backend Character scalar. Explicitly set `"both"` to search xMart
#'   and legacy together. Otherwise `"auto"`, `"xmart"`, `"legacy"` and the
#'   default `NULL` follow the selection rules in [gho_data()].
#'
#' @return A [tibble][tibble::tibble] with columns `IndicatorCode`,
#'   `IndicatorName` and `Language`. On a legacy request or parsing failure,
#'   searches a bundled catalog snapshot and warns with its collection date.
#'   The `catalog_snapshot` attribute records its `backend`, `source` URL and
#'   `retrieved` UTC time. The xMart backend still returns an empty tibble
#'   with a warning when its service is unreachable.
#'   With `backend = "both"`, a fourth column, `backend`, identifies the
#'   provider. Inspect `dsir_metadata(result)$sources` for each directory's
#'   retrieval status and time, including legacy snapshot use.
#' @details
#' In dual-directory mode a single exact code selects that code. Otherwise
#' all search terms must match one provider name. Matching codes return all
#' corresponding directory entries, ordered by code with xMart first.
#' A shared code can have different names, releases and observation coverage.
#' A failed directory lookup warns and results from the available directory
#' are retained. Use the desired row's backend for subsequent data requests.
#'
#' With `backend = "auto"`, discovery searches the xMart directory only.
#' A keyword search cannot prove that an individual indicator is absent.
#' Use `backend = "legacy"` to inspect legacy-only codes or use the bundled
#' legacy catalog during an outage. Neither an empty xMart search nor an
#' xMart request failure switches the catalog source.
#'
#' Online results are preferred. The bundled legacy catalog is refreshed with
#' package releases and may omit new indicators or contain outdated names and
#' codes. It is used only after a failed or malformed response, not after a
#' successful search with no matches. Fallback searches preserve literal,
#' case-insensitive AND matching on indicator names; abbreviations such as
#' `"SCI"` are not expanded to `"Service Coverage Index"`.
#'
#' The snapshot is not used for xMart or to verify observation availability.
#' Downloading observations still requires a working online service. Snapshot
#' results are not cached as a successful online catalog, so later calls can
#' retry. Rebuild the snapshot using `data-raw/gho_indicators.R` in the source
#' repository before a package release.
#' @seealso [gho_data()], [gho_dimensions()], [gho_catalog] for offline discovery.
#' @export
#'
#' @examples
#' # Search the bundled directory without a connection.
#' head(gho_catalog[grepl("mortality", gho_catalog$IndicatorName,
#'                        ignore.case = TRUE), ])
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # All indicators
#' inds <- gho_indicators()
#'
#' # Search both directories by exact code or by a provider's name
#' gho_indicators("SDGSUICIDE", backend = "both")
#' gho_indicators("MH_6", backend = "both")
#' gho_indicators("crude suicide", backend = "both")
#'
#' # Single keyword
#' gho_indicators("mortality")
#'
#' # Multiple keywords from one string (AND): both terms must appear
#' gho_indicators("child mortality")
#'
#' # Or pass terms as a vector
#' gho_indicators(c("child", "mortality"))
#' @inheritSection dsir_metadata Retrieval metadata
gho_indicators <- function(search = NULL, backend = NULL) {
  if (identical(backend, "both")) return(.gho_both_indicators(search))
  .who_gho("indicators", search = search, backend = backend)
}

.gho_both_indicators <- function(search) {
  .who_codes(search, "search")
  providers <- c("xmart", "legacy")
  catalogs <- lapply(providers, function(provider) {
    .who_gho("indicators", search = NULL, backend = provider)
  })
  sources <- .dsi_source_rows(catalogs)
  parts <- Map(function(catalog, provider) {
    rows <- .dsi_data_plain(catalog)
    rows$backend <- rep(provider, nrow(rows))
    rows
  }, catalogs, providers)
  rows <- vctrs::vec_rbind(!!!parts)
  if (!is.null(search)) {
    codes <- if (length(search) == 1L && search %in% rows$IndicatorCode) {
      search
    } else {
      .who_search(rows, "IndicatorName", search)$IndicatorCode
    }
    rows <- rows[rows$IndicatorCode %in% codes, ]
  }
  rows <- rows[order(rows$IndicatorCode, match(rows$backend, providers), rows$Language), ]
  missing <- sources$backend[sources$retrieval_status == "not_retrieved"]
  if (length(missing)) {
    cli::cli_warn("Could not search the {missing} GHO directory. Its indicator membership is unknown.")
  }
  status <- if (length(missing) == length(providers)) {
    "failed"
  } else if (length(missing)) {
    "partial"
  } else if (nrow(rows)) {
    "success"
  } else {
    "empty"
  }
  .dsi_result(rows, "gho", "indicators", sources = sources, status = status,
              query = list(search = search, requested_backend = "both"))
}




#' Fetch GHO Data
#'
#' Retrieve one indicator from a WHO GHO API or a supported programme
#' release, with optional geography and year filters.
#'
#' @param indicator Character scalar. The indicator code
#'   (e.g. `"NCDMORT3070"`). Use [gho_indicators()] to find codes.
#' @param spatial_type Character. Spatial dimension to filter on:
#'   one of `"country"`, `"region"`, `"global"`, or `NULL` (all
#'   levels, the default).
#' @param area Character vector of country or region codes
#'   (e.g. `c("FRA", "DEU")`). Default `NULL` returns all areas.
#' @param ... Older positional arguments retain their original meaning. Use
#'   named arguments such as `year = 2024` for exact years.
#'
#' @param year Exact calendar year or numeric vector of integer years, for
#'   example `2024` or `c(2015, 2020, 2024)`. Only the specified years
#'   are selected. Order and duplicates do not matter. Use either `year`
#'   or the inclusive bounds `year_from` and `year_to`. Single years and
#'   consecutive sets use the equivalent range in query records and caches.
#' @param year_from Numeric. Start year filter (inclusive).
#'   Default `NULL`.
#' @param year_to Numeric. End year filter (inclusive).
#'   Default `NULL`.
#' @param dim1,dim2,dim3 Character vector of values to keep for the
#'   `Dim1` / `Dim2` / `Dim3` breakdown columns, filtered server-side
#'   (e.g. `dim1 = "SEX_BTSX"` for both-sexes rows only, or
#'   `dim1 = c("SEX_MLE", "SEX_FMLE")`). The meaning of each dimension
#'   varies by indicator (`Dim1` is sex for one indicator, an age
#'   group for another); use [gho_dimensions()] to discover the values
#'   available for a given indicator. Rows where the dimension is
#'   empty (`null`) are excluded by the filter. Default `NULL` (no
#'   filtering). On xMart wide tables, positions follow named dimensions
#'   in the source table schema (sex, age, then alphabetical).
#'   These positions can differ from the legacy API. Prefer `dimensions`.
#'   Canonical sex codes and the `AGEGROUP_` namespace remain supported in
#'   positional filters. Named filters use the provider's exact native codes.
#' @param dimensions Optional named list of exact xMart dimension fields and
#'   values, e.g. `list(DIM_SEX = 'TOTAL')`. Requires xMart; automatic
#'   selection never translates these filters to legacy.
#' @param backend Character scalar. `"auto"`, `"xmart"` or `"legacy"`. Default `NULL`
#'   uses the `DSIR.who_backend` option, or `"auto"` when that option is
#'   unset. An explicit argument overrides the option for this call without
#'   changing it. The experimental `"release"` backend is available explicitly
#'   in [gho_data()] and [gho_download()] only.
#' @param release Required with `backend = "release"`. Use `"gtb-2026"` or
#'   `"gtb-latest"` for TB incidence, `"wuenic-2025"` or `"wuenic-latest"`
#'   for MCV2 and DTP3. Use a fixed edition for checkpoints.
#' @details
#' With the public WHO origin, automatic selection prefers legacy for
#' unstratified country queries for TB incidence (`MDG_0000000020`), MCV2
#' (`MCV2`), DTP3 (`WHS4_100`), infant (`MDG_0000000001`), under-five
#' (`MDG_0000000007`) and neonatal mortality (`WHOSIS_000003`). Specify
#' country level or known member ISO3 codes. This dated choice records
#' `policy_id` and `policy_reason` and does not verify the returned rows.
#' A failed legacy request stays failed. Explicit choices take precedence.
#'
#' Other automatic queries start with xMart. DSIR checks the directory and,
#' for a listed code, requests at most one
#' observation with a row count for the entire indicator, before applying user
#' filters. Only a code absent from a successfully read, non-empty directory
#' or a verified zero-row indicator can trigger legacy fallback. This adds a
#' small availability request to the xMart path. That decision
#' is not cached. An HTTP/transport/parsing failure, unsupported schema/route,
#' or a valid empty filtered result never triggers fallback. Partial xMart
#' coverage is not filled from legacy. Each call uses a single provider.
#' When xMart exposes a publication state, DSIR requests published records
#' only. A warning about missing areas does not establish the reason for a gap.
#'
#' Fallback warns and preserves country/region and year filters. It requires
#' known WHO ISO3 or region codes. M49/native area codes, named dimensions and
#' positional `dim1`-`dim3` filters block automatic fallback because equivalent
#' interpretation cannot be guaranteed. For dimension discovery, only
#' `SpatialDim`, `SpatialDimType`, `TimeDim` and `TimeDimType` allow fallback.
#' Incompatible fallback warns and returns the operation's failed empty/NA
#' result without dropping any filters. Select a provider explicitly to use
#' its own dimension and geography conventions.
#'
#' Explicit `backend = "xmart"` or `"legacy"` fixes the provider and avoids
#' the automatic availability request. `gho_indicators(backend = "auto")`
#' searches the xMart catalog only. GHE always uses xMart.
#' `DSIR.who_base_url` selects another compatible HTTPS xMart origin.
#' Public directory coverage differs from the
#' legacy catalog, and published estimates can differ. Unknown xMart directory
#' codes warn; legacy HTTP 404 responses are checked against its directory
#' before being classified as absent codes. A successful query with no
#' matching observations emits an informational message. Request or parsing
#' failures warn, and do not establish that no data exist.
#' Reference lookups are cached only in memory; no credentials
#' or startup requests are required.
#'
#' @param clean Logical. Return cleaned observations as a `dsir_data` tibble
#'   by default. Use `FALSE` for the original observation columns.
#' @param check_freshness Logical, default `FALSE`. Compare the selected
#'   observations against an official WHO release where supported.
#' @param cache Observation cache mode. `"off"` (default) bypasses disk.
#'   `"prefer"` uses a current exact match or downloads it. `"refresh"`
#'   always attempts a download. `"only"` requires an explicit or configured
#'   fixed backend and makes no network requests, including for labels.
#' @param cache_dir Local directory for trusted DSIR records. Defaults to
#'   `file.path(tools::R_user_dir("DSIR", "cache"), "gho", "v1")`.
#' @param max_age Maximum normal cache age in days since acquisition (default 7).
#' @param on_failure `"fail"` (default) keeps the documented failed result.
#'   `"cache"` permits same-provider recovery on transient failures and
#'   explicitly permits expired offline reads. Requires caching.
#' @param max_stale Absolute maximum age in days for recovery (default 30).
#'   This includes `max_age`. Reading an entry does not extend its life.
#' @section Observation cache:
#' Cache identities include origin, actual backend, code, geography, period
#' and dimensions. Raw DSIR observations are validated before local storage.
#' Cleaning options do not change the identity. With `"auto"`, online
#' selection still precedes lookup. Pin a provider for reliable offline access.
#' A valid empty response replaces earlier observations. Invalid selections,
#' identity or schema failures never trigger automatic recovery. Inspect
#' `dsir_metadata(x)$delivery` and `dsir_metadata(x)$refresh` before use.
#' Only read trusted local files. Use [data_snapshot()] for a permanent copy.
#' @inheritParams gho_clean
#' @return A cleaned [dsir_data][as_dsir_data] table, or the raw observation
#'   tibble with `clean = FALSE`. Empty cleaned results have the same core schema.
#'   The raw `Provider` column records `"legacy"`, `"xmart"` or `"release"`.
#'   Raw output stores the selected backend in `who_provenance`. For cleaned
#'   output, use `dsir_metadata(x)$provenance$retrieval`. Successful downloads
#'   also record the request context and retrieval time.
#'   Automatic queries also record `requested_backend = "auto"` and, when
#'   fallback is attempted, `fallback_reason` (`"directory_not_listed"` or
#'   `"indicator_empty"`). The same selection metadata is attached to automatic
#'   counts, availability, coverage, dimension and timestamp results, including
#'   scalar results. Failed selection records the attempted xMart backend.
#' @section Programme releases:
#' The release backend returns annual country estimates in the GHO column
#' layout. It accepts ISO3 and year filters only. TB includes uncertainty
#' bounds. The WHO/UNICEF estimates use each national target age for MCV2
#' and ages 12 to 23 months for DTP3. Fixed editions require a matching file
#' SHA-256. The UNICEF endpoint changes over time, so an older edition may
#' become unavailable. Save a [data_snapshot()] for reproducibility.
#' A latest request follows the official source at download time. Cache
#' hits retain their original edition. Inspect `dsir_metadata(x)$release`
#' for the edition, series, URL and digest. A release cannot check itself
#' with `check_freshness = TRUE`. Automatic selection never uses this backend.
#' @section Checking freshness:
#' The experimental check supports annual, unstratified country observations of
#' MCV2 (`"MCV2"`) and DTP3 (`"WHS4_100"`) against WHO/UNICEF estimates
#' of national immunization coverage (WUENIC) from UNICEF SDMX, and
#' TB incidence per 100,000 population (`"MDG_0000000020"`). Specify
#' `spatial_type = "country"` or supply ISO3 area codes. DSIR finds the country
#' estimates CSV linked from the [WHO tuberculosis data page](https://www.who.int/teams/global-tuberculosis-programme/data)
#' and compares country and year coverage, estimates and both TB bounds for the
#' requested scope, including all selected historical years. If a year bound
#' is omitted, the check uses the available years on that side. An explicit
#' year range must be covered by the reference for each selected country.
#' A match describes the requested rows and the WHO release found at check time.
#'
#' Results use the requested or automatically selected GHO backend.
#' Checking never switches backends, fills gaps, or compares provider
#' timestamps. A mismatch or an unverifiable check warns and returns the
#' original GHO result. Inspect `dsir_metadata(x)$freshness` for the status
#' (`"verified"`, `"mismatch"`, or `"unverified"`), the reference and any
#' missing, extra, or changed country-year rows. Unsupported indicators or
#' filters and an unavailable official reference are reported as unverified.
#' Offline reads preserve a previous check separately without claiming a
#' current match. A cache hit may contact the official reference when
#' `check_freshness = TRUE` unless `cache = "only"`.
#' @seealso [gho_indicators()], [gho_dimensions()].
#' @export
#'
#' @examples
#' # Find the provider names for a code offline.
#' gho_catalog[gho_catalog$IndicatorCode == "NCDMORT3070",
#'             c("backend", "IndicatorName")]
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # Compare two countries over three years.
#' gho_data("WHOSIS_000001", area = c("FRA", "DEU"),
#'          year_from = 2018, year_to = 2020)
#' gho_data("MCV2", area = "PHL", year = 2024, backend = "xmart")
#' gho_data("MCV2", area = "PHL", year = c(2015, 2020, 2024))
#'
#' # Keep only the both-sexes breakdown, filtered server-side
#' gho_data("NCDMORT3070", area = "PHL", year_from = 2020, year_to = 2021,
#'          dim1 = "SEX_BTSX", backend = "legacy")
#'
#' # Select xMart for one call without changing the session default
#' gho_data("NCDMORT3070", area = "PHL", year_from = 2020, year_to = 2021,
#'          dimensions = list(DIM_SEX = "TOTAL"), backend = "xmart")
#' @examples
#' \dontrun{
#' tb <- gho_data("MDG_0000000020", spatial_type = "country", area = "MNG",
#'                year_from = 2023, backend = "legacy", check_freshness = TRUE)
#' dsir_metadata(tb)$freshness
#' vaccine <- gho_data("MCV2", area = "PHL", backend = "release",
#'                     release = "wuenic-2025")
#' dsir_metadata(vaccine)$release
#' }
#' @inheritSection dsir_metadata Retrieval metadata
gho_data <- function(indicator, spatial_type = NULL, area = NULL, ..., year = NULL, year_from = NULL,
                     year_to = NULL, dim1 = NULL, dim2 = NULL, dim3 = NULL,
                     dimensions = NULL, backend = NULL, clean = TRUE,
                     keep_dimensions = FALSE, keep_metadata = FALSE, check_freshness = FALSE,
                     cache = "off", cache_dir = NULL, max_age = 7,
                     on_failure = "fail", max_stale = 30, release = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  .dsi_check_clean_options(clean, keep_dimensions, keep_metadata)
  .dsi_check_flag(check_freshness, "check_freshness")
  config <- .gho_cache_config(cache, cache_dir, max_age, on_failure, max_stale, backend)
  args <- list(indicator = indicator, spatial_type = spatial_type,
    area = area, year_from = year_from, year_to = year_to, dim1 = dim1,
    dim2 = dim2, dim3 = dim3, dimensions = dimensions)
  args <- .gho_year_args(args, year)
  .gho_release_validate(args, config$backend, release, check_freshness)
  if (config$backend == "release") {
    args$release <- release
    args$spatial_type <- "country"
  }
  if (cache == "off") {
    data <- if (config$backend == "release") .gho_release_fetch(args) else
      do.call(.who_gho, c(list(operation = "data", backend = backend), args))
    if (check_freshness) data <- .dsi_gho_check_freshness(data)
  } else {
    data <- .gho_cache_fetch(args, config, check_freshness)
  }
  if (clean) gho_clean(data, keep_dimensions, keep_metadata) else data
}




#' Check Whether a GHO Indicator Has Data for a Filter
#'
#' Sends a minimal request (`$top=1` with a row count) to the WHO GHO OData
#' API to find out whether any observations exist for the given
#' indicator and filter combination, without downloading the full
#' result set. Useful as a quick precheck before [gho_data()].
#'
#' @inheritParams gho_data
#'
#' @return A logical scalar:
#' * `TRUE` if at least one observation exists for the filter.
#' * `FALSE` if the server returns an empty result.
#' * `NA` if the request fails (network failure, unreachable host,
#'   or the indicator code does not exist and the server returns an
#'   HTTP error). A warning is emitted in the failure case.
#' With automatic backend selection, the console shows a short availability
#' summary. Use [dsir_metadata()] for its query and backend record.
#' @seealso [gho_data()], [gho_count()], [gho_coverage()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # Does WHO have life-expectancy data for France?
#' gho_has_data("WHOSIS_000001", area = "FRA")
#'
#' # Quickly screen a list of indicators before downloading any data
#' inds <- c("WHOSIS_000001", "NCDMORT3070")
#' vapply(inds, gho_has_data, logical(1), area = "FRA")
gho_has_data <- function(indicator, spatial_type = NULL, area = NULL,
                         ..., year = NULL, year_from = NULL, year_to = NULL, dim1 = NULL,
                         dim2 = NULL, dim3 = NULL, dimensions = NULL,
                         backend = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  args <- list(indicator = indicator, spatial_type = spatial_type, area = area,
    year_from = year_from, year_to = year_to, dim1 = dim1, dim2 = dim2,
    dim3 = dim3, dimensions = dimensions, backend = backend)
  do.call(.who_gho, c(list(operation = "has_data"), .gho_year_args(args, year)))
}


#' Count Observations for a GHO Indicator Filter
#'
#' Sends a `$top=0&$count=true` request to the WHO GHO OData API,
#' which returns the matching row count without transferring any
#' observations. Useful for sizing a download before issuing it.
#'
#' @inheritParams gho_data
#'
#' @return An integer scalar — the number of observations the
#'   server would return for the same filter via [gho_data()].
#'   Returns `NA_integer_` (with a warning) if the request fails.
#'   With automatic backend selection, the console shows the count and
#'   actual backend. Use [dsir_metadata()] for the query record.
#' @seealso [gho_data()], [gho_has_data()], [gho_coverage()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # How many rows would gho_data() pull for France?
#' gho_count("WHOSIS_000001", area = "FRA")
#'
#' # Compare coverage across regions
#' gho_count("NCDMORT3070", spatial_type = "country")
#' gho_count("NCDMORT3070", spatial_type = "region")
gho_count <- function(indicator, spatial_type = NULL, area = NULL,
                      ..., year = NULL, year_from = NULL, year_to = NULL, dim1 = NULL,
                      dim2 = NULL, dim3 = NULL, dimensions = NULL,
                      backend = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  args <- list(indicator = indicator, spatial_type = spatial_type, area = area,
    year_from = year_from, year_to = year_to, dim1 = dim1, dim2 = dim2,
    dim3 = dim3, dimensions = dimensions, backend = backend)
  do.call(.who_gho, c(list(operation = "count"), .gho_year_args(args, year)))
}


#' Summarise Per-Location Data Coverage of a GHO Indicator
#'
#' Summarises years and observation counts by location before a full
#' [gho_data()] download. The legacy query selects `SpatialDim` and
#' `TimeDim`. The xMart query also requests row identifiers and, where
#' available, publication status to validate the response.
#'
#' @param indicator Character scalar. The indicator code
#'   (e.g. `"WHOSIS_000001"`).
#' @param spatial_type Character. Spatial dimension to filter on:
#'   one of `"country"`, `"region"`, `"global"`. Defaults to
#'   `"country"` since per-country coverage is the typical use
#'   case. Pass `NULL` for all spatial levels.
#' @param area Character vector of country or region codes
#'   (e.g. `c("FRA", "DEU")`). Default `NULL` returns all areas
#'   for the chosen `spatial_type`.
#' @param year_from Numeric. Start year filter (inclusive).
#'   Default `NULL`.
#' @param year_to Numeric. End year filter (inclusive).
#'   Default `NULL`.
#' @inheritParams gho_data
#'
#' @return A [tibble][tibble::tibble] with one row per location and
#'   columns:
#' * `location` (chr) — the `SpatialDim` value (typically ISO3).
#' * `year_min` (int) — earliest year with data.
#' * `year_max` (int) — latest year with data.
#' * `n_years` (int) — number of distinct known observation years.
#' * `n_obs` (int) — number of observations, including missing estimates.
#'
#'   Sorted by `location`. Empty input or service failure returns
#'   an empty tibble with the same five columns.
#' @section Coverage status:
#' Printing reports the acquisition status. Inspect `dsir_metadata(x)$result`:
#' `success` and `empty` have `complete = TRUE`. Only a complete query can
#' establish absence within its filters. A failed request (`failed`) or an
#' incomplete or unverifiable download (`incomplete`) has `complete = FALSE`
#' and returns zero summary rows. Missing estimates still count as observations.
#' @seealso [gho_data()], [gho_has_data()], [gho_count()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # Inspect coverage for three countries before downloading the series.
#' gho_coverage("WHOSIS_000001", area = c("FRA", "DEU", "JPN"),
#'              year_from = 2018, year_to = 2020)
gho_coverage <- function(indicator, spatial_type = "country", area = NULL,
                         ..., year = NULL, year_from = NULL, year_to = NULL, dim1 = NULL,
                         dim2 = NULL, dim3 = NULL, dimensions = NULL,
                         backend = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  args <- list(indicator = indicator, spatial_type = spatial_type, area = area,
    year_from = year_from, year_to = year_to, dim1 = dim1, dim2 = dim2,
    dim3 = dim3, dimensions = dimensions, backend = backend)
  do.call(.who_gho, c(list(operation = "coverage"), .gho_year_args(args, year)))
}


#' List Dimensions of a GHO Indicator
#'
#' Returns the unique values of a given dimension across all
#' observations of a GHO indicator. Useful for discovering which
#' ages, sexes, regions, or other breakdowns are available before
#' calling [gho_data()].
#'
#' @param indicator Character scalar. The indicator code
#'   (e.g. `"NCDMORT3070"`).
#' @param dimension Character. Name of the dimension column in the
#'   indicator data. Common values include `"SpatialDim"`,
#'   `"SpatialDimType"`, `"TimeDim"`, `"Dim1"`, `"Dim2"`, and
#'   `"Dim3"`. Case-sensitive (it is sent to the server as an OData
#'   `$select` field name). xMart also accepts exact named fields such as
#'   `"DIM_SEX"` or `"DIM_AGE"`. Default `"SpatialDimType"`.
#' @inheritParams gho_data
#'
#' @details
#' Only the requested column is downloaded (via the OData `$select`
#' query option), so this is a lightweight metadata query even for
#' indicators with hundreds of thousands of observations. A
#' `dimension` that is not a column of the GHO data table (e.g. a
#' misspelling) makes the server reject the request; the failure
#' surfaces as a warning and an empty character vector.
#'
#' @return A character vector of unique, sorted dimension values,
#'   or an empty character vector when the service is unreachable
#'   or the dimension is missing. The console display shows the codes
#'   and their selection. Use [dsir_metadata()] for the full retrieval
#'   record or `as.character()` for the codes alone.
#' @seealso [gho_data()], [gho_indicators()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' gho_dimensions("NCDMORT3070")
#' gho_dimensions("NCDMORT3070", dimension = "Dim1")
#' @inheritSection dsir_metadata Retrieval metadata
gho_dimensions <- function(indicator, dimension = "SpatialDimType", backend = NULL) {
  .who_gho("dimensions", indicator = indicator, dimension = dimension, backend = backend)
}

#' @export
print.dsir_gho_query <- function(x, ...) {
  metadata <- attr(x, "dsir_metadata", exact = TRUE)
  query <- metadata$query
  title <- switch(metadata$kind,
    dimensions = paste("dimension", query$dimension),
    count = "count",
    has_data = "availability"
  )
  cat("GHO ", title, " for ", query$indicator, " (", query$actual_backend, ")\n", sep = "")
  if (length(query$area)) {
    cat(ngettext(length(query$area), "Area", "Areas"), " ",
      paste(utils::head(query$area, 5L), collapse = ", "),
      if (length(query$area) > 5L) ", ...", "\n", sep = "")
  }
  if (metadata$kind == "dimensions") {
    if (length(x)) print(as.character(x), ...) else cat("No dimension values returned.\n")
  } else if (is.na(x)) {
    cat("Could not verify the result.\n")
  } else if (metadata$kind == "count") {
    count <- as.integer(x)
    cat(paste(format(count, big.mark = ","), ngettext(count, "observation", "observations")),
      "\n", sep = "")
  } else {
    cat(if (x) "Observations available.\n" else "No matching observations.\n")
  }
  invisible(x)
}

#' @export
Ops.dsir_gho_query <- function(e1, e2) {
  if (inherits(e1, "dsir_gho_query")) e1 <- as.vector(e1)
  if (!missing(e2) && inherits(e2, "dsir_gho_query")) e2 <- as.vector(e2)
  NextMethod()
}

#' @export
Math.dsir_gho_query <- function(x, ...) {
  x <- as.vector(x)
  NextMethod()
}

#' @noRd
.gho_indicator_catalog <- function(backend = NULL) {
  config <- .who_config(backend)
  key <- paste(config$backend, config$base, sep = '|')
  if (!identical(.dsi_cache$gho_catalog_key, key)) {
    .dsi_cache$gho_indicator_catalog <- NULL
    .dsi_cache$gho_catalog_key <- key
  }
  if (is.null(.dsi_cache$gho_indicator_catalog)) {
    catalog <- gho_indicators(backend = config$backend)
    # Empty results and bundled snapshots must not prevent a later online
    # retry. Cache only a successful, non-empty live catalog.
    if (nrow(catalog) == 0L || !is.null(attr(catalog, "catalog_snapshot"))) return(catalog)
    .dsi_cache$gho_indicator_catalog <- catalog
  }
  .dsi_cache$gho_indicator_catalog
}


#' @noRd
.gho_resolve_location_name <- function(location) {
  if (length(location) == 0L) return(character(0))

  # WHO regional and aggregate codes. Hardcoded because they are stable
  # and not part of who_countries (which lists Member States only).
  region_names <- c(
    AFR    = "Africa",
    AMR    = "Americas",
    SEAR   = "South-East Asia",
    EUR    = "Europe",
    EMR    = "Eastern Mediterranean",
    WPR    = "Western Pacific",
    GLOBAL = "Global"
  )

  out <- rep(NA_character_, length(location))

  iso3_match <- match(location, DSIR::who_areas$iso3)
  has_iso3 <- !is.na(iso3_match)
  out[has_iso3] <- DSIR::who_areas$name_short[iso3_match[has_iso3]]

  region_match <- match(location, names(region_names))
  has_region <- !is.na(region_match)
  out[has_region] <- region_names[region_match[has_region]]

  out
}


#' @noRd
.gho_resolve_indicator_name <- function(codes, backend = NULL) {
  if (all(is.na(codes))) return(.fill_na(length(codes), "chr"))

  catalog <- .gho_indicator_catalog(backend)

  if (nrow(catalog) == 0L) return(.fill_na(length(codes), "chr"))

  catalog$IndicatorName[match(codes, catalog$IndicatorCode)]
}


#' @noRd
.gho_indicator_names <- function(df) {
  if ('IndicatorName' %in% names(df)) return(.dsi_pick_chr(df, 'IndicatorName'))
  delivery <- attr(df, "dsir_metadata", exact = TRUE)$delivery
  if (!is.null(delivery$label)) return(rep(delivery$label, nrow(df)))
  codes <- .dsi_pick_chr(df, 'IndicatorCode')
  out <- rep(NA_character_, nrow(df))
  if (all(is.na(codes))) return(out)
  provider <- .gho_provider(df)
  # Older/imported observations without origin metadata use the session
  # default for label lookup only. Their reported provider remains unknown.
  if (anyNA(provider)) provider[is.na(provider)] <- .who_config()$backend
  for (backend in unique(provider)) {
    if (backend == "release") next
    keep <- provider == backend
    out[keep] <- .gho_resolve_indicator_name(codes[keep], backend)
  }
  out
}


#' Tidy a GHO Data Frame
#'
#' Selects, renames, and type-casts the most useful columns from a GHO
#' observation table returned by [gho_data()], producing a compact
#' tibble in the **unified DSIR cleaned-indicator schema** — the same
#' schema produced by [sdg_clean()], so the two outputs can be combined
#' directly with [bind_indicators()].
#'
#' The mapping (GHO source → unified column) is:
#' * `IndicatorCode` → `id`
#' * `IndicatorCode` resolved against the GHO indicator catalog →
#'   `indicator` (the human-readable name; cached at session level
#'   after the first call)
#' * `SpatialDim`    → `location` and `iso3` for entries in [who_areas].
#'   Aggregates retain `iso3 = NA`.
#' * `TimeDim`       → `year` (integer)
#' * `Value`         → `value` (character; raw)
#' * `NumericValue`  → `value_num` (numeric)
#' * `Low`, `High`   → `low`, `high` (numeric)
#' * `Dim1`, `Dim2`, `Dim3` → `dim1`, `dim2`, `dim3` (character)
#'
#' The `series` column is always `NA` for GHO output (it is an SDG-only
#' concept; GHE uses it for measure codes). The `location_name` column is populated by looking up
#' `location` (an ISO3 code or a WHO region code) against the
#' [who_areas] dataset and a set of WHO regional names;
#' other locations use a published `SpatialName` when available, otherwise
#' they remain `NA`.
#'
#' Source columns absent from `df` (e.g. `Low` / `High` for indicators
#' without confidence intervals) are filled with typed `NA`, so the
#' default output always has the same 15 columns with the same column types.
#' Cleaning warns when omitted dimensions would make distinct observations
#' share a key or an integer year cannot represent the source period.
#'
#' xMart supplies indicator labels through its official directory. Legacy
#' observations without an `IndicatorName` use [gho_indicators()] with the
#' backend recorded in their `Provider` column or `who_provenance` attribute,
#' even if the session default has changed since retrieval. Older/imported
#' data without provenance use the session default for this label lookup.
#' For such input, on the first call within an R session,
#' `gho_clean()` fetches the catalog once and caches it for the rest of
#' the session, so the `indicator` column carries the full
#' human-readable indicator name. If the catalog cannot be fetched
#' (e.g. no network), [gho_indicators()] warns and legacy labels use its
#' bundled snapshot without caching it as live data. Codes absent from that
#' snapshot, or unavailable xMart labels, remain `NA`.
#'
#' @param df Raw observations from [gho_data()] with `clean = FALSE`, or an
#'   already cleaned GHO table. Repeated cleaning preserves retained fields.
#'   Request additional fields at download time or clean the raw observations.
#' @param keep_dimensions Logical. Append `dim1_type`, `dim2_type`, and
#'   `dim3_type` from the source's `Dim1Type`, `Dim2Type`, and `Dim3Type`?
#'   Default `FALSE`. Types are kept per row: one indicator can use the
#'   same position for different dimensions. No type is guessed from a
#'   code's spelling, and missing types remain `NA`. xMart output also
#'   retains all named source dimensions as `dim_*` character columns.
#' @param keep_metadata Logical. Retain source context? Default `FALSE`.
#'   With `TRUE`, appends `provider` (`"legacy"`, `"xmart"` or `"release"`) from
#'   recorded provenance. Unknown origins remain `NA`, never the current
#'   session setting. Also appends character columns `observation_id`, `spatial_type`,
#'   `time_type`, `data_source_type`, `data_source`, `updated`,
#'   `parent_location`, `parent_location_name`, `time_detail`, `time_start`,
#'   and `time_end`, copied from the raw API fields. Raw `Comments` are kept
#'   as `footnotes`, a list-column of character vectors. Missing scalar
#'   fields are `NA`; missing list fields are empty character vectors.
#'   This option is independent of `keep_dimensions`. Unit and dimension
#'   labels are not inferred. xMart output also retains `unit`,
#'   `measure_field`, and `spatial_type_source`. Programme releases retain
#'   `unit`, `measure_field` and the acquired `release_id`. All backends preserve
#'   acquisition provenance in the object metadata, including with the default
#'   15-column output. Plain tibble output also keeps `who_provenance`.
#'   Retaining these fields makes no extra
#'   network requests beyond the usual indicator-name lookup.
#'
#' @param output Return a `"dsir_data"` tibble subclass (default) or a plain
#'   `"tibble"`. Both carry acquisition and cleaning metadata as attributes;
#'   inspect them with [dsir_metadata()]. This does not add table columns.
#' @return A [dsir_data][as_dsir_data] tibble, or a plain tibble when requested,
#'   with 15 core columns: `source` (always
#'   `"gho"`), `id`, `indicator`, `location`, `iso3`, `location_name`,
#'   `year`, `value`, `value_num`, `low`, `high`, `series` (`NA`),
#'   `dim1`, `dim2`, `dim3`. Sorted by `location` then `year`.
#'   Empty input returns an empty tibble with the same columns and
#'   types. Optional dimension types and metadata follow the core columns.
#' @seealso [gho_data()], [sdg_clean()], [bind_indicators()].
#' @export
#'
#' @examples
#' # A synthetic record with its own label needs no catalog request.
#' raw <- data.frame(
#'   IndicatorCode = "A", IndicatorName = "Example A", SpatialDim = "PHL",
#'   TimeDim = 2020L, NumericValue = 42, Value = "42", Low = 38, High = 46
#' )
#' gho_clean(raw)[c("iso3", "year", "value_num", "low", "high")]
#' @inheritSection dsir_metadata Retrieval metadata
gho_clean <- function(df, keep_dimensions = FALSE, keep_metadata = FALSE,
                      output = c("dsir_data", "tibble")) {
  output <- match.arg(output)
  if (!is.data.frame(df)) {
    cli::cli_abort("{.arg df} must be a data frame.")
  }
  .dsi_check_flag(keep_dimensions, "keep_dimensions")
  .dsi_check_flag(keep_metadata, "keep_metadata")

  if (.dsi_is_clean_table(df)) {
    return(.dsi_reclean(df, "gho", keep_dimensions, keep_metadata, output))
  }

  n <- nrow(df)
  if (n == 0L) {
    out <- .dsi_empty_clean()
    if (keep_dimensions) out <- .gho_append_dimensions(out, df)
    if (keep_metadata) out <- .gho_append_metadata(out, df)
    return(.dsi_finish_clean(out, df, "gho", output,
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

  location <- pick_chr("SpatialDim")
  iso3     <- ifelse(location %in% DSIR::who_areas$iso3,
                     location, NA_character_)

  out <- tibble::tibble(
    source        = rep("gho", n),
    id            = pick_chr("IndicatorCode"),
    indicator     = .gho_indicator_names(df),
    location      = location,
    iso3          = iso3,
    location_name = .gho_resolve_location_name(location),
    year          = pick_int("TimeDim"),
    value         = pick_chr("Value"),
    value_num     = pick_num("NumericValue"),
    low           = pick_num("Low"),
    high          = pick_num("High"),
    series        = .fill_na(n, "chr"),
    dim1          = pick_chr("Dim1"),
    dim2          = pick_chr("Dim2"),
    dim3          = pick_chr("Dim3")
  )
  if (keep_dimensions) out <- .gho_append_dimensions(out, df)
  if (keep_metadata) out <- .gho_append_metadata(out, df)

  missing_name <- is.na(out$location_name)
  if ('SpatialName' %in% names(df)) out$location_name[missing_name] <- pick_chr('SpatialName')[missing_name]
  .dsi_finish_clean(out, df, "gho", output,
    list(keep_dimensions = keep_dimensions, keep_metadata = keep_metadata))
}
