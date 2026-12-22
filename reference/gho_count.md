# Count Observations for a GHO Indicator Filter

Sends a `$top=0&$count=true` request to the WHO GHO OData API, which
returns the matching row count without transferring any observations.
Useful for sizing a download before issuing it.

## Usage

``` r
gho_count(
  indicator,
  spatial_type = NULL,
  area = NULL,
  ...,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  dim1 = NULL,
  dim2 = NULL,
  dim3 = NULL,
  dimensions = NULL,
  backend = NULL
)
```

## Arguments

- indicator:

  Character scalar. The indicator code (e.g. `"NCDMORT3070"`). Use
  [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md)
  to find codes.

- spatial_type:

  Character. Spatial dimension to filter on: one of `"country"`,
  `"region"`, `"global"`, or `NULL` (all levels, the default).

- area:

  Character vector of country or region codes (e.g. `c("FRA", "DEU")`).
  Default `NULL` returns all areas.

- ...:

  Older positional arguments retain their original meaning. Use named
  arguments such as `year = 2024` for exact years.

- year:

  Exact calendar year or numeric vector of integer years, for example
  `2024` or `c(2015, 2020, 2024)`. Only the specified years are
  selected. Order and duplicates do not matter. Use either `year` or the
  inclusive bounds `year_from` and `year_to`. Single years and
  consecutive sets use the equivalent range in query records and caches.

- year_from:

  Numeric. Start year filter (inclusive). Default `NULL`.

- year_to:

  Numeric. End year filter (inclusive). Default `NULL`.

- dim1, dim2, dim3:

  Character vector of values to keep for the `Dim1` / `Dim2` / `Dim3`
  breakdown columns, filtered server-side (e.g. `dim1 = "SEX_BTSX"` for
  both-sexes rows only, or `dim1 = c("SEX_MLE", "SEX_FMLE")`). The
  meaning of each dimension varies by indicator (`Dim1` is sex for one
  indicator, an age group for another); use
  [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)
  to discover the values available for a given indicator. Rows where the
  dimension is empty (`null`) are excluded by the filter. Default `NULL`
  (no filtering). On xMart wide tables, positions follow named
  dimensions in the source table schema (sex, age, then alphabetical).
  These positions can differ from the legacy API. Prefer `dimensions`.
  Canonical sex codes and the `AGEGROUP_` namespace remain supported in
  positional filters. Named filters use the provider's exact native
  codes.

- dimensions:

  Optional named list of exact xMart dimension fields and values, e.g.
  `list(DIM_SEX = 'TOTAL')`. Requires xMart; automatic selection never
  translates these filters to legacy.

- backend:

  Character scalar. `"auto"`, `"xmart"` or `"legacy"`. Default `NULL`
  uses the `DSIR.who_backend` option, or `"auto"` when that option is
  unset. An explicit argument overrides the option for this call without
  changing it. The experimental `"release"` backend is available
  explicitly in
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  and
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
  only.

## Value

An integer scalar — the number of observations the server would return
for the same filter via
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md).
Returns `NA_integer_` (with a warning) if the request fails. With
automatic backend selection, the console shows the count and actual
backend. Use
[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md)
for the query record.

## See also

[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
[`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md),
[`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md).

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
# How many rows would gho_data() pull for France?
gho_count("WHOSIS_000001", area = "FRA")

# Compare coverage across regions
gho_count("NCDMORT3070", spatial_type = "country")
gho_count("NCDMORT3070", spatial_type = "region")
}
```
