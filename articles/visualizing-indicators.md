# Visualize health indicators and uncertainty in R

``` r

library(DSIR)
library(dplyr)
library(ggplot2)
```

[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md),
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
and
[`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
return `dsir_data` tibbles with the same 15-column core schema. Use
`output = "tibble"` to request the ordinary class. A handful of
`ggplot2` recipes cover most routine indicator charts. This vignette
collects the recipes we reach for most often: trend lines with
confidence bands, sex/age breakdowns, forest-style country comparisons,
dumbbell progress plots, and progress tracking with
[`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md).

The experimental
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) method supports
checked annual trends and same-year country comparisons. The recipes
below use plain `ggplot2` for additional analyses and customization.

## Example data

The recipes need data in the cleaned schema. A real workflow would start
from the APIs:

``` r

ncd <- gho_data("NCDMORT3070", spatial_type = "country",
                area = c("PHL", "VNM", "KHM", "MNG", "FJI", "LAO"))
```

So that this vignette builds offline (and to keep the examples
reproducible), we simulate a small dataset with the same shape: an
NCD-mortality-style indicator for six Western Pacific countries,
2000–2023, with a sex breakdown in `dim1` and a confidence band in `low`
/ `high`.

``` r

set.seed(416)

countries <- who_countries |>
  filter(iso3 %in% c("PHL", "VNM", "KHM", "MNG", "FJI", "LAO")) |>
  select(iso3, location_name = name_short)

grid <- expand.grid(
  iso3 = countries$iso3,
  year = 2000:2023,
  dim1 = c("SEX_BTSX", "SEX_MLE", "SEX_FMLE"),
  stringsAsFactors = FALSE
) |>
  as_tibble()

base_rate <- c(PHL = 30, VNM = 26, KHM = 28, MNG = 34, FJI = 31, LAO = 29)
decline   <- c(PHL = 0.010, VNM = 0.016, KHM = 0.012,
               MNG = 0.006, FJI = -0.002, LAO = 0.011)
sex_shift <- c(SEX_BTSX = 1, SEX_MLE = 1.25, SEX_FMLE = 0.8)

ncd <- grid |>
  left_join(countries, by = "iso3") |>
  mutate(
    value_num = base_rate[iso3] * (1 - decline[iso3])^(year - 2000) *
      sex_shift[dim1] * exp(rnorm(n(), sd = 0.01)),
    low       = value_num * 0.93,
    high      = value_num * 1.07,
    source    = "gho",
    id        = "NCDMORT3070",
    indicator = "Probability of premature death from NCDs (%)",
    location  = iso3,
    year      = as.integer(year),
    value     = as.character(round(value_num, 1)),
    series    = NA_character_,
    dim2      = NA_character_,
    dim3      = NA_character_
  ) |>
  select(source, id, indicator, location, iso3, location_name, year,
         value, value_num, low, high, series, dim1, dim2, dim3)

ncd
#> # A tibble: 432 × 15
#>    source id        indicator location iso3  location_name  year value value_num
#>    <chr>  <chr>     <chr>     <chr>    <chr> <chr>         <int> <chr>     <dbl>
#>  1 gho    NCDMORT3… Probabil… KHM      KHM   Cambodia       2000 27.9       27.9
#>  2 gho    NCDMORT3… Probabil… FJI      FJI   Fiji           2000 30.9       30.9
#>  3 gho    NCDMORT3… Probabil… LAO      LAO   Lao PDR        2000 29.8       29.8
#>  4 gho    NCDMORT3… Probabil… MNG      MNG   Mongolia       2000 33.6       33.6
#>  5 gho    NCDMORT3… Probabil… PHL      PHL   Philippines    2000 29.8       29.8
#>  6 gho    NCDMORT3… Probabil… VNM      VNM   Viet Nam       2000 26.2       26.2
#>  7 gho    NCDMORT3… Probabil… KHM      KHM   Cambodia       2001 27.4       27.4
#>  8 gho    NCDMORT3… Probabil… FJI      FJI   Fiji           2001 31.2       31.2
#>  9 gho    NCDMORT3… Probabil… LAO      LAO   Lao PDR        2001 28.8       28.8
#> 10 gho    NCDMORT3… Probabil… MNG      MNG   Mongolia       2001 33.9       33.9
#> # ℹ 422 more rows
#> # ℹ 6 more variables: low <dbl>, high <dbl>, series <chr>, dim1 <chr>,
#> #   dim2 <chr>, dim3 <chr>
```

