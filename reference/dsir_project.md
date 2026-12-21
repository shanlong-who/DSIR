# Project Annual Health Indicators Under a Specified Scenario

Continue a historical trend, hold a level constant, or supply a signed
annual slope. Each projected series uses its own last year as the
origin. These deterministic scenarios provide no prediction intervals or
probabilities of target attainment.

## Usage

``` r
dsir_project(
  data,
  to = 2030,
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
  anchor = c("latest", "fitted"),
  worsening = c("continue", "hold"),
  direction = NULL,
  rate = NULL
)
```

## Arguments

- data:

  A table accepted by
  [`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md)
  or an existing `dsir_trend` result. For a fitted trend, omit the
  fitting arguments from `by` through `edition`.

- to:

  Final calendar year. If the year is in the observed period, use the
  exact historical value, leaving gaps unfilled.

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

  Use all years in a regression, compare the endpoints, or carry the
  last observed value forward (`"constant"`). A constant scenario needs
  only one value and works at the limits of `bounds`.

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

- anchor:

  Start at the latest observed value or at the regression fit for that
  year. Only regression has a separate fitted anchor.

- worsening:

  By default all signed trends continue. Set `"hold"` to replace a
  worsening slope with zero in the projected years.

- direction:

  Specify `"lower"` or `"higher"` to define improvement. Required when
  `worsening` is `"hold"`.

- rate:

  Optional finite signed annual slope on the chosen scale, replacing the
  fitted slope in projected years. On the log scale a 3 percent annual
  decrease is `log(0.97)`. On the identity scale use original units per
  year. On the logit scale use log odds per year. A custom rate and the
  constant method are mutually exclusive.

## Value

A `dsir_projection` list with the components of
[`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md).
`results` also reports `anchor_value`, `applied_slope`, `target_year`
and `projected`. The slope used for the scenario may differ from the
historical slope. `trajectories` contains the supplied history and
annual projected values, labelled by `type`. Check `diagnostics` for
failed series and for horizons longer than the observed window.

## Details

Each projected value is the inverse transformation of the transformed
anchor plus the applied slope times years elapsed. A constant or held
value stays at the anchor. Invalid projections are missing. Choose a
scale and bounds consistent with the indicator and record all choices.
Country-level scenarios calculated separately do not guarantee coherent
totals or consistency among related indicators.

## See also

[`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md),
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md),
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)

## Examples

``` r
x <- data.frame(year = c(2010, 2015, 2020), value_num = c(40, 35, 30))
p <- dsir_project(x, to = 2030, method = "endpoint")
p$results
p$trajectories
dsir_project(dsir_trend(x), to = 2030, rate = log(0.97))$results

# Illustrative coverage measured as a percentage
x$value_num <- c(72, 85, 91)
dsir_project(x, scale = "logit", bounds = c(0, 100))$results
```
