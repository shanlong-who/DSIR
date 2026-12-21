# Assess Progress Towards an Indicator Target

Compare the latest observation and the value at the target year with the
same unrounded threshold. Retain published classifications separately.

## Usage

``` r
dsir_assess(projection, target, by = NULL, official = NULL, digits = 0)
```

## Arguments

- projection:

  Output of
  [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md)
  or a data frame of external point estimates with one row per series
  and columns `end_year`, `end_value`, `target_year`, `projected` and
  `unit`. In an external table, give the value for exactly the target
  year, using an observation for a past deadline. Use the original
  scale. For targets defined by a change, supply the fixed reference
  level with
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md).

- target:

  A definition created by
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md).

- by:

  Character vector of grouping columns for an external table. Required
  for multiple rows. A DSIR projection already stores its keys.

- official:

  Optional name of a column in the input results or a data frame with an
  `official` column and the projection keys. Unmatched labels remain
  missing. An existing `official` column is retained by default. If an
  external table has a published `status` column, specify
  `official = "status"` to retain those labels before calculating the
  new status. These labels do not override calculated statuses.

- digits:

  Number of decimal places (0 to 15) to check for a display tie.
  Defaults to whole units. This does not round the stored values.

## Value

A `dsir_assessment` list with `target`, `results`, `trajectories`,
`diagnostics`, `metadata` and `by`. The results include `target_value`,
`baseline_value`, `current_met`, `projected_met`, `gap`, `status`,
`status3` and `official`. A missing projection can leave `current_met`
known. A missing baseline or unmatched target leaves the threshold
unknown. Check `assessment_diagnostic` and the projection diagnostics
for each series.

`rounding_risk` and `current_rounding_risk` flag different values that
would equal the threshold after rounding both with
[`round()`](https://rdrr.io/r/base/Round.html) to `digits` decimal
places. A surplus or a shortfall can be hidden. Exact equality is not
flagged. An unknown comparison gives `NA`. Printing the assessment
reports the number of affected series. Decisions always use the original
values. Use `summary(x, compact = TRUE)` to retain the separate count at
risk.

Future statuses are `achieved`, `at_risk` (met now but missed at the
deadline), `on_track`, `acceleration_needed` or `insufficient_data`.
`status3` combines the first two under `achieved`. A missed current or
past deadline is `not_met`. All are analytical labels.

`required_change` is signed in original units per year. For positive
levels, `required_aarr` (lower) and `required_growth` (higher) give
non-negative annual fractions. `boundary_change` and `boundary_growth`
give the signed annual change in units and the signed compound growth
fraction to reach the exact threshold, even for a current achiever. For
example, positive boundary growth for an upper limit measures how fast
an indicator could rise before losing attainment. On the log scale for a
lower target, `pace_gap` is required AARR minus historical AARR,
expressed as a fraction. Positive values indicate a faster decline is
needed to reach the target or to maintain the current level.

`attainment_year` is the first year meeting the target from the last
observation through the supplied projection horizon. It can fall after
the deadline. It makes no claim about earlier attainment or persistence.
Missing years are not inferred from external point estimates.

## Details

Both the projection and the target must state the same unit. For the two
SDG targets, the UN code `PER_1000_LIVE_BIRTHS` denotes the same unit as
`per 1000 live births`. No multiplier conversion is performed. Use
unscaled rates, with no recorded multiplier or a zero exponent. Check
population, age, indicator and geographic scope before use. Selecting a
built-in SDG definition asserts the appropriate national indicator where
inputs lack identifying metadata. A supplied indicator code or series
must agree with the selected definition. Use a custom target for a
different population or an indicator with an unrecognised code.

If the projection extends beyond the deadline, the assessment uses its
value in the target year. For past deadlines it uses the observation in
exactly that year. Current attainment still describes the last
observation. No backward extrapolation or baseline substitution occurs.
The forward-looking labels apply only to future deadlines. For a current
or past deadline the labels describe attainment at that deadline.

`gap` is positive for a shortfall, negative for a surplus and zero at
equality. For a strict inequality, equality fails. Required paces
describe the boundary, which must be exceeded for a strict inequality.
The `target` trajectory connects the latest observation to that boundary
using a constant proportional pace on the log scale when both endpoints
are positive, and a constant absolute change otherwise. A series already
meeting its target needs no improvement and its required path stays
level.

## See also

[`required_aarr()`](https://shanlong-who.github.io/DSIR/reference/required_aarr.md),
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)

## Examples

``` r
d <- data.frame(year = c(2010, 2020, 2024), value_num = c(50, 36, 30))
p <- dsir_project(d, to = 2040, unit = "per 1000 live births")
a <- dsir_assess(p, dsir_target("3.2.1"))
a$results

# An externally supplied projection and a separate published label
external <- data.frame(end_year = 2024, end_value = 96, projected = 91,
                       target_year = 2030, unit = "percent", label = "met")
goal <- dsir_target(value = 95, direction = "higher", unit = "percent")
dsir_assess(external, goal, official = "label")$results
```
