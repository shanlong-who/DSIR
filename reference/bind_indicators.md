# Bind Cleaned Indicator Tibbles

Combines two or more tibbles produced by
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
or
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
or
[`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
into a single tibble. All cleaners output the same 15-column core
schema. The result is a uniform table that can be filtered, joined, or
visualised without source-specific code paths; use the `source` column
to identify GHO, SDG and GHE rows.

## Usage

``` r
bind_indicators(...)
```

## Arguments

- ...:

  Two or more tibbles returned by
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  or
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  or
  [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
  (or any data frame containing the core columns). `NULL` arguments are
  dropped. Calling with no inputs — or only `NULL` inputs — returns the
  empty 15-column tibble.

## Value

A single [tibble](https://tibble.tidyverse.org/reference/tibble.html)
with the unified cleaned- indicator schema (15 core columns), followed
by any additional columns in first-seen order. Row order is
`c(input_1, input_2, ...)`, preserving within-input order. When a
retrieval warning is raised, `attr(out, "dsir_input_status")` records
each non-`NULL` argument's original position, source, requested
indicator and release, retrieval status, completeness and supplied row
count. Unknown fields are `NA`. This describes the inputs and does not
assign provenance to output rows.

## Details

Inputs do not need to be in any particular order. `NULL` inputs are
silently dropped, which makes it ergonomic to write code like
`bind_indicators(maybe_gho, maybe_sdg)` where some sources may not have
been fetched.

Additional columns, including named dimensions from
`sdg_clean(keep_dimensions = TRUE)`, are preserved. Columns absent from
an input are filled with typed missing values. Binding rows does not
harmonise dimension codes or indicator definitions across sources.
`gho_clean(keep_metadata = TRUE)` retains a row-level `provider` column
so GHO providers remain distinguishable after binding. Binding does not
merge the input `who_provenance` attributes; preserve raw pulls or
snapshots when request-level provenance is needed.

An input with a failed, invalid, incomplete or partial retrieval, or
explicit `complete = FALSE`, raises a `dsir_bind_incomplete` warning.
Available rows are retained. A valid empty result or unknown
completeness alone does not trigger the warning.

## See also

[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md),
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md),
[`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md).

## Examples

``` r
# Two illustrative records in different source formats
gho <- gho_clean(data.frame(
  IndicatorCode = "A", IndicatorName = "Example A", SpatialDim = "PHL",
  TimeDim = 2020L, NumericValue = 42, Value = "42"
))
sdg <- sdg_clean(data.frame(
  indicator = "B", seriesDescription = "Example B", geoAreaCode = "608",
  timePeriodStart = 2020L, value = "27"
))
bind_indicators(gho, sdg)[c("source", "id", "iso3", "year", "value_num")]
```
