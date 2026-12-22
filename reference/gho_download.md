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
  ...,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  dim1 = NULL,
  dim2 = NULL,
  dim3 = NULL,
  dimensions = NULL,
  backend = NULL,
  progress = interactive(),
  cache = "off",
  cache_dir = NULL,
  max_age = 7,
  on_failure = "fail",
  max_stale = 30,
  check_freshness = FALSE,
  checkpoint = NULL,
  resume = FALSE,
  release = NULL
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
  and `gho_download()` only.

- progress:

  Show one progress message per request.

- cache:

  Observation cache mode. `"off"` (default) bypasses disk. `"prefer"`
  uses a current exact match or downloads it. `"refresh"` always
  attempts a download. `"only"` requires an explicit or configured fixed
  backend and makes no network requests, including for labels.

- cache_dir:

  Local directory for trusted DSIR records. Defaults to
  `file.path(tools::R_user_dir("DSIR", "cache"), "gho", "v1")`.

- max_age:

  Maximum normal cache age in days since acquisition (default 7).

- on_failure:

  `"fail"` (default) keeps the documented failed result. `"cache"`
  permits same-provider recovery on transient failures and explicitly
  permits expired offline reads. Requires caching.

- max_stale:

  Absolute maximum age in days for recovery (default 30). This includes
  `max_age`. Reading an entry does not extend its life.

- check_freshness:

  Logical, default `FALSE`. Compare the selected observations against an
  official WHO release where supported.

- checkpoint:

  Optional directory dedicated to this job. Use a new or empty local
  directory. Save one self-contained record per indicator.

- resume:

  Reopen a checkpoint using the original ordered inventory, filters,
  backend and cache settings. Only use trusted local checkpoints.

- release:

  Required with `backend = "release"`. Use `"gtb-2026"` or
  `"gtb-latest"` for TB incidence, `"wuenic-2025"` or `"wuenic-latest"`
  for MCV2 and DTP3. Use a fixed edition for checkpoints.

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
response codes. Inspect `progress`, `delivery`, `refresh`, `freshness`,
`retrieved_at` and `release` in the status table. `expired` flags data
older than the age limit at delivery. A cached item can accompany a
failed refresh. `retrieval_range` covers the first and last known UTC
times. The optional `checkpoint` reports `durable` and `saved_codes`.
After a write failure `saved_codes` gives the last confirmed manifest
position.

## Details

Save the manifest before the first request. Each committed item includes
its data and metadata, independent of the observation cache. On restart,
verified items (including empty and status-only responses) are kept.
Restart interrupted indicators from page one. Missing, damaged and
failed items, including failed online refreshes, are retried. Compare
acquisition times and releases before combining estimates across a
long-running job.

A directory error before starting stops the job. If saving fails during
a batch, scheduling stops and completed results remain available in
memory. Use the same call with `resume = TRUE` to continue from disk.
Passing a previous batch alone retries in memory without updating the
checkpoint.

## See also

[`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md),
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
batch <- gho_download(c("MH_6", "SDGSUICIDE"), area = "PHL", backend = "legacy")
batch$status
summary(batch$items[["MH_6"]])
batch <- gho_download(batch)
}
if (FALSE) { # \dontrun{
job <- file.path(tools::R_user_dir("DSIR", "data"), "coverage-run")
codes <- c("MCV2", "NCDMORT3070")
gho_download(codes, area = "PHL", backend = "xmart", checkpoint = job)
gho_download(codes, area = "PHL", backend = "xmart", checkpoint = job, resume = TRUE)
} # }
```
