# Define a Health Indicator Target

Choose an offline SDG 3.2 threshold or define a policy target for
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md).
[`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md)
retrieves the UN target directory.

## Usage

``` r
dsir_target(
  id = NULL,
  value = NULL,
  year = 2030,
  direction = NULL,
  unit = NULL,
  type = "absolute",
  baseline_year = NULL,
  baseline_value = NULL,
  baseline = "revised",
  scope = "national",
  comparator = NULL,
  source = NULL,
  version = NULL
)

# S3 method for class 'dsir_target'
print(x, ...)
```

## Arguments

- id:

  Use `"3.2.1"` or `"3.2.2"` alone for the built-in definitions. A
  custom target can have a different identifier or omit it.

- value:

  Numeric threshold or magnitude of change. Alternatively, supply a data
  frame with a numeric `value` column and the key columns identifying
  each group, such as `iso3`. A subset of the projection keys can assign
  one target to several strata. Each key must be unique.

- year:

  Integer target year.

- direction:

  `"lower"` for a maximum or `"higher"` for a minimum.

- unit:

  Exact unit label used in
  [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md).
  Supply it for a custom target. No conversion between fractions and
  percentages is made.

- type:

  `"absolute"` for a level, `"relative"` for a fractional change or
  `"change"` for a change in the original unit. Specify a non-negative
  magnitude and give the sign through `direction`.

- baseline_year:

  Exact reference year for relative and change targets.

- baseline_value:

  Fixed reference level. Supply a scalar or include a `baseline_value`
  column in the keyed table supplied as `value`.

- baseline:

  `"revised"` reads each edition's reference year from the supplied
  history. `"fixed"` retains an explicit reference level.

- scope:

  `"national"`, `"regional"` or `"global"`. Supply data already
  calculated for that level. No geographic aggregation is performed.

- comparator:

  Inclusive by default. Use `"<="` or `"<"` for lower targets and `">="`
  or `">"` for higher targets.

- source, version:

  Optional single strings recording the source and version of a custom
  definition.

- x:

  Target definition to print.

- ...:

  Reserved for future print options.

## Value

A `dsir_target` list with the definition, units, geography, baseline
policy and source. Relative thresholds are resolved by
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
for each group.

## Details

The national limits for 2030 are 25 under-five deaths (3.2.1) and 12
neonatal deaths (3.2.2) per 1000 live births. Both use
`unit = "per 1000 live births"`. Check that rates use this denominator,
the appropriate age group and the national population of interest. The
built-in definitions contain no country classifications.

For a baseline coverage of 80 on a scale of 0 to 100, a relative
increase of 0.10 gives 88. An increase of 10 percentage points gives 90.
With a revised baseline, changing the data edition can move the
threshold. With a fixed baseline, record the original reference edition
in `version`.

## References

[United Nations, Sustainable Development Goal
3](https://sdgs.un.org/goals/goal3).

## Examples

``` r
dsir_target("3.2.1")
dsir_target(value = 95, direction = "higher", unit = "percent")
dsir_target(value = 0.5, type = "relative", direction = "lower",
            unit = "per 100000", baseline_year = 2015)
dsir_target(value = 10, type = "change", direction = "higher",
            unit = "percent", baseline_year = 2020,
            baseline = "fixed", baseline_value = 80)
dsir_target(value = data.frame(iso3 = c("AAA", "BBB"), value = c(90, 95)),
            unit = "percent", direction = "higher")
```
