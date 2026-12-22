# Inspect a GHO Code Across Directories

Compare provider names and optional country coverage without combining
estimates. Each directory is queried separately through
[`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md).

## Usage

``` r
gho_info(
  indicator,
  area = NULL,
  ...,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  coverage = !is.null(area) || !is.null(year_from) || !is.null(year_to) || !is.null(year),
  details = FALSE
)
```

## Arguments

- indicator:

  One exact, case-sensitive GHO code.

- area, year_from, year_to:

  Country selection and inclusive years as in
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md).
  Supplying a filter requests coverage by default.

- ...:

  Older positional arguments retain their original meaning. Use named
  arguments such as `year = 2024` for exact years.

- year:

  Exact calendar year or numeric vector of integer years, for example
  `2024` or `c(2015, 2020, 2024)`. Only the specified years are
  selected. Order and duplicates do not matter. Use either `year` or the
  inclusive bounds `year_from` and `year_to`. Single years and
  consecutive sets use the equivalent range in query records and caches.

- coverage:

  Request
  [`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md)
  for listed providers. Without filters the default only checks the
  directories.

- details:

  If true, retrieve the selected observations to inspect actual
  dimension values, units, response types and the latest usable year.
  Also request the provider-wide timestamp via
  [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md).
  With no filters this can download large global series.

## Value

A tibble with one row per backend, listing status, catalog origin,
country and year coverage, and a reusable download call. `latest_year`
includes rows with missing estimates. `latest_usable` excludes missing
values and recognized response-status text. List columns contain
dimensions, units and update diagnostics when requested. Missing
coverage means unknown or unchecked. Directory metadata are available
through
[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md).
Matching codes may use different definitions.

## See also

[`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md),
[`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)

## Examples

``` r
# Compare bundled directory entries before checking live coverage.
gho_catalog[gho_catalog$IndicatorCode == "MH_6", c("backend", "IndicatorName")]
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
gho_info("MH_6")
gho_info("SDGSUICIDE", area = c("PHL", "VNM"),
         year_from = 2019, year_to = 2020, details = TRUE)
}
```
