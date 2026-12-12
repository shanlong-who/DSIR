# Download Multiple GHO Indicators and Track Each Outcome

Download distinct codes sequentially using the same filters. Each
request uses
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
with dimensions and provider metadata retained. The usual bounded HTTP
retry policy applies. A failed code does not interrupt the rest of the
batch.

## Usage

``` r
gho_download(
  indicator,
  spatial_type = "country",
  area = NULL,
  year_from = NULL,
  year_to = NULL,
  dim1 = NULL,
  dim2 = NULL,
  dim3 = NULL,
  dimensions = NULL,
  backend = NULL,
  progress = interactive()
)
```

## Arguments

- indicator:

  Character vector, data frame with `indicator_code` or `IndicatorCode`,
  or an earlier batch to retry only its failed requests. Surrounding
  spaces, missing codes, blank cells and literal `"NA"` are removed.
  Duplicate codes are requested once, in first appearance order.

- spatial_type:

  Character. Spatial dimension to filter on: one of `"country"`,
  `"region"`, `"global"`, or `NULL` (all levels, the default).

- area:

  Character vector of country or region codes (e.g. `c("FRA", "DEU")`).
  Default `NULL` returns all areas.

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
  changing it. Use the same backend for discovery and retrieval.

- progress:

  Show one progress message per request.

## Value

A `gho_batch` list. `data` is a combined table, `status` has one row per
code with actual backend, row counts, last recorded year
(`latest_year`), last usable year (`latest_usable`) and diagnostics.
`items` retains named
[dsir_data](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
objects, `metadata` retains their retrieval records and `selection`
records the settings. Outcomes are `success`, `empty`, `status_only`
(rows without usable responses) or `failed` (including incomplete
requests). Only complete results enter the combined table. Numeric zero
and text such as Yes and No are valid. Review other provider-specific
response codes. Retry using the previous batch alone, optionally
changing progress.

## See also

[`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md),
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)

## Examples

``` r
# \donttest{
batch <- gho_download(c("MH_6", "SDGSUICIDE"), area = "PHL", backend = "legacy")
batch$status
summary(batch$items[["MH_6"]])
batch <- gho_download(batch)
# }
```
