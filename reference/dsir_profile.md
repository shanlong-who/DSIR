# Profile a Cleaned Indicator Before Analysis

Check a single indicator offline. Inspect geography, usable years, text
responses and unresolved breakdowns before comparing countries.

## Usage

``` r
dsir_profile(x, area = NULL)
```

## Arguments

- x:

  Cleaned DSIR observations for one source, indicator and series.

- area:

  Optional ISO3 vector defining the locations required for a common
  year. Defaults to all recorded ISO3 locations in the table.

## Value

A list of class `dsir_profile`. `coverage` describes available rows by
location. `latest_common_year` requires one usable row per requested
location in that year. `multiple` lists location-years with more than
one row, including legitimate breakdowns. `responses` counts text-only
answers and status labels separately. `dimensions` lists observed codes,
and `metadata` retains the original query and its status.

## Details

A finite estimate, including zero, or a nonblank text response counts as
usable. Recognized missing labels are NA, N/A, Not available, Not
applicable and No data, ignoring case. Check local conventions. A common
year describes availability only. Use
[`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md)
to assess numeric comparability. Counts refer to the current rows and
cannot establish absence after a failed request or filtering.

## See also

[`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md),
[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md),
[`plot.dsir_data()`](https://shanlong-who.github.io/DSIR/reference/plot.dsir_data.md)

## Examples

``` r
x <- gho_clean(data.frame(IndicatorCode = "X", IndicatorName = "Policy",
  SpatialDim = c("PHL", "LAO"), TimeDim = 2024L, Value = c("Yes", "No")))
dsir_profile(x)
```
