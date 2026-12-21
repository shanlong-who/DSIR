# Inspect and Plot Indicator Analyses

Print an analysis, extract a plain results table, summarise outcomes or
draw deterministic paths and gaps. Methods work locally.

## Usage

``` r
# S3 method for class 'dsir_analysis'
print(x, ...)

# S3 method for class 'dsir_analysis'
as.data.frame(x, row.names = NULL, optional = FALSE, ...)

# S3 method for class 'dsir_analysis'
summary(object, ..., compact = FALSE)

# S3 method for class 'dsir_analysis'
plot(
  x,
  y = NULL,
  ...,
  type = c("trajectory", "gap", "pace", "revision"),
  country = NULL,
  title = NULL,
  subtitle = NULL,
  ylab = NULL,
  caption = NULL
)
```

## Arguments

- x, object:

  Output of
  [`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md),
  [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md),
  [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
  or
  [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md).

- ...:

  Further arguments for printing the results tibble. Reserved for the
  other methods.

- row.names:

  Optional row names for the data frame.

- optional:

  Passed to
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html).

- compact:

  Set to `TRUE` for a one-row assessment summary. Counts of current and
  target-year attainment have separate known denominators. `at_risk`
  counts series meeting the rule now but missing a future deadline. The
  default status counts and comparison flows are unchanged.

- y:

  Unused. Leave as `NULL`.

- type:

  Use `"trajectory"` for series panels. An assessment also supports
  `"gap"` for signed target gaps and `"pace"` for historical and
  required annual percentage reductions on the log scale. Use
  `"revision"` on a
  [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
  result to plot the three target-year estimates and their corresponding
  thresholds.

- country:

  Optional vector of codes when `iso3` is a grouping column.

- title, subtitle, ylab, caption:

  Optional strings passed to the plot.

## Value

[`print()`](https://rdrr.io/r/base/print.html) returns the input
invisibly. [`summary()`](https://rdrr.io/r/base/summary.html) returns a
tibble of trend or status counts, projection coverage, or comparison
flows. [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
extracts the series results.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) returns a
ggplot. The original object retains the settings and diagnostics. The
compact summary counts `current_met` out of `current_known` and
`projected_met` out of `projected_known`. These totals overlap with the
status counts. `rounding_risk` counts target-year display ties. For a
past deadline, the target-year decision uses the historical value.

## Details

Points mark supplied observations. Lines break across missing years. A
dashed segment extends the selected scenario from its anchor. External
point estimates are drawn without interpolating a series. A dotted
reference line marks each resolved threshold. A required path describes
the pace needed to reach the threshold. No forecast intervals or
probabilities are implied. Comparison panels show A (old), B (revised)
and C (extended). Different scenarios can share the same history.

## Examples

``` r
rates <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 3),
                    year = rep(2022:2024, 2), value_num = c(36, 35, 32, 29, 27, 26))
p <- dsir_project(rates, unit = "per 1000 live births")
a <- dsir_assess(p, dsir_target("3.2.1"))
summary(a)
summary(a, compact = TRUE)
as.data.frame(a)[c("iso3", "gap", "status")]
plot(a)
plot(a, type = "pace")
```
