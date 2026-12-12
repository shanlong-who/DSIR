# Check Live WHO Map Data Without Changing the Cache

Request and validate the current WHO ADM0 response for each code.
Calling this function explicitly requests network access. Detailed
polygons can be large and require `sf`. A point check tests only centre
coordinates. Local cache files and automatic check times are untouched.

## Usage

``` r
dsir_map_status(iso3, type = c("polygon", "point"))
```

## Arguments

- iso3:

  One or more three-letter country or area codes. Case and surrounding
  spaces are normalized and duplicate codes are checked once.

- type:

  Request `"polygon"` boundaries (default) or `"point"` centres.

## Value

A tibble with one row per code, type, status (`available` or `failed`),
check time in UTC, issue code and message. A failed check can indicate a
network error, missing data or invalid geometry.

## See also

[`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md),
[`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md),
[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)

## Examples

``` r
if (FALSE) { # \dontrun{
dsir_map_status("PHL")
dsir_map_status(c("PHL", "LAO"), type = "point")
} # }
```
