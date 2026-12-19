# Summarise Global Health Estimates Coverage

Fetches only identifiers, geography and year, respecting sex, age and
cause filters. Counts refer to source observations before measure
pivoting.

## Usage

``` r
ghe_coverage(
  area = NULL,
  year = NULL,
  year_from = NULL,
  year_to = NULL,
  sex = NULL,
  age = NULL,
  cause = NULL
)
```

## Arguments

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

- cause:

  Exact cause codes from
  [`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md),
  numeric or character. Code `0` is all causes. Hierarchy totals overlap
  with their components.

## Value

A tibble with `location`, `year_min`, `year_max`, `n_years`, and
`n_obs`. Empty selections or failures return the same typed schema.

## Coverage status

Printing reports the acquisition status. Inspect
`dsir_metadata(x)$result`: `success` and `empty` have `complete = TRUE`.
Only a complete query can establish absence within its filters. A failed
request (`failed`) or an incomplete or unverifiable download
(`incomplete`) has `complete = FALSE` and returns zero summary rows.
Missing estimates still count as observations.

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
ghe_coverage(area = 'PHL', age = 'TOTAL', sex = 'TOTAL', cause = 0)
}
```
