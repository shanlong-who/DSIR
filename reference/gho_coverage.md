# Summarise Per-Location Data Coverage of a GHO Indicator

Summarises years and observation counts by location before a full
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
download. The legacy query selects `SpatialDim` and `TimeDim`. The xMart
query also requests row identifiers and, where available, publication
status to validate the response.

## Usage

``` r
gho_coverage(
  indicator,
  spatial_type = "country",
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

  Character scalar. The indicator code (e.g. `"WHOSIS_000001"`).

- spatial_type:

  Character. Spatial dimension to filter on: one of `"country"`,
  `"region"`, `"global"`. Defaults to `"country"` since per-country
  coverage is the typical use case. Pass `NULL` for all spatial levels.

- area:

  Character vector of country or region codes (e.g. `c("FRA", "DEU")`).
  Default `NULL` returns all areas for the chosen `spatial_type`.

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

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with one
row per location and columns:

- `location` (chr) — the `SpatialDim` value (typically ISO3).

- `year_min` (int) — earliest year with data.

- `year_max` (int) — latest year with data.

- `n_years` (int) — number of distinct known observation years.

- `n_obs` (int) — number of observations, including missing estimates.

  Sorted by `location`. Empty input or service failure returns an empty
  tibble with the same five columns.

## Coverage status

Printing reports the acquisition status. Inspect
`dsir_metadata(x)$result`: `success` and `empty` have `complete = TRUE`.
Only a complete query can establish absence within its filters. A failed
request (`failed`) or an incomplete or unverifiable download
(`incomplete`) has `complete = FALSE` and returns zero summary rows.
Missing estimates still count as observations.

## See also

[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
[`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md),
[`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md).

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
# Inspect coverage for three countries before downloading the series.
gho_coverage("WHOSIS_000001", area = c("FRA", "DEU", "JPN"),
             year_from = 2018, year_to = 2020)
}
```
