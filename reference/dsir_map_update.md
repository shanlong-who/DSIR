# Refresh Selected WHO Map Files Without Plotting

Explicitly download the selected WHO ADM0 records even if they are
cached. Use the same `cache_dir` as in
[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md).
The default is the DSIR user cache. Polygon downloads require `sf`. Use
[`dsir_map_status()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_status.md)
for a live check without saving files.

## Usage

``` r
dsir_map_update(iso3, type = c("polygon", "point"), cache_dir = NULL)
```

## Arguments

- iso3:

  One or more three-letter country or area codes. Case and surrounding
  spaces are normalized and duplicate codes are checked once.

- type:

  Request `"polygon"` boundaries (default) or `"point"` centres.

- cache_dir:

  Directory for the country cache. Defaults to the `maps` subdirectory
  of `tools::R_user_dir("DSIR", "cache")`. Supply a project directory to
  retain the exact boundaries used by an analysis.

## Value

A tibble with one row per code, type, status (`updated` or `failed`),
check time in UTC, issue code and message. A failed update does not
imply that the local copy is unusable. Check
[`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md).

## Details

Valid replacements are saved separately by country after checking that
the layer edit timestamp remained stable. A failed country keeps its
previous file. A layer change during download prevents all writes.
Inspect the returned status for each country before drawing an offline
map.

## Examples

``` r
if (FALSE) { # \dontrun{
dsir_map_update("PHL")
dsir_map_update(c("PHL", "LAO"), type = "point")
} # }
```