## Experimental S3 plots

Real cleaner output carries acquisition and cleaning metadata in
attributes. The simulated table above has no retrieval history; explicit
conversion does not invent one. Its units are specified here as part of
the simulation.

``` r

data.plot <- ncd %>%
  filter(dim1 == "SEX_BTSX") %>%
  mutate(unit = "percent") %>%
  as_dsir_data()

plot(data.plot, country = "PHL", interval = TRUE)
```

![](visualizing-indicators_files/figure-html/s3-trend-1.png)

``` r

plot(data.plot, year = 2023, country_order = c("PHL", "LAO"), interval = TRUE) +
  labs(title = "Illustrative country comparison")
```

![](visualizing-indicators_files/figure-html/s3-compare-1.png)

In this comparison, the Philippines appears first and Lao PDR second.
The remaining countries follow in the default order by name. Use
`country` to choose which countries appear and `country_order` to place
selected countries at the top.

For trends with countries and one varying population dimension,
specifying `facet = "iso3"` assigns that dimension to colour. Specifying
a country colour group instead assigns that dimension to panels. Omitted
dimension codes listed by
[`summary()`](https://rdrr.io/r/base/summary.html) cannot be used to
group rows. Retain them with `keep_dimensions = TRUE` in the download.

The returned objects are standard ggplots. Reported bounds are drawn as
ranges without assuming a confidence level. A comparison uses one common
year, and trend lines break across missing estimates or gaps exceeding
one year. Neither method aggregates or converts units. Select one
indicator, series/measure and unit; filter other strata or specify
column names with `group` and `facet`. For example, sex trends can use
`group = "dim1"` and `facet = "iso3"`. Varying dimensions omitted during
cleaning require cleaning the raw data again with the retention flags.
Changes to plot-relevant fields marked `needs_review` require explicit
ggplot mappings after review.

Use `repel = TRUE` to add value labels that move away from nearby labels
and points. This option uses the suggested ggrepel package. For a trend,
`label_last = TRUE` labels only the last finite estimate of each series.
The two options can be used together.

## Trend lines with a confidence band

`low` and `high` map directly onto
[`geom_ribbon()`](https://ggplot2.tidyverse.org/reference/geom_ribbon.html).
Filter to a single stratum first — here the both-sexes rows
(`dim1 == "SEX_BTSX"`).
[`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)
is the facet-friendly variant of
[`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md).

``` r

ncd |>
  filter(dim1 == "SEX_BTSX") |>
  ggplot(aes(year, value_num)) +
  geom_ribbon(aes(ymin = low, ymax = high), fill = "#0093D5", alpha = 0.2) +
  geom_line(color = "#0093D5", linewidth = 0.7) +
  facet_wrap(~ location_name) +
  labs(
    title    = "Premature NCD mortality is declining in most countries",
    subtitle = "Probability of premature death from NCDs, both sexes, 2000-2023",
    x = NULL, y = "%",
    caption  = "Simulated data for illustration."
  ) +
  theme_dsi_facet()
```

![](visualizing-indicators_files/figure-html/ribbon-1.png)

## Breakdowns from `dim1` / `dim2` / `dim3`

GHO breakdowns (sex, age group, …) arrive in `dim1` / `dim2` / `dim3`.
Map the stratum to `colour` and keep palettes colorblind-safe —
[`scale_color_viridis_d()`](https://ggplot2.tidyverse.org/reference/scale_viridis.html)
ships with `ggplot2`.

``` r

ncd |>
  filter(dim1 %in% c("SEX_MLE", "SEX_FMLE")) |>
  ggplot(aes(year, value_num, color = dim1)) +
  geom_line(linewidth = 0.7) +
  facet_wrap(~ location_name) +
  scale_color_viridis_d(end = 0.6,
                        labels = c(SEX_FMLE = "Female", SEX_MLE = "Male")) +
  labs(
    title    = "Men die prematurely from NCDs more often than women",
    x = NULL, y = "%", color = NULL,
    caption  = "Simulated data for illustration."
  ) +
  theme_dsi_facet()
```

![](visualizing-indicators_files/figure-html/dim-breakdown-1.png)

## Forest-style country comparison

To compare countries at a single point in time with their uncertainty
intervals, take the latest year per country and use
[`geom_pointrange()`](https://ggplot2.tidyverse.org/reference/geom_linerange.html).
Ordering the axis by value makes the ranking readable.

``` r

latest <- ncd |>
  filter(dim1 == "SEX_BTSX") |>
  slice_max(year, by = iso3)

ggplot(latest, aes(value_num, reorder(location_name, value_num))) +
  geom_pointrange(aes(xmin = low, xmax = high),
                  color = "#0093D5", linewidth = 0.7) +
  labs(
    title   = "Premature NCD mortality, 2023",
    x = "%", y = NULL,
    caption = "Point estimate and 95% interval. Simulated data."
  ) +
  theme_dsi()
```

![](visualizing-indicators_files/figure-html/forest-1.png)

## Dumbbell progress plot

A dumbbell plot compares two time points per country. Build the wide
shape with two filtered slices and a join — no reshaping package needed.
The colors are from the colorblind-safe Okabe-Ito palette.

``` r

start <- ncd |>
  filter(dim1 == "SEX_BTSX", year == 2000) |>
  select(location_name, start = value_num)
end <- ncd |>
  filter(dim1 == "SEX_BTSX", year == 2023) |>
  select(location_name, end = value_num)

dumbbell <- start |>
  left_join(end, by = "location_name") |>
  mutate(
    direction     = ifelse(end < start, "Decline", "Increase"),
    location_name = reorder(location_name, start)
  )

ggplot(dumbbell) +
  geom_segment(aes(x = start, xend = end,
                   y = location_name, yend = location_name,
                   color = direction),
               linewidth = 1.5) +
  geom_point(aes(start, location_name), size = 3, color = "grey65") +
  geom_point(aes(end, location_name, color = direction), size = 3) +
  scale_color_manual(values = c(Decline = "#0072B2", Increase = "#D55E00")) +
  labs(
    title   = "Change in premature NCD mortality, 2000 to 2023",
    x = "%", y = NULL, color = NULL,
    caption = "Grey dot = 2000, colored dot = 2023. Simulated data."
  ) +
  theme_dsi()
```

![](visualizing-indicators_files/figure-html/dumbbell-1.png)

## Tracking progress with `aarr()`

[`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md)
computes the average annual rate of reduction — the standard WHO /
UNICEF progress metric. It slots directly into a grouped
[`summarise()`](https://dplyr.tidyverse.org/reference/summarise.html) on
the cleaned schema. Remember the sign convention: positive means the
indicator is declining.

``` r

progress <- ncd |>
  filter(dim1 == "SEX_BTSX") |>
  summarise(aarr = aarr(year, value_num), .by = c(iso3, location_name))

progress |>
  mutate(aarr_pct = round(100 * aarr, 1)) |>
  arrange(desc(aarr))
#> # A tibble: 6 × 4
#>   iso3  location_name     aarr aarr_pct
#>   <chr> <chr>            <dbl>    <dbl>
#> 1 VNM   Viet Nam       0.0159       1.6
#> 2 KHM   Cambodia       0.0117       1.2
#> 3 LAO   Lao PDR        0.0112       1.1
#> 4 PHL   Philippines    0.00995      1  
#> 5 MNG   Mongolia       0.00600      0.6
#> 6 FJI   Fiji          -0.00240     -0.2
```

A back-of-envelope projection carries the latest value forward at the
observed AARR. This is a quick screening device, not a substitute for
the indicator-specific models behind official 2030 projections.

``` r

latest |>
  left_join(progress, by = c("iso3", "location_name")) |>
  mutate(projected_2030 = value_num * (1 - aarr)^(2030 - year)) |>
  select(location_name, value_2023 = value_num, aarr, projected_2030) |>
  arrange(projected_2030)
#> # A tibble: 6 × 4
#>   location_name value_2023     aarr projected_2030
#>   <chr>              <dbl>    <dbl>          <dbl>
#> 1 Viet Nam            18.0  0.0159            16.1
#> 2 Cambodia            21.3  0.0117            19.6
#> 3 Lao PDR             22.7  0.0112            21.0
#> 4 Philippines         23.9  0.00995           22.3
#> 5 Mongolia            29.4  0.00600           28.2
#> 6 Fiji                32.8 -0.00240           33.3
```

## Labels on a country map

Add `repel = TRUE` to spread out nearby value labels. It works on both
point and polygon maps and requires the optional ggrepel package.
Mapping also requires sf. This online example checks MCV2 for the 28
Western Pacific Member States in 2024. Inspect the countries without an
observed estimate before using the map. An omitted country or a missing
value does not mean zero vaccination coverage.

``` r

mcv2 <- gho_data("MCV2", spatial_type = "country", area = wpro_cty,
                 backend = "xmart", year_from = 2024, year_to = 2024,
                 keep_dimensions = TRUE, keep_metadata = TRUE)
coverage <- dsir_check_coverage(mcv2, wpro_cty, 2024)
print(filter(coverage, status != "observed"))
if (!any(coverage$status == "observed") ||
    any(coverage$status %in% c("request_failed", "needs_review"))) {
  stop("Review the coverage table before mapping.")
}
dsir_map(mcv2, year = 2024, type = "point", download = "allow", repel = TRUE)
```

The points use WHO ADM0 centre coordinates. Point labels include the
country or area code and the coverage value when available. The map
reports the retrieval date and says that the latest WHO GIS release has
yet to be verified.

## Check for updates to the map data

From 0.21.0, `download = "allow"` checks WHO ADM0 for edits when you
draw a map. For a complete, current cache, the next check occurs on the
first call after seven days. Change the interval in days with
`update_interval`. Use `auto_refresh = FALSE` to skip edit checks,
`refresh = TRUE` to force a download, or `download = "never"` for
offline use. Older cached records without a layer timestamp may need one
download.

Inspect the cache offline. To test a polygon without saving, run the
status check. To replace a record, run the update directly. Both online
commands download the requested data. Point records are independent.

``` r

dsir_map_cache("PHL")
dsir_map_status("PHL")
result <- dsir_map_update(c("PHL", "LAO"), type = "point")
result[, c("iso3", "status", "issue", "message")]

mcv2.map <- dsir_map(mcv2, year = 2024, type = "point", download = "allow")
mcv2.map
dsir_metadata(mcv2.map)$boundaries$sources
```

When the layer changes, DSIR downloads any missing or outdated records
for the countries on the map. It validates the replacements before
saving them. A failed update warns and uses the earlier cache if it
covers the whole map. If a requested area lacks a valid record, the map
reports an error. The layer edit time is available as
`layer_data_edited_at` when known.

## Check a whole region before plotting

Use either area codes or one region from `who_areas`. WPR includes 28
members and 10 other areas. A regional check can download large files.
The following example returns 76 rows, with each polygon followed by its
centre. No cache files change.

``` r

audit <- dsir_map_status(region = "WPR", type = "both")
audit[!is.na(audit$issue), c("iso3", "type", "status", "issue", "spatial_check")]
dsir_map_status("FJI", type = "point", spatial = FALSE)
```

Point checks use sf and the raw boundary extent by default. The
longitude range accounts for the date line. `outside_extent` means the
centre needs review. A point `within_extent` may sit between islands.
Even a polygon with repeated vertices can supply a range. If the
geometry is empty, the centre can be readable but `unverified`. The
final call skips the extent check and reports `not_checked`. Plotting
and cache updates do not perform this audit.

Repair is off by default. If you have permission to change your own
polygons, try
`map <- dsir_map(values, boundaries = borders, repair = TRUE)`. Inspect
`dsir_metadata(map)$boundaries$repair` for the original invalid
geometries and both checks. DSIR rejects empty or still invalid results.
WHO ADM0 downloads and cache files remain unmodified.
