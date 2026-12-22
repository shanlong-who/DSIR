# Fetch SDG Data

Retrieves data for one or more SDG indicators from the UN SDG API, with
optional filters by area, year, series, and named dimensions.

## Usage

``` r
sdg_data(
  indicator,
  area = NULL,
  ...,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  page_size = 1000L,
  series = NULL,
  dimensions = NULL,
  clean = TRUE,
  keep_dimensions = FALSE,
  keep_metadata = FALSE
)
```

## Arguments

- indicator:

  Character vector of indicator codes (e.g. `"1.1.1"`). Use
  [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md)
  to find codes. For a shared series, the cleaned `id` uses the first
  linked code in source order that matches the request. See
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  for details.

- area:

  Character vector of country/area codes. Accepts either ISO3 codes
  (e.g. `c("PHL", "FRA")`) — converted automatically via
  [who_areas](https://shanlong-who.github.io/DSIR/reference/who_areas.md)
  — or UN M49 numeric codes (e.g. `c("608", "250")`) as returned by
  [`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md).
  Do not mix the two formats in a single call. Default `NULL` returns
  all areas.

- ...:

  Older positional arguments retain their original meaning. Use named
  arguments such as `year = 2024` for exact years.

- year:

  Exact calendar year or numeric vector of years. Use
  `year = c(2015, 2024)` for just those two years. Supply either `year`
  or the bounds `year_from` and/or `year_to`. Filtering uses
  `timePeriodStart` after pagination checks. If the column is absent, an
  explicit `year` selection warns and returns no rows.

- year_from:

  Numeric. Start year filter (inclusive). Default `NULL`.

- year_to:

  Numeric. End year filter (inclusive). Default `NULL`.

- page_size:

  Integer. Number of records per page. Default `1000`, maximum `10000`.

- series:

  Optional character vector of series codes to keep. Default `NULL`
  keeps all series. Applied client-side after all pages have been
  retrieved.

- dimensions:

  Optional named list of character vectors, using the exact names and
  codes in the returned `dimensions` column, for example
  `list(Sex = "BOTHSEX", Quantile = "_T")`. Values within a dimension
  are OR-ed; different dimensions are AND-ed. Matching is
  case-sensitive. Missing dimension values do not match. An absent
  requested dimension warns and returns no rows. Default `NULL` keeps
  all strata. Like year and series filters, these filters run
  client-side and do not reduce the number of downloaded pages.

- clean:

  Logical. Return cleaned observations as a `dsir_data` tibble by
  default. Use `FALSE` for the original observation columns.

- keep_dimensions:

  Logical. Append the named SDG dimensions as character columns? Default
  `FALSE` preserves the 15-column format. With `TRUE`, names are
  converted to snake_case and prefixed with `dim_`, e.g. `Age` becomes
  `dim_age`, `Reporting Type` becomes `dim_reporting_type`, and
  `Type_of_household` becomes `dim_type_of_household`. Codes are kept
  unchanged; absent values remain `NA`. Conflicting names after
  conversion cause an error. No dimensions, total-population codes, or
  GHO component codes are inferred. Use
  [`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md)
  to look up official codes and labels.

- keep_metadata:

  Logical. Retain observation attributes and source context? Default
  `FALSE`. With `TRUE`, all returned attributes become character columns
  prefixed with `attr_` (e.g. `attr_units`, `attr_nature`). Also appends
  `data_source`, `time_detail`, `time_coverage`, `base_period`,
  `value_type`, and `geo_info_url` as character columns. `footnotes`,
  `indicator_codes`, `goal_codes`, and `target_codes` are list-columns
  of character vectors, preserving all entries rather than just the
  first. Missing scalar fields are `NA`; missing list fields are empty
  character vectors. This option is independent of `keep_dimensions` and
  makes no extra network requests.

## Value

A cleaned
[dsir_data](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
table, or the original observation tibble with `clean = FALSE`. Empty
cleaned results have the same core schema. The raw `dimensions` and
`attributes` columns retain the API's named breakdowns and attributes
(usually packed data-frame columns). Inspect `unique(df$dimensions)` to
discover observed strata. Use `sdg_clean(df, keep_dimensions = TRUE)` to
retain named dimensions as flat columns when cleaning. If reported page
numbers, page counts, or total row counts are inconsistent, warns and
returns no rows. Counts are checked before local filters. Counts omitted
by the API cannot be verified; a response without `totalPages` is
treated as one page.

## Retrieval metadata

Raw downloads and directories carry acquisition records. GHO and SDG
observation downloads also carry cleaning records unless
`clean = FALSE`. `dsir_metadata(x)$sources` records the actual backend,
endpoint, UTC `retrieved_at`, retrieval status, cache use, source record
count, reported API version and release. Unknown versions and times
remain `NA`. Each source row includes its own server query. `query`
records the public selection, including local filters and
reference-country/year restrictions. `result` describes the function's
original return; `current` is computed from the supplied object. Source
counts precede local filtering and GHE measure pivoting, so they can
differ from returned row counts.

Result status distinguishes `success`, `empty`, `failed`, `incomplete`,
`invalid`, `partial` and `unverified`. Completeness concerns the
requested retrieval, not global indicator coverage. It is `NA` when the
response lacks sufficient completeness information. A successful HTTP
response alone does not establish completeness of an observation
download.

Cached records retain their original retrieval time and set `cache_hit`.
A historical fallback uses `retrieval_status = "bundled_snapshot"` and
retains the original collection date. It does not prove live
availability. Failed SDG list requests still return `NULL` with a
warning; `NULL` cannot carry metadata. Other empty failure results
record no successful retrieval time. Existing WHO `who_provenance` and
`catalog_snapshot` attributes remain available for compatibility.

Cleaners preserve acquisition metadata even for empty input. This is
independent of `keep_metadata`, which controls optional data columns.
[`as_dsir_data()`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
also retains `sources`, `query` and `result`. These are historical
acquisition records, not an audit of arbitrary changes to a plain
tibble. Use the S3 object's processing status to track supported
transformations. [`saveRDS()`](https://rdrr.io/r/base/readRDS.html)
preserves attributes; CSV does not.

Cleaning records live in `cleaning`, also for `output = "tibble"` and
user-supplied input without acquisition records. They contain the
cleaner, package version, UTC cleaning time, input/output sizes and
columns, options, and a profile of semantic fields. Each profile records
its retained column (or `NA`), distinct count including missing values,
missing count and its constant value, if any. From 0.15.0,
`cleaning$dimension_values` stores the distinct observed codes for each
named dimension at cleaning time. Per-row membership is available only
for retained dimensions. Recorded aliases link equivalent core and named
dimensions. Cleaning time never substitutes for retrieval time. These
records describe the cleaning input; current coverage and subsequent
field status remain separate.

## See also

[`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md),
[`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md),
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md),
[`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md),
[`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md).

## Examples

``` r
# Look up a code and its linked series before requesting observations.
sdg_catalog[sdg_catalog$code == "3.2.1", c("description", "series")]
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
# One indicator, one country — the typical entry point
sdg_data("1.1.1", area = "PHL", year_from = 2018, year_to = 2022)

# Keep two observation years from the same series
sdg_data("3.2.1", area = "PHL", series = "SH_DYN_MORT",
         year = c(2015, 2024), keep_dimensions = TRUE)

# Specific area and year range (M49 code)
sdg_data("3.2.1", area = "156", year_from = 2015, year_to = 2023)

# ISO3 codes work directly — DSIR's regional vectors can be passed in
sdg_data("3.4.1", area = c("PHL", "FRA", "JPN"),
         year_from = 2019, year_to = 2020)
}
```
