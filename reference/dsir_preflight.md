# Check Annual Series Before Fitting a Trend

Inspect the requested calendar window, scale and optional target for
each series. The check lists concurrent problems without fitting a
model, imputing observations or changing the requested years.

## Usage

``` r
dsir_preflight(
  data,
  by = NULL,
  year = "year",
  value = "value_num",
  start = NULL,
  end = NULL,
  method = c("regression", "endpoint", "constant"),
  scale = c("log", "identity", "logit"),
  bounds = NULL,
  unit = NULL,
  edition = NULL,
  target = NULL
)
```

## Arguments

- data:

  A data frame or cleaned `dsir_data` with annual observations. For a
  trend that will be used for projection, keep any earlier baseline
  observations in the data and use `start` to limit the fitting period.

- by:

  Character vector of grouping columns. The default uses a location
  identifier (preferably `iso3`) and varying recognised strata such as
  `dim1`, `sex` and `age`. For other fields, name the series keys
  explicitly. Use `character(0)` for a single series.

- year, value:

  Names of the numeric year and observation columns. Values use their
  original units. Years must be whole calendar years.

- start, end:

  Inclusive years of the trend window. By default each series uses its
  first and last observed values. A specified boundary requires a value
  in that exact year.

- method:

  Use the intended regression, endpoint or constant scenario. The
  constant scenario permits values at the scale boundaries.

- scale:

  Transformation before fitting. Use `"log"` for strictly positive data,
  `"identity"` for absolute changes, or `"logit"` for observations
  strictly between two finite bounds.

- bounds:

  Numeric lower and upper limits in the original units. Defaults are
  zero to infinity for log, unbounded for identity, and zero to one for
  logit. Use `c(0, 100)` for percentages. No clipping or correction for
  boundary values is applied.

- unit:

  Optional non-empty unit string. Must match recorded units.

- edition:

  Optional non-empty label for this data release.

- target:

  Optional
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  definition. As in
  [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md),
  supply the matching unit if the data do not record it. Keep any
  earlier reference year in the input for targets with a revised
  baseline.

## Value

A list with `results`, `issues`, `by` and `metadata`. Each results row
gives one series' window, missing endpoint flags, count and range of
eligible years, `earliest_start` and integer list columns
`eligible_years`, `missing_years` and `invalid_years`. The logical
fields `trend_ready` and `target_ready` describe structural fitting
support and whether the target threshold can be resolved. Without a
target, `target_ready` is `NA` and `ready` checks the trend alone. With
a target, `ready` requires both. Numerical fitting, extrapolation and
attainment are outside this check. `issues` contains the series keys,
`year`, `issue` and `blocking` flag. A year of `NA` denotes a
series-wide problem.

## Details

Internal missing years are reported but do not block a fit. Missing
endpoints, duplicate years, infinite values and scale violations in the
window block a fit. These checks also apply to endpoint scenarios.
Constant scenarios require one usable observation. The other methods
require at least two. A missing starting year and a later logit
boundary, for example, appear as separate issues. A zero baseline cannot
define a relative change even if the trend itself can use zero.

`earliest_start` is the earliest usable starting year in the requested
window after the last invalid observation, with the end held fixed. A
missing end or too few remaining values gives `NA`. This field describes
fitting support only. A different window can change an assessment and
should be justified independently.

## See also

[`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md),
[`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md),
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)

## Examples

``` r
x <- data.frame(year = 2016:2020, value_num = c(12, 0, 18, 24, 29))
check <- dsir_preflight(x, start = 2015, scale = "logit", bounds = c(0, 100))
check$issues
check$results[, c("ready", "earliest_start")]
```
