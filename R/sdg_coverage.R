#' Explore Series Coverage of an SDG Indicator
#'
#' A single SDG indicator (for example `"3.4.1"`, NCD mortality) is
#' typically published as several **series** stratified by sex, age,
#' or cause. Different series may have different country and year
#' coverage. `sdg_coverage()` summarises year range and observation
#' count per `(location, series)` combination, so you can see which
#' series exist for an indicator and how each one is covered before
#' committing to a downstream analysis.
#'
#' Unlike the GHO availability helpers, this function is a
#' series-exploration tool rather than a payload-saving precheck:
#' SDG data is generally complete enough that GHO-style
#' `has_data()` / `count()` helpers add little value, so they are
#' intentionally not provided. The SDG API also offers no
#' payload-reduction option (no `$select` equivalent), so
#' `sdg_coverage()` calls [sdg_data()] internally and aggregates
#' the result client-side.
#'
#' @param indicator Character vector of SDG indicator codes
#'   (e.g. `"3.4.1"`).
#' @param area Character vector of country/area codes. Accepts either
#'   ISO3 codes (e.g. `c("PHL", "FRA")`) — converted automatically via
#'   [who_areas] — or UN M49 numeric codes (e.g. `c("608", "250")`)
#'   as returned by [sdg_areas()]. Do not mix the two formats in a
#'   single call. Default `NULL` returns all areas. Unknown ISO3 codes
#'   are dropped with a warning before the network call.
#' @param year_from Numeric. Start year filter (inclusive).
#'   Default `NULL`.
#' @param year_to Numeric. End year filter (inclusive).
#'   Default `NULL`.
#' @inheritParams sdg_data
#' @param series,dimensions Optional series codes and named dimension
#'   filters, passed to [sdg_data()]. Coverage is calculated after filtering.
#'   Without these filters, `n_obs` counts all strata together, not distinct
#'   years or a single population group.
#'
#' @return A [tibble][tibble::tibble] with one row per
#'   `(location, series)` and columns:
#' * `location` (chr) — area code (`geoAreaCode`).
#' * `series` (chr) — SDG series code.
#' * `year_min` (int) — earliest year with data.
#' * `year_max` (int) — latest year with data.
#' * `n_years` (int) — number of distinct known observation years.
#' * `n_obs` (int) — number of observations.
#'
#'   Sorted by `location` then `series`. Empty input or service
#'   failure returns an empty tibble with the same six columns. Request,
#'   parsing, and incomplete-download warnings from [sdg_data()] are retained.
#' @inheritSection gho_coverage Coverage status
#' @seealso [sdg_data()], [sdg_indicators()], [gho_coverage()].
#' @export
#'
#' @examplesIf interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
#' # Series available for NCD mortality in China and Brazil
#' sdg_coverage("3.4.1", area = c("156", "076"))
#'
#' # Filter to a year range
#' sdg_coverage("3.4.1", area = "156", year_from = 2015)
#'
#' # Inspect coverage for a single calendar year
#' sdg_coverage("3.2.1", area = "PHL", year = 2024)
sdg_coverage <- function(indicator, area = NULL,
                         ..., year = NULL, year_from = NULL, year_to = NULL,
                         series = NULL, dimensions = NULL) {
  if (...length()) return(.dsi_legacy_year_call(sys.function(), match.call(), parent.frame()))
  df <- withCallingHandlers(sdg_data(
    indicator, area = area, year_from = year_from, year_to = year_to,
    series = series, dimensions = dimensions, clean = FALSE, year = year
  ), dsir_empty_sdg = function(w) tryInvokeRestart("muffleWarning"))
  .dsi_coverage(df, "sdg", "unsdg", attr(df, "dsir_metadata")$query,
                "geoAreaCode", "timePeriodStart")
}
