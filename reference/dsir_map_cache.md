# Inspect the Local WHO Map Cache

List and validate local map files without contacting WHO or changing
files. Polygon checks require the optional package `sf`. A valid record
can still be out of date. Use
[`dsir_map_status()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_status.md)
to check the live service.

## Usage

``` r
dsir_map_cache(
  iso3 = NULL,
  type = c("both", "polygon", "point"),
  cache_dir = NULL
)
```

## Arguments

- iso3:

  Optional three-letter country or area codes. If omitted, list existing
  records only. With codes, show missing records as well.

- type:

  Inspect `"polygon"`, `"point"` or `"both"` (default) caches.

- cache_dir:

  Directory for the country cache. Defaults to the `maps` subdirectory
  of `tools::R_user_dir("DSIR", "cache")`. Supply a project directory to
  retain the exact boundaries used by an analysis.

## Value

A tibble with `iso3`, `type`, `status` (valid, invalid or missing),
`valid`, UTC retrieval and layer edit times when known, local file size
in bytes, file path and a diagnostic message. Invalid files stay in
place.

## See also

[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md),
[`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md)

## Examples

``` r
dsir_map_cache("PHL", cache_dir = tempfile())
```
