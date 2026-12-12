# Check Live WHO Map Data Without Changing the Cache

Request and validate the current WHO ADM0 response for each code.
Calling this function explicitly requests network access. Detailed
polygons can be large and require `sf`. Local files and automatic check
times are untouched. Supply exactly one of `iso3` and `region`.

## Usage

``` r
dsir_map_status(
  iso3 = NULL,
  type = c("polygon", "point", "both"),
  region = NULL,
  spatial = TRUE
)
```

## Arguments

- iso3:

  One or more three-letter country or area codes. Case and surrounding
  spaces are normalized and duplicate codes are checked once.

- type:

  Request `"polygon"` boundaries (default), `"point"` centres or
  `"both"` for two rows per area, polygon first.

- region:

  A WHO region code (AFR, AMR, EMR, EUR, SEAR or WPR). Includes all
  countries and areas assigned to that region in
  [who_areas](https://shanlong-who.github.io/DSIR/reference/who_areas.md).

- spatial:

  For points, also download the detailed boundary and check the centre
  against its latitude and longitude ranges (default `TRUE`). Use
  `FALSE` with `type = "point"` for a light check without `sf`.

## Value

A tibble with code, type, status, UTC check time, issue and message.
Status is `available`, `failed` or `review` (centre outside the extent).
Point results include original longitude and latitude. `spatial_check`
is `within_extent`, `outside_extent`, `unverified` or `not_checked`. A
readable but unverified point retains status `available` with an issue.

## Details

The check accounts for the date line. A centre between islands can be
offshore. Passing this screen does not prove land containment. Even when
topology fails, readable vertices can provide an extent. A missing or
ambiguous extent leaves the position unverified. Use `type = "both"` to
see the separate geometry diagnosis.

## See also

[`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md),
[`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md),
[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)

## Examples

``` r
if (FALSE) { # \dontrun{
dsir_map_status("PHL")
dsir_map_status(c("PHL", "LAO"), type = "point", spatial = FALSE)
audit <- dsir_map_status(region = "WPR", type = "both")
audit[!is.na(audit$issue), ]
} # }
```
