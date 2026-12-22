# Download SDG Data by Indicator

Run
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
once per distinct indicator with shared filters, retaining cleaned
observations, dimensions and metadata. A series linked to several
indicators may occur in more than one item. Check the series and
dimensions before aggregating. For a single joint query use
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
instead.

## Usage

``` r
sdg_download(
  indicator,
  area = NULL,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  page_size = 1000L,
  series = NULL,
  dimensions = NULL,
  progress = interactive(),
  checkpoint = NULL,
  resume = FALSE
)
```

## Arguments

- indicator:

  Character indicator codes, a data frame with `indicator`,
  `indicator_code`, `IndicatorCode` or `code`, or an earlier `sdg_batch`
  to retry. Blank and missing codes are dropped. Each code is requested
  once.

- area:

  Character vector of country/area codes. Accepts either ISO3 codes
  (e.g. `c("PHL", "FRA")`) — converted automatically via
  [who_areas](https://shanlong-who.github.io/DSIR/reference/who_areas.md)
  — or UN M49 numeric codes (e.g. `c("608", "250")`) as returned by
  [`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md).
  Do not mix the two formats in a single call. Default `NULL` returns
  all areas.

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

- progress:

  Show a progress message before each request.

- checkpoint:

  Optional new or empty local directory for this job. Use one trusted
  directory per batch. Each completed item is saved.

- resume:

  Use `TRUE` with the same directory, codes in the same order and
  matching filters to continue a job. Failed or unfinished items are
  retried. A request interrupted during pagination starts from page one.

## Value

An `sdg_batch` list with combined complete observations in `data`,
per-code `status` (`success`, `empty`, `status_only` or `failed`), named
`items` and `metadata`, `selection`, `records`, `checkpoint` and
`retrieval_range` as in
[`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md).

## Details

Pass the batch alone to retry failed indicators in memory. This leaves
any checkpoint unchanged. Pass the full batch to
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
or
[`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
to detect incomplete downloads.

## See also

[`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md),
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md),
[`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
child <- sdg_download(c("3.2.1", "3.2.2"), area = "PHL", year = c(2015, 2024))
child$status
if (any(child$status$status == "failed")) child <- sdg_download(child)
}
```
