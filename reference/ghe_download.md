# Download Global Health Estimates by Cause

Run
[`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md)
once per distinct cause. Retain the cleaned results, sex, age and cause
details, with a separate outcome for every cause. A cause total can
overlap with its subcategories. Do not add them together.

## Usage

``` r
ghe_download(
  cause,
  area = NULL,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  sex = NULL,
  age = NULL,
  measure = NULL,
  progress = interactive(),
  checkpoint = NULL,
  resume = FALSE
)
```

## Arguments

- cause:

  Numeric or character cause codes, a data frame with `cause_code`,
  `cause` or `code`, or an earlier `ghe_batch` to retry. Blank and
  missing codes are dropped. Duplicate codes are requested once.

- area:

  ISO3 country/area codes. See
  [`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md).

- year:

  Integer years; mutually exclusive with a year range.

- year_from, year_to:

  Inclusive scalar year bounds.

- sex:

  Exact codes, e.g. `"TOTAL"`, `"FEMALE"`, `"MALE"`.

- age:

  Exact age codes, e.g. `"TOTAL"`, `"Y40T44"`, `"Y_GE85"`. Totals and
  overlapping age groups must not be summed together.

- measure:

  Codes from
  [`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md)
  with `dimension = "measure"`: `deaths`, `death_rate`, `yll`,
  `yll_rate`, `yld`, `yld_rate`, `daly`, `daly_rate`, `deaths_percent`,
  `yld_percent`, `daly_percent`. `NULL` returns all supported measures,
  including missing values.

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

A `ghe_batch` list. `data` combines the complete observations. `status`
gives the code, backend, row count, latest year, latest usable year and
diagnostics, with one of `success`, `empty`, `status_only` or `failed`
for each request. `items` and `metadata` are named by code. `selection`,
`records`, `checkpoint` and `retrieval_range` retain settings, retry
information and acquisition times.

## Details

Pass the original batch alone to retry failures in memory. This does not
update a checkpoint. Pass the entire batch to
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
or
[`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
so that incomplete acquisitions can be detected.
[`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
observation caching and release filters are specific to GHO.

## See also

[`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md),
[`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md),
[`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md)

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
deaths <- ghe_download(c(0, 10), area = "PHL", year = 2021,
                       sex = "TOTAL", age = "TOTAL", measure = "deaths")
deaths$status
deaths$items[["0"]]
}
```
