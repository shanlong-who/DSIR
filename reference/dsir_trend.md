# Estimate Historical Trends in Health Indicators

Describe a series or a collection of comparable annual series. Fit a
straight line on a specified scale, using elapsed calendar years.

## Usage

``` r
dsir_trend(
  data,
  by = NULL,
  year = "year",
  value = "value_num",
  start = NULL,
  end = NULL,
  method = c("regression", "endpoint"),
  scale = c("log", "identity", "logit"),
  bounds = NULL,
  unit = NULL,
  edition = NULL,
  ci = FALSE,
  conf_level = 0.95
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

  Use all available years in an ordinary least squares regression, or
  compare only the two endpoints.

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

- ci:

  Compute a two-sided t interval for the regression slope, and for the
  AARR on the log scale? Requires residual degrees of freedom.

- conf_level:

  Confidence level strictly between zero and one.

## Value

A `dsir_trend` list. `results` has one row per series with its keys,
endpoints, observation count, elapsed and missing years, absolute and
relative endpoint changes, annual absolute change, fitted slope,
terminal fit, AARR on the log scale and optional interval limits.
Relative changes and AARRs are fractions. `trajectories` holds the
supplied history through `end`, including observations before `start`.
`diagnostics` gives a failure code or missing value and any review
flags. `by` names the keys. `metadata` records settings and available
provenance.

## Details

The fitted slope is signed. A negative slope means a decline. On the log
scale the discrete AARR is one minus the exponential of the slope, so
that a positive AARR indicates a decline. Results follow
[`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md). The
logit slope describes annual change in the log odds of the fraction
between the two bounds.

Intervals assume independent errors with constant variance on the model
scale. They quantify fitted historical trends only. Reported observation
limits, serial dependence and future events are outside this
calculation.

Supply one measurement basis per analysis. A group may contain only one
observation per calendar year. Duplicate years invalidate the group and
appear as missing values in its history. Other groups are retained.
Missing years are never filled. Examine flags for gaps, sparse support,
changes in the direction of observed differences and series ending at
least five years before the latest year in the batch. These prompts for
review do not establish structural breaks or the age of underlying
surveys.

## See also

[`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md),
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)

## Examples

``` r
rates <- data.frame(iso3 = rep(c("LAO", "PHL"), each = 3),
                    year = rep(c(2010, 2015, 2020), 2),
                    value_num = c(58, 42, 35, 32, 30, 28))
trend <- dsir_trend(rates, by = "iso3", ci = TRUE)
trend$results
trend$diagnostics
dsir_trend(rates, method = "endpoint", start = 2015)$results
```
