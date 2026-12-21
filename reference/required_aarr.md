# Annual Reduction Required to Meet a Threshold

Compute the constant fractional decline from a current level to an
inclusive upper limit, using the same discrete annual convention as
[`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md).

## Usage

``` r
required_aarr(current, target, years)
```

## Arguments

- current:

  Positive current values.

- target:

  Positive upper limits in the same unit as `current`.

- years:

  Positive numbers of years remaining until the deadline.

## Value

A numeric vector of fractions, zero where the current value is already
at or below the limit. Missing inputs give missing results. Inputs must
have a common length or be scalars.

## Details

For a current level above the target, the result is
`1 - (target / current)^(1 / years)`. Multiply by 100 for a percentage.
For other directions, zero limits or a deadline already reached, use
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
to evaluate attainment separately.

## Examples

``` r
100 * required_aarr(c(40, 25, 18), 25, 2030 - 2024)
```
