# Check Country and Year Coverage Before Comparing Estimates

Use a downloaded and cleaned GHO, GHE or SDG table to check an expected
country-year grid. This function works offline. The source-specific
coverage helpers summarize available years, while this check keeps each
requested cell and explains whether its estimate can enter a comparison.

## Usage

``` r
dsir_check_coverage(data, area, year)
```

## Arguments

- data:

  A DSIR cleaned observation table for one indicator or GHE cause.
  Retain dimensions and metadata for GHO and SDG, or use
  `ghe_clean(..., keep_dimensions = TRUE)` for GHE.

- area:

  Non-empty vector of uppercase ISO3 country codes.

- year:

  Non-empty vector of finite integer years.

## Value

A tibble with one row per requested area and year, including source,
backend, indicator or cause, series or measure, unit, population
context, the recorded retrieval status, observation count, estimate and
a reason. `status` is one of:

- `observed`: one finite estimate with a common definition and unit,
  including a true zero.

- `no_observation`: a complete in-scope retrieval had no matching row.

- `missing_value`: a matching row has no finite estimate.

- `request_failed`: the source recorded an unsuccessful or partial
  retrieval, or discarded an invalid response.

- `needs_review`: a duplicate, incomparable definition, unresolved
  stratum, outside-scope or unverified absence.

## Details

Recorded source and retrieval fields come from
[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md).
Absence cannot be verified after subsetting, without a complete recorded
query, or outside that query's country and year selection. Pass the
original result and use `area` and `year` to select the grid. Observed
estimates with comparable recorded fields can also be screened in
manually supplied tables. Finite values from unambiguous rows remain
visible for investigation even when the status requires review. Use only
`observed` rows in a comparison. No weights, automatic source
substitution, or unit conversion are applied.

## See also

[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md),
[`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md),
[`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md),
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
