# Compare Target Assessments Across Two Data Editions

Repeat an assessment for the same years before extending the period.
This is an offline sensitivity analysis of deterministic scenarios.

## Usage

``` r
dsir_compare(
  old,
  new,
  target,
  by = NULL,
  year = "year",
  value = "value_num",
  start = NULL,
  end = NULL,
  new_end = NULL,
  method = c("regression", "endpoint", "constant"),
  scale = c("log", "identity", "logit"),
  bounds = NULL,
  unit = NULL,
  anchor = c("latest", "fitted"),
  worsening = c("continue", "hold"),
  rate = NULL,
  editions = NULL,
  official_old = NULL,
  official_new = NULL
)
```

## Arguments

- old, new:

  Two annual data frames, cleaned DSIR tables, or two in-memory
  [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
  objects. Snapshots must pass the checks in
  [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
  and are cleaned before analysis. For plain tables the caller must
  verify the same definition, scope and units.

- target:

  A single
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  specification, applied throughout.

- by:

  Character vector of grouping columns. The default uses a location
  identifier (preferably `iso3`) and varying recognised strata such as
  `dim1`, `sex` and `age`. For other fields, name the series keys
  explicitly. Use `character(0)` for a single series.

- year, value:

  Names of the numeric year and observation columns. Values use their
  original units. Years must be whole calendar years.

- start, end:

  Common first and last year for A and B. The defaults are the earliest
  and latest years in the entire old table. Set both explicitly for a
  window shared by series with different periods of coverage.

- new_end:

  Last year for C, by default the latest year in the new table. Must be
  at least `end` and no later than the target year.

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

- anchor:

  Start at the latest observed value or at the regression fit for that
  year. Only regression has a separate fitted anchor.

- worsening:

  By default all signed trends continue. Set `"hold"` to replace a
  worsening slope with zero in the projected years.

- rate:

  Optional finite signed annual slope on the chosen scale, replacing the
  fitted slope in projected years. On the log scale a 3 percent annual
  decrease is `log(0.97)`. On the identity scale use original units per
  year. On the logit scale use log odds per year. A custom rate and the
  constant method are mutually exclusive.

- editions:

  Two distinct labels in chronological order. Required for tables. For
  snapshots, the default labels identify the two inputs, without making
  assumptions about publication dates.

- official_old, official_new:

  Optional pair of data frames with the same series keys and a logical
  `met` column. TRUE means the published assessment indicates attainment
  or expected attainment by the deadline. Missing entries are unknown.
  Use published decisions, never rounded projections.

## Value

A `dsir_assessment_comparison` list. `results` has one row per series in
either edition, including `projected_a`, `projected_b`, `projected_c`,
the three target values, judgements and signed changes.
`revision_changed`, `extension_changed` and `overall_changed` refer to
binary projected attainment in A vs B, B vs C and A vs C respectively.
Unknown comparisons are NA. `flows` counts entries into and exits from
the group projected to miss the target. Net equals entries minus exits.
Offset counts movements hidden by cancellation within each comparison.
`table` gives three rows per series in `stage` order (A, B, C),
including `edition`, `start_year`, `end_year`, `target_year`,
`projected`, `target_value`, `projected_met`, `status`, `unit` and the
assessment diagnostic. Missing stages remain visible. `common_years`
describes A/B support and `revision_comparable` additionally requires
both decisions. Both flags refer to the same A/B pair on all three rows.
A key whose name clashes with a table field receives a unique numeric
suffix in this table. Use `plot(change, type = "revision")` to see each
value and threshold. `assessments` contains all three complete
assessments. `trajectories`, `by`, `diagnostics` and `metadata` support
inspection and plotting.

## Details

A uses the earlier edition through `end`. B uses the later edition
through the same year. C uses the later edition through `new_end`. All
start in the same year. The regression comparison A to B requires the
same set of usable fitting years. For endpoint fits only the two
endpoints matter. An unmatched series or unequal fitting support cannot
be counted as a fixed-period change. The target itself may change with a
revised baseline. Inspect the three thresholds before interpreting a
crossing.

The three comparisons describe changes under a specified rule. They do
not identify the causes of published decisions or measure prediction
accuracy. The latest historical year is distinct from the publication
date.

## See also

[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md),
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md),
[dsir_analysis](https://shanlong-who.github.io/DSIR/reference/dsir_analysis.md)

## Examples

``` r
old <- data.frame(year = 2018:2020, value_num = c(45, 43, 42))
new <- data.frame(year = 2018:2021, value_num = c(45, 42, 39, 38))
goal <- dsir_target("3.2.1")
change <- dsir_compare(old, new, goal, method = "endpoint",
                       unit = "per 1000 live births", editions = c("v1", "v2"))
change$results
change$flows
change$table
plot(change, type = "revision")
```
