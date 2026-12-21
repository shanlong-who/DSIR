# Compare Target Decisions Under Alternative Projection Scenarios

Repeat
[`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md)
and
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
for one data edition and one target. Compare every alternative with the
first scenario. Count changes of decision separately from gains and
losses of usable series.

## Usage

``` r
dsir_sensitivity(
  data,
  target,
  scenarios,
  by = NULL,
  year = "year",
  value = "value_num",
  ...
)

# S3 method for class 'dsir_sensitivity'
print(x, ...)
```

## Arguments

- data:

  A data frame or cleaned `dsir_data` with annual observations. For a
  trend that will be used for projection, keep any earlier baseline
  observations in the data and use `start` to limit the fitting period.

- target:

  One
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  definition. Its year and direction apply to every scenario.

- scenarios:

  A named list of at least two lists with distinct labels. The first is
  the reference. Each list may override `start`, `end`, `method`,
  `scale`, `bounds`, `anchor`, `worsening` or `rate`. Use
  [`list()`](https://rdrr.io/r/base/list.html) to keep all shared
  settings.

- by:

  Character vector of grouping columns. The default uses a location
  identifier (preferably `iso3`) and varying recognised strata such as
  `dim1`, `sex` and `age`. For other fields, name the series keys
  explicitly. Use `character(0)` for a single series.

- year, value:

  Names of the numeric year and observation columns. Values use their
  original units. Years must be whole calendar years.

- ...:

  Named arguments shared by all scenarios. Supply the settings above and
  any common `unit` and `edition` as in
  [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md).
  For printing, additional arguments passed to the summary tibble.

- x:

  A sensitivity analysis to print.

## Value

A `dsir_sensitivity` list. `summary` has one row per alternative,
including the total series, `paired`, `changed`, `gained`, `lost`,
`neither`, `newly_met` and `newly_missed` counts. The last two split the
changed decisions by direction. `results` has one row per series and
alternative with both projections, statuses and deadline decisions. Its
`eligibility` is `paired`, `gained`, `lost` or `neither`. The logical
`changed` is missing for unpaired series. `assessments` holds the
complete assessments, including diagnostics. `settings` records the
resolved settings for each scenario. `target` and `by` retain the common
definition and keys. Printing shows the summary and returns the analysis
invisibly.

## Details

A series is eligible when its decision at the deadline is known. Only
series with two known decisions contribute to the paired denominator. A
decision changes when the unrounded value moves to the opposite side of
the target rule. A change in current attainment alone does not count.
The comparison is pairwise, so the denominator may differ by
alternative.

Use full argument names. An explicit `NULL` in a scenario resets a
nullable setting, for example `rate = NULL` to use the estimated slope.
Keep the units and group keys fixed. Choose windows and assumptions
before interpreting the results. These deterministic comparisons provide
no probabilities of attainment. Use
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
for data revisions.

## Examples

``` r
x <- data.frame(iso3 = rep(c("AAA", "BBB"), c(3, 2)),
                year = c(2015, 2020, 2025, 2020, 2025),
                value_num = c(65, 89, 85, 73, 81))
goal <- dsir_target(value = 90, direction = "higher", unit = "percent")
s <- dsir_sensitivity(
  x, goal, list(main = list(start = 2015), recent = list(start = 2020),
                flat = list(method = "constant")),
  by = "iso3", end = 2025, scale = "logit", bounds = c(0, 100),
  unit = "percent"
)
s$summary
s$results
```
