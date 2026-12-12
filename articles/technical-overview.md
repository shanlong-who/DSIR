# Technical Overview

**DSIR**

> Data Science Infrastructure for Global Health

[![CRAN
status](https://www.r-pkg.org/badges/version/DSIR)](https://CRAN.R-project.org/package=DSIR)
[![Lifecycle:
maturing](https://img.shields.io/badge/lifecycle-maturing-blue.svg)](https://lifecycle.r-lib.org/articles/stages.html#maturing)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/DSIR)](https://cran.r-project.org/package=DSIR)
[![R-CMD-check](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml)

An R package for global-health data work. Bundles country metadata and
lightweight clients for the [WHO Global Health
Observatory](https://www.who.int/data/gho), [WHO Global Health
Estimates](https://www.who.int/data/gho/data/themes/mortality-and-global-health-estimates)
and [UN Sustainable Development Goals](https://unstats.un.org/sdgs)
APIs, plus reusable WHO-style themes for `ggplot2` and `flextable` so
that charts and tables produced from this data look consistent across
reports.

Documentation: <https://shanlong-who.github.io/DSIR/>

## Installation

Choose one installation. For the examples below use [GitHub
0.22.0](https://github.com/shanlong-who/DSIR).

``` r

install.packages("remotes")
remotes::install_github("shanlong-who/DSIR", upgrade = "never")
```

The [CRAN release](https://CRAN.R-project.org/package=DSIR) does not yet
include the new workflow.

``` r

install.packages("DSIR")
```

## From a code to a chart

``` r

library(DSIR)
gho_indicators("measles", backend = "both")
countries <- c("PHL", "LAO", "VNM")
gho_info("MCV2", area = countries)
x <- gho_data("MCV2", area = countries, backend = "xmart",
              year_from = 2022, year_to = 2024, keep_dimensions = TRUE)
summary(x)
dsir_profile(x, area = countries)
dsir_check_coverage(x, countries, 2022:2024)
plot(x, type = "trend", label_last = TRUE, title = "MCV2", ylab = "%")
```

Check sources, units and breakdowns before comparing values. A directory
match does not guarantee data for a particular country or year. For a
workbook with an `indicator_code` column, install **readxl** and select
the workbook below.

``` r

library(readxl)
inventory <- read_excel(file.choose())
wpr <- subset(who_areas, who_region == "WPR")$iso3
batch <- gho_download(inventory, area = wpr, backend = "legacy")
batch$status
batch <- gho_download(batch)  # Retry failed requests only
names(batch$items)
```

Use `batch$data` for complete downloads, including text responses in
`value`. Inspect `batch$items[[1]]` and `batch$metadata[[1]]` for
individual results. Distinguish failed requests, empty selections and
rows with only status labels. Keep a record of the release and retrieval
date for reporting.

New to R? Start with the function guide and make your first chart.
[English](https://shanlong-who.github.io/DSIR/articles/function-guide.html)
·
[简体中文](https://shanlong-who.github.io/DSIR/zh/articles/function-guide.html)
·
[Français](https://shanlong-who.github.io/DSIR/fr/articles/function-guide.html)

## Experimental data objects and offline catalogs

From 0.15.0,
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
and
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
return a cleaned `dsir_data` tibble with 15 core columns by default. Set
`clean = FALSE` for raw provider fields, including raw data for a source
snapshot. GHO prefers xMart by default. Request `keep_dimensions = TRUE`
for per-row breakdowns and `keep_metadata = TRUE` for observation
attributes. Apply these options at download time. A repeated call to the
same cleaner preserves an already cleaned result. GHE acquisition and
discovery functions keep their previous interfaces.

``` r

x <- sdg_data("3.2.1", area = "PHL", keep_dimensions = TRUE)
print(x)
summary(x)
```

Printing distinguishes current dimension codes from codes observed at
cleaning when their columns were omitted. The summary shows the full
code lists.

Downloads and discovery results carry acquisition metadata by default:

``` r

# Inspect an already retrieved table; these calls do not access the network.
dsir_metadata(data.raw)$sources
dsir_metadata(data.raw)$query
dsir_metadata(data.raw)$result
```

This covers GHO, GHE and SDG downloads, their indicator/cause/dimension
directories, and SDG goals, targets and areas. Source records keep the
actual backend, endpoint, UTC retrieval time, cache use, original record
count and reported versions. Cached and bundled records retain their
original dates. The result status distinguishes valid emptiness from
failure or incomplete retrieval. SDG list failures still return `NULL`
with a warning.

All three cleaners retain acquisition records and add a `cleaning`
record, independently of optional metadata columns. Metadata lives in
object attributes, not extra table columns. Counts in `sources` precede
local filtering and GHE measure pivoting; `result` describes the
original function return and `current` describes the supplied table.
Acquisition metadata is historical and does not certify later edits to a
plain tibble. Use [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) to
preserve it when saving data.

``` r

library(DSIR)
library(dplyr)

# Use raw observations retrieved with clean = FALSE.
data.clean <- gho_clean(data.raw, keep_dimensions = TRUE, keep_metadata = TRUE)
summary(data.clean)
dsir_metadata(data.clean)$provenance
dsir_metadata(data.clean)$sources
dsir_metadata(data.clean)$cleaning

data.flagged <- data.clean %>% mutate(flag.high = value_num > 20)
data.changed <- data.clean %>% mutate(value_num = value_num / 100)
dsir_metadata(data.changed)$processing

# Ordinary tibble output retains acquisition and cleaning attributes.
data.table <- gho_clean(data.raw, output = "tibble")
data.s3 <- as_dsir_data(data.table)
```

Both mutations retain `dsir_data` while its core structure is valid.
Added columns are marked derived. Changing an input value flags its
interpretation, including units and bounds, as needing review; no unit
conversion is inferred. The metadata records field changes, not
executable formulas. Summaries describe current coverage and missingness
without pooling different measures. Joins, binding, persistent grouping
and removal of required columns return ordinary tables. Use `.by` for
transient grouping.
[`as_tibble()`](https://tibble.tidyverse.org/reference/as_tibble.html)
explicitly removes the class and object metadata;
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) preserves both. This
interface is experimental.

Cleaning time is distinct from retrieval time. The cleaning record
describes the input and which dimensions/units were retained, including
constant context omitted from table columns. Current coverage comes from
the current rows.

After selecting a single indicator, series, unit and comparable
population stratum, use the experimental plot method:

``` r

plot(data.clean, country = "PHL")
plot(data.clean, year = 2023, interval = TRUE)
plot(data.clean, year = 2023, repel = TRUE)

# Keep the relevant named dimensions when cleaning.
plot(data.clean, type = "trend", country = c("PHL", "LAO"),
     group = "dim1", facet = "iso3")
```

With one common year,
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) compares
estimates. With repeated years within a series, it draws trends. When
countries and sex both vary over time, choose `facet = "iso3"` to
compare sexes within countries, or `group = "iso3"` to compare countries
within each sex. The remaining mapping is filled and reported. With
multiple remaining choices, select or filter the dimensions explicitly.
Set `repel = TRUE` to add value labels that move away from nearby labels
and points. This option requires the suggested ggrepel package. For
trends, `label_last = TRUE` limits labels to the last finite point of
each series.

Each call returns a standard ggplot using a DSIR theme. Comparisons
require one common year. Mixed units, unresolved strata and duplicate
positions cause an error; no automatic aggregation or unit conversion
occurs. If cleaning omitted varying dimensions or units, reclean the
original data with the retention flags. Reported bounds are optional,
without an assumed confidence level. Trends break at missing estimates
and gaps greater than one year. Changed plot-relevant fields need
review; use explicit ggplot mappings for derived analyses outside this
initial contract.

Use
[`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md)
to screen each requested country and year before a comparison. It keeps
true zeros, missing values, verified absences, request failures and rows
needing review distinct. Pass the original cleaned result with detailed
dimensions and metadata. See the [country trend matrix
tutorial](https://shanlong-who.github.io/DSIR/articles/country-trend-matrix.html)
for a reproducible workflow.

Three offline datasets support discovery without API calls:

``` r

table(gho_catalog$backend)
sdg_catalog[sdg_catalog$goal == "3", c("code", "description")]
ghe_catalog[ghe_catalog$kind == "measure", c("code", "label", "unit")]
dsir_metadata(gho_catalog)$sources
dsir_metadata(sdg_catalog)$catalog_version
dsir_metadata(ghe_catalog)$scope
```

GHO keeps a separate row for each backend’s code and language. SDG
retains linked series in its `series` list-column, including provider
release labels. GHE keeps causes and measures as separate row kinds,
with its cause reference country and year in metadata. Catalog versions,
DSIR build versions, retrieval times and provider releases are separate
fields. Historical fallback retains its original retrieval time and is
marked `bundled_snapshot`. Catalog membership does not guarantee that
observations can currently be downloaded. Rebuild using
`data-raw/catalogs.R`; failed or partial refreshes must not replace
valid data.

## Experimental maps

[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
accepts a `dsir_data` object, an ordinary data frame or an `sf` table
and returns a standard ggplot. Install the optional `sf` package first.
Select one indicator, unit and population stratum, with one observation
per area and a common year. Known semantic fields are checked; no
aggregation or latest-year selection occurs.

This complete example maps the 2021 probability of premature mortality
from four major NCDs in Lao PDR and Viet Nam, for both sexes. It fixes
the GHO backend to xMart and retains the reported age group and units.

``` r

library(DSIR)
library(dplyr)
library(ggplot2)
library(sf)

country.codes <- c("LAO", "VNM")
map.year <- 2021L
cache.dir <- file.path("data-raw", "who-adm0-cache")

data.raw <- gho_data(
  indicator = "NCDMORT3070",
  spatial_type = "country",
  area = country.codes,
  year_from = map.year,
  year_to = map.year,
  dimensions = list(DIM_SEX = "TOTAL", DIM_AGE = "YEARS30-69"),
  backend = "xmart",
  clean = FALSE
)
if (nrow(data.raw) == 0L) stop("No observations returned; inspect the GHO request warnings.")

data.clean <- gho_clean(data.raw, keep_dimensions = TRUE, keep_metadata = TRUE)
data.map <- data.clean %>% filter(year == map.year, iso3 %in% country.codes)
stopifnot(inherits(data.map, "dsir_data"), nrow(data.map) == 2L,
  setequal(data.map$iso3, country.codes), !anyDuplicated(data.map$iso3),
  all(is.finite(data.map$value_num)))

map.ncd <- dsir_map(data.map, year = map.year,
  download = "allow", cache_dir = cache.dir) +
  labs(title = "Premature mortality from four major NCDs",
    subtitle = "Lao PDR and Viet Nam | 2021 | Both sexes | Ages 30 to 69") +
  guides(fill = guide_colourbar(title = "Probability (%)"))
print(map.ncd)

map.metadata <- dsir_metadata(map.ncd)
map.metadata$selection
map.metadata$data$sources
map.metadata$data$cleaning
map.metadata$boundaries$sources

# Later calls reuse the cache without contacting WHO.
map.cached <- dsir_map(data.map, year = map.year,
  download = "never", cache_dir = cache.dir)
```

``` r

# Ordinary tables can use any character/factor area key and supplied sf polygons.
# analysis has columns area_code, rate and unit; borders has area_code and geometry.
map <- dsir_map(analysis, value = "rate", country = "area_code",
                boundaries = borders, boundary_key = "area_code")
```

Use `type = "point"` to map the published centre coordinates from the
same WHO ADM0 layer. Each requested area retains its point. Western
Pacific coordinates outside the regional display are flagged and shown
in a world locator when using the default projection and a populated
regional view. The message and caption report the UTC coordinate
snapshot date and note that the latest WHO GIS release status is
unverified.

``` r

mcv2 <- gho_data("MCV2", "country", wpro_cty, year_from = 2024,
                year_to = 2024, backend = "xmart")
map <- dsir_map(mcv2, year = 2024, type = "point", download = "allow")
map
dsir_metadata(map)$boundaries$outliers
```

Without supplied geometry, the function requests only the needed
countries from the public WHO ADM0 Feature Service, without a WHO
account. Its default `download = "ask"` asks before an interactive
download; scripts and Quarto must explicitly allow downloads. Detailed
polygons can be large. No boundary files are bundled with DSIR. Use
`cache_dir` for a project-specific cache and `refresh = TRUE` for an
explicit refresh. Failed or invalid downloads do not replace an existing
valid country cache.

From 0.21.0, `download = "allow"` also checks WHO ADM0 for edits when
you draw a map. With a complete, current cache the next check is due
after seven days. The edit timestamp covers the whole layer. Old records
without a timestamp may need one download. Set `auto_refresh = FALSE` to
reuse valid files without checking for edits, or `download = "never"`
for offline use. Explicit refreshes and user-supplied geometry keep
their previous behaviour.

Use
[`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md)
for an offline inventory. Use `dsir_map_status("PHL")` for a live
polygon check without saving. Use `dsir_map_update("PHL")` to download
and save a validated replacement. Each online call requests the actual
data, so choose one when working with large polygons. Check the returned
`status`, `issue` and `message` per country. Add `type = "point"` to
check or update the separate centre coordinates.

Check a WHO region before plotting. This downloads detailed boundaries
and uses sf. The Western Pacific roster includes all 38 countries and
areas.

``` r

audit <- dsir_map_status(region = "WPR", type = "both")
audit[!is.na(audit$issue), ]
```

The centre check handles the date line. Review `outside_extent` results
and inspect the polygon row if a centre is `unverified`. A centre within
the extent can be between islands. For coordinates alone without
polygons use `dsir_map_status("FJI", type = "point", spatial = FALSE)`.
Plotting and cache updates do not run the spatial audit.

For supplied sf polygons you may modify, set `repair = TRUE` in
[`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
to try repairing invalid geometry. The default is `FALSE`. Inspect
originals and validation results in
`dsir_metadata(map)$boundaries$repair`. WHO source terms require use
without modification. DSIR never repairs downloaded or cached WHO
boundaries. The service returned empty Philippine geometry during
development: mapping the Philippines therefore requires corrected
official data or complete user-supplied boundaries. A matching ISO3 code
alone does not establish geographic comparability. Missing estimates are
grey; missing or invalid boundaries cause an error. Map metadata
describes creation and retains input and boundary records, including
original retrieval times; it does not track later ggplot edits.

## Added in 0.13.0

- **xMart-first GHO queries:** the default `backend = "auto"` tries
  legacy only for codes missing from the xMart directory or indicators
  verified to have no observations at all. Filtered empty results and
  request failures do not switch providers. Fallback warns and records
  the actual provider and reason.
- **Explicit provider controls:** pin `backend = "xmart"` or `"legacy"`
  for reproducible analysis. Automatic selection never combines data
  releases or translates provider-specific dimension filters. Legacy
  discovery has a dated bundled catalog available when its online
  requests fail.

## Added in 0.12.0 (GitHub)

- **Source update timestamps:** use
  [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)
  for one GHO indicator with the existing legacy/xMart backend rules,
  and
  [`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md)
  for the whole UN SDG database. Results preserve the original time
  string and distinguish successful, unavailable and failed timestamp
  queries.

## What’s new in 0.11.0

- **Global Health Estimates:** retrieve deaths, rates and disease-burden
  measures by country, year, sex, age and cause; explore codes and
  coverage.
- **GHO backend choice:** select `backend = "legacy"` or `"xmart"` for
  each request. In 0.11.0, legacy was the compatibility default; 0.13.0
  adds the automatic selection described below.
- **More data context:** optionally retain named xMart dimensions, units
  and provider information. The default cleaned output still has 15
  columns.
- **WHO 2026 Standard Population:** `who_std_pop` now has 18 age groups
  from `0-4` to `85+`. Align input age groups before rerunning age
  standardization.
- **Reliable package builds:** live API examples are displayed without
  execution during default vignette builds.

See the [release
notes](https://shanlong-who.github.io/DSIR/news/index.html) and [WHO
xMart and GHE
guide](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.html) for
examples and migration details.

## Features

### Country metadata

**`who_countries`** — a tibble of all 194 WHO Member States with ISO3,
ISO2, UN M49 codes, official and short names, WHO region, and a `is_pic`
flag for Pacific Island Countries.

``` r

library(DSIR)
library(dplyr)

who_countries

# Filter Member States in the Western Pacific Region
who_countries |>
  filter(who_region == "WPR") |>
  select(iso3, name_short, is_pic)
```

**Regional ISO3 vectors** — convenience character vectors for each WHO
region, derived from `who_countries`:

``` r

wpro_cty   # 28 Western Pacific Member States (since May 2025)
afro_cty   # 47 African Region Member States
amro_cty   # 35 Region of the Americas Member States
searo_cty  # 10 South-East Asia Region Member States
euro_cty   # 53 European Region Member States
emro_cty   # 21 Eastern Mediterranean Region Member States
pic_cty    # 14 Pacific Island Country Member States (subset of WPR)
```

**[`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md)**
looks up WHO regions for ISO3 codes in any letter case. Vectorized;
returns `NA` for codes not matching a Member State.

``` r

iso3_to_region("phl")                          # "WPR"
iso3_to_region(c("PHL", "FRA", "ZAF", "XYZ"))  # "WPR" "EUR" "AFR" NA
```

**[`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md)
/
[`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md)**
— convert between ISO3 codes and UN M49 numeric codes in either
direction. Useful for moving between GHO (ISO3) and SDG (M49) workflows.
Case-insensitive on the ISO3 side; both accept zero-padded or bare M49
input on the M49 side; non-Member areas return `NA`.

``` r

iso3_to_m49("PHL")                             # "608"
iso3_to_m49(c("PHL", "FRA", "JPN"))            # "608" "250" "392"
iso3_to_m49(c("PRI", "PHL"))                   # NA "608"

m49_to_iso3(c("608", "250", "392"))            # "PHL" "FRA" "JPN"
m49_to_iso3(c("076", "76"))                    # "BRA" "BRA"
m49_to_iso3("900")                             # NA  (world aggregate)
```

In practice you rarely need to call these directly:
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
and
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
accept ISO3 codes for their `area` argument and convert using
`who_areas`. The cleaner uses the same lookup for its `iso3` column,
including recognized non-Member areas.

### Visualization

**[`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
and
[`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)**
— publication-ready `ggplot2` themes. Use
[`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
for single-panel charts and
[`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)
for faceted plots; the facet variant adds panel borders, light strip
backgrounds, and panel spacing tuned for multi-panel layouts.

``` r

library(ggplot2)
library(dplyr)

# Single panel — theme_dsi()
who_countries |>
  count(who_region) |>
  ggplot(aes(reorder(who_region, n), n)) +
  geom_col(fill = "#0093D5") +
  coord_flip() +
  scale_y_dsi_col() +
  theme_dsi() +
  labs(title = "WHO Member States by region", x = NULL, y = NULL)

# Faceted — theme_dsi_facet()
who_countries |>
  count(who_region, is_pic) |>
  ggplot(aes(reorder(who_region, n), n, fill = is_pic)) +
  geom_col() +
  coord_flip() +
  scale_y_dsi_col() +
  facet_wrap(~ is_pic, labeller = as_labeller(
    c(`TRUE` = "Pacific Island Countries", `FALSE` = "Other Member States")
  )) +
  scale_fill_manual(values = c(`TRUE` = "#0093D5", `FALSE` = "grey70"),
                    guide = "none") +
  theme_dsi_facet() +
  labs(title = "WHO Member States by region and PIC status",
       x = NULL, y = NULL)
```

**[`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
and
[`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)**
— drop-in replacements for
[`scale_y_continuous()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
and
[`scale_x_continuous()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
that remove the default lower expansion, so columns in bar charts sit
flush with the axis instead of floating above it. Pick the one that
matches where you mapped the value:
[`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
when `value` is the `y` aesthetic (including horizontal bars made with
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
— the aesthetic is still `y`), and
[`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
when `value` is the `x` aesthetic (e.g.
`geom_col(aes(value, category))`). Both accept any argument that
`scale_*_continuous()` accepts.

``` r

# Vertical bars
ggplot(mtcars, aes(factor(cyl))) +
  geom_bar(fill = "#0093D5") +
  scale_y_dsi_col() +
  theme_dsi() +
  labs(title = "Cars by cylinder count", x = "Cylinders", y = NULL)
```

**[`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md)**
— one-line setup for `flextable` formatting (booktabs style, bold
headers, paddings). `flextable` (\>= 0.9.0) is optional; install it with
`install.packages("flextable")` before using this helper.

``` r

dsi_flextable_defaults()
```

**[`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md)**
— quick pie charts with automatic percentage labels. DSIR keeps this
helper available for existing scripts and maintains it for compatibility
and bug fixes. New projects can use `ggforma::ggpie()` from
[ggforma](https://github.com/shanlong-who/ggforma).

``` r

df <- data.frame(
  region = c("AFR", "AMR", "EUR", "WPR", "SEAR", "EMR"),
  countries = c(47, 35, 53, 28, 10, 21)
)
DSIR::ggpie(df, "region", "countries", .offset = 1.2)
```

### Utilities

**[`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
/
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)**
— save complete GHO, GHE or SDG observations and query context to a
local RDS file, then compare two extracts offline. Matching uses the
full geographical, temporal and dimension key. Incompatible backends,
query scopes or unit/measure definitions stop the comparison; value
changes and metadata-only changes are reported separately.

``` r

# Repeat exactly the same query later, using the same backend.
old_data <- gho_data("WHS4_100", area = "PHL", backend = "xmart", clean = FALSE)
data_snapshot(old_data, file = "snapshots/gho_old.rds")

new_data <- gho_data("WHS4_100", area = "PHL", backend = "xmart", clean = FALSE)
data_snapshot(new_data, file = "snapshots/gho_new.rds")

result <- compare_snapshots("snapshots/gho_old.rds", "snapshots/gho_new.rds")
result$summary
result$modified
```

Existing files are protected by default. For locally filtered or
imported data, declare the complete `scope`; raw GHO data are preferred
to the default 15-column cleaned output. For GHE use
[`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md)
directly, and for SDG use `sdg_data(..., clean = FALSE)`. A provider
timestamp, retrieval time, UTC snapshot creation time and latest
observation year are different concepts. Differences between extracts do
not establish when or why WHO revised data. See the [offline snapshot
tutorial](https://shanlong-who.github.io/DSIR/articles/data-snapshots.md)
for a reproducible simulation and the full comparison contract. The
existing
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
expression cache remains available.

**[`geomean()`](https://shanlong-who.github.io/DSIR/reference/geomean.md)**
— geometric mean, with optional weights. Useful for aggregating
ratio-based health indicators where the composite is multiplicative —
e.g. UHC service-coverage tracers.

``` r

geomean(c(0.6, 0.8, 0.95))                      # ~0.772
geomean(c(0.6, 0.8, 0.95), w = c(2, 1, 1))      # weighted version
```

**[`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md)** —
average annual rate of reduction, the standard WHO / UNICEF metric for
tracking progress in declining indicators (maternal / child mortality,
premature NCD mortality, stunting). Fits an OLS line to `log(value)`
against `year` (the UNICEF-standard method; an endpoint-only method is
also available). Positive values mean the indicator is declining;
multiply by 100 to compare with published tables.

``` r

years  <- 2000:2015
values <- 100 * (1 - 0.024) ^ (years - 2000)
aarr(years, values)                             # 0.024 = 2.4%/yr decline
aarr(years, values, method = "endpoint")        # first/last years only

# Trend and 95% confidence limits as percentages: 3.94, 2.51, 5.35
100 * aarr(2019:2023, c(100, 94, 93, 87, 85), ci = TRUE)

# Slots into a grouped summarise() on cleaned indicator data
gho_data("NCDMORT3070", area = wpro_cty, dim1 = "SEX_BTSX") |>
  dplyr::summarise(aarr = aarr(year, value_num), .by = iso3)
```

Use one value per year for a regression interval. With two distinct
years the point estimate is available and both limits are missing. With
three or more, the limits describe the fitted trend under the usual
linear-model assumptions. Annual estimate uncertainty and serial
correlation are outside this calculation. Use `conf_level` to change the
default 95% level.

### WHO GHO API

**Check availability before downloading.** The public GHO directory
contains many indicators but any one of them may not cover the countries
or years you need. Three lightweight helpers ask the server what is
available without transferring observations:

``` r

# Yes / no for a given indicator + filter (TRUE / FALSE / NA on failure)
gho_has_data("WHOSIS_000001", area = "FRA")

# Row count the same filter would return — useful for sizing a download
gho_count("WHOSIS_000001", area = wpro_cty)

# Per-country year coverage and observation counts
gho_coverage("WHOSIS_000001", area = c("FRA", "DEU", "JPN"))
```

**Check an indicator’s timestamp (experimental).**
[`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)
requests the latest non-missing observation timestamp across all
locations, years and dimensions. It follows the same backend selection
rules as
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md):
an explicit `backend` overrides `DSIR.who_backend`, with `"auto"` as the
default when neither is set. Missing timestamps or failed requests do
not trigger fallback; automatic selection checks observation
availability first.

``` r

gho_last_updated("WHS4_100")
gho_last_updated("WHS4_100", backend = "xmart")
gho_last_updated("WHS4_100", backend = "xmart", diagnostics = TRUE)

# Optional sequential queries for a small set of indicators.
codes <- c("WHS4_100", "NCDMORT3070")
updates <- lapply(codes, gho_last_updated, backend = "legacy")
do.call(rbind, updates)
```

The `updated` character column preserves the source timestamp, including
any offset or unspecified time zone. `timestamp_field` identifies `Date`
(legacy) or `Sys_CommitDateUtc` (xMart); neither is a formal publication
date or the latest observation year. Each result has one row, with
`status = "ok"`, `"not_available"` (no timestamp supplied), or
`"failed"` (lookup, request or response validation failed). `checked_at`
is the UTC query start time. Whole-catalog queries can take considerable
time because each indicator needs a date request and transient failures
are retried.

`diagnostics = TRUE` appends `reason`, `stage`, `http_status`,
`timestamp_kind`, `provider_route` and `provider_indicator`; the default
eight columns stay unchanged. `directory_not_listed` means a
successfully read directory does not list the code, rather than proving
it invalid. `http_error` and `request_failed` identify HTTP and
connection failures; `timestamp_field_missing` and `timestamp_missing`
identify a missing field and a response with no non-missing timestamp.
Diagnostics make no extra requests and do not suppress warnings or
switch backends.

xMart’s `Sys_CommitDateUtc` records a system commit that can reflect
data processing. DSIR has not established that legacy `Date` records an
official modification or publication date. Shared timestamps do not
prove that several indicators’ values changed together. `checked_at` is
the UTC check start, not a source modification or observation retrieval
time. Use
[`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
and
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
to detect actual differences between retrieved observations.

**Fetch and clean.** The typical workflow is **search → fetch → clean**:

[`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md)
searches xMart when `backend = "auto"`. Keyword searches cannot
establish that an individual indicator is absent, so they do not switch
catalogs. Set `backend = "both"` to search both directories by exact
code or by name. Shared codes retain the names from both providers,
xMart first. Use the selected row’s backend to download observations.
Select `backend = "legacy"` for legacy-only codes. If a legacy GHO
request fails, it searches the bundled legacy catalog and warns with its
collection date. `attr(result, "catalog_snapshot")` records the
snapshot’s source and UTC collection time. The snapshot may omit new
codes or contain outdated names; it does not confirm that observations
are available. Successful empty searches do not trigger fallback. xMart
never uses the legacy snapshot. Search matches names literally: use
`"UHC service coverage"`, not the abbreviation `"UHC SCI"`, to find
names containing those words.

``` r

# Look up an existing code in both directories
gho_indicators("SDGSUICIDE", backend = "both")
gho_indicators("MH_6", backend = "both")

# Search indicators by keyword
gho_indicators("mortality")

# Discover available dimensions for an indicator
gho_dimensions("NCDMORT3070")
gho_dimensions("NCDMORT3070", dimension = "Dim1")

# Fetch country-level data
gho_data("NCDMORT3070", spatial_type = "country")

# Fetch with area and year filters
gho_data(
  indicator = "WHOSIS_000001",
  area      = wpro_cty,
  year_from = 2015
)

# Filter breakdown dimensions server-side — e.g. keep only the
# both-sexes rows instead of downloading every stratum. Use
# gho_dimensions() to discover the values available for an indicator.
gho_data("NCDMORT3070", spatial_type = "country", dim1 = "SEX_BTSX")

# Tidy the raw GHO response
raw <- gho_data("NCDMORT3070", spatial_type = "country", area = wpro_cty, clean = FALSE)
gho_clean(raw)
```

By default,
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
produces the **unified DSIR cleaned-indicator schema** — the same
15-column shape produced by
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md),
so GHO and SDG output can be combined directly with
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
(see below). Output columns: `source`, `id`, `indicator`, `location`,
`iso3`, `location_name`, `year`, `value`, `value_num`, `low`, `high`,
`series`, `dim1`–`dim3`. Source columns missing from the raw response
(e.g. `Low` / `High` for indicators without confidence intervals) are
filled with typed `NA`.

To show what each GHO dimension means, set `keep_dimensions = TRUE`. The
additional `dim1_type`, `dim2_type`, and `dim3_type` columns come
directly from each observation. Their meaning can vary between rows: for
financial hardship, `dim1_type` can be `WEALTHQUINTILE`,
`FINANCIALHARDSHIPCOMPONENT`, or `DEMOGRAPHIC`, among others.

``` r

raw <- gho_data("FINANCIALHARDSHIP_PROPORTIONOFPOP", area = "PHL",
                backend = "legacy", clean = FALSE)
gho_detailed <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
gho_detailed |>
  dplyr::select(provider, iso3, year, value_num, dim1_type, dim1, dim2_type, dim2)
```

As verified on 2026-10-06, this financial-hardship code is absent from
the public xMart directory. The example fixes the legacy provider
explicitly. The UN SDG workflow below remains separate.

`keep_metadata = TRUE` also preserves the retrieval `provider`,
observation identifier, source code and type, spatial/time types, parent
location, update timestamp, time interval, and comments. Comments are
stored in the `footnotes` list-column. No dimension type or unit is
inferred from an indicator name or code prefix. Both options default to
`FALSE`.

### UN SDG API

Same pattern as GHO: **search → fetch → clean**.

[`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md)
queries the update timestamp of the **whole database**:

``` r

sdg_last_updated()
```

It returns the same columns and status values as
[`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md),
with `scope = "database"` and missing `indicator` and `backend` fields.
The UN endpoint accepts no indicator or series filter, so this date does
not mean that every indicator changed then. Series release codes and
metadata-document update dates are not data update timestamps. Source
time zones are preserved; an unspecified time zone is not assumed to be
UTC.

``` r

# Browse goals, targets, indicators, and geographic areas
sdg_goals()
sdg_targets()
sdg_indicators()
sdg_areas()

# Search indicators by keyword — AND semantics, case-insensitive
# substring match on the indicator description (client-side filter)
sdg_indicators("mortality")
sdg_indicators("mortality cancer")
sdg_indicators(c("maternal", "mortality"))

# Fetch indicator data — `area` accepts ISO3 codes (converted internally)
# or UN M49 numeric codes. ISO3 lets DSIR's regional vectors be passed
# directly, the same way they work with the GHO client.
sdg_data("3.2.1", area = "PHL", year_from = 2015, year_to = 2023)
sdg_data("3.4.1", area = wpro_cty)

# M49 also works (e.g. when copy-pasting codes from sdg_areas())
sdg_data("3.2.1", area = "608", year_from = 2015, year_to = 2023)

# Tidy the SDG response
raw <- sdg_data("3.2.1", area = "PHL", clean = FALSE)
sdg_clean(raw)
```

By default,
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
produces the same **unified 15-column schema** as
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md):
`source`, `id`, `indicator`, `location`, `iso3`, `location_name`,
`year`, `value`, `value_num`, `low`, `high`, `series`, `dim1`–`dim3`.
SDG-side fields populate `id` (the indicator code, e.g. `"3.4.1"`),
`indicator` (the human-readable series description), `location` (UN M49
numeric code), `iso3` (via `who_areas`, with `NA` for aggregates and
unmatched codes), `location_name`, and `series`. The GHO-only
`dim1`–`dim3` columns are `NA` for SDG rows. `value` is kept as
character to preserve non-numeric entries (`"<0.1"`, aggregate notes);
`value_num` is the numeric coercion (`NA` where coercion fails).

**Preserving SDG dimensions.** `sdg_data(clean = FALSE)` retains named
breakdowns inside `raw$dimensions`. They do not map to GHO’s three
dimension positions. Use `keep_dimensions = TRUE` to append all observed
SDG dimensions as character columns such as `dim_age`, `dim_sex`, and
`dim_quantile`. Missing values remain `NA`. The default 15-column output
omits these breakdowns, so select the required strata first when using
the compact format. Use `keep_metadata = TRUE` to also retain units,
nature, and other attributes as `attr_*` columns.

``` r

raw <- sdg_data("3.8.2", area = "PHL", clean = FALSE)
unique(raw$dimensions) # Inspect actual dimension names and codes
financial_hardship <- sdg_clean(
  raw, keep_dimensions = TRUE, keep_metadata = TRUE
)

# National total: use the exact UN names and codes, not GHO codes.
# Series and dimension filters run locally after all pages are fetched.
national <- sdg_data(
  "3.8.2", area = "PHL",
  series = "SH_OOP_XPD_EARNNET40",
  dimensions = list(
    Age = "ALLAGE", Location = "ALLAREA", Sex = "BOTHSEX",
    Quantile = "_T", Type_of_household = "_T"
  ),
  keep_dimensions = TRUE
)
```

**Discovering dimension codes and labels.** This reads official series
metadata without downloading the observation table:

``` r

codebook <- sdg_dimensions("3.8.2", include_attributes = TRUE)
codebook |>
  dplyr::select(series, kind, dimension, code, label, sdmx)
```

The codebook keeps series separate and distinguishes dimensions from
attributes such as units. Use `code`, not the alternative `sdmx` code,
in `dimensions` filters. A listed category does not guarantee that it
occurs in every country’s observations.

**Keeping source context.** With `keep_metadata = TRUE`, the SDG cleaner
appends attributes (e.g. `attr_units`, `attr_nature`), `data_source`,
time detail/coverage, base period, value type, and the geographic
information URL. All footnotes and linked indicator, goal, and target
codes are preserved in list-columns. This makes no additional network
requests. For example:

``` r

financial_hardship |>
  dplyr::select(dplyr::any_of(c(
    "iso3", "year", "value_num", "attr_units", "attr_nature", "data_source"
  )))
head(financial_hardship$footnotes, 1L) # Every note for the first observation
```

Use [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) (or
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md))
to preserve these list-columns when saving results. CSV requires an
explicit choice of how to represent multiple notes or links in one cell.

**Complete downloads.**
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
checks declared page numbers, page counts, and total row counts before
applying local filters. Inconsistent counts, an unexpected empty page,
or a later request failure produce a warning and no rows; partial
observations are not returned. Counts not supplied by the API cannot be
checked.
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
retains these warnings and accepts the same `series` and `dimensions`
filters. Without filters, its counts include all population strata
within each location and series.

For SDG 3.8.2, the UN catalogue checked on 2026-09-30 publishes the
2025-definition series `SH_OOP_XPD_EARNNET40`. GHO’s
`FINANCIALHARDSHIP_PROPORTIONOFPOP` also contains total, large, and
impoverishing expenditure components in `Dim1`; these components are not
separate series in that UN catalogue. Do not treat every GHO row as the
SDG national total or infer missing UN component rows. See the [WHO
definition and
components](https://www.who.int/data/gho/indicator-metadata-registry/imr-details/376)
and the [UN series
catalogue](https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Indicator/3.8.2/Series/List).

### Combining GHO and SDG output

Because both cleaners produce the same schema, you can stack their
output with
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
and use the `source` column to keep track of where each row came from:

``` r

gho <- gho_data("NCDMORT3070", area = wpro_cty)
sdg <- sdg_data("3.4.1",        area = wpro_cty)
bind_indicators(gho, sdg)
```

Additional columns, including the named dimensions retained by
`keep_dimensions = TRUE`, are preserved by
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md).
Inputs without a given column receive typed missing values. Binding does
not harmonise dimension codes or indicator definitions across the two
sources.

**Exploring series.** A single SDG indicator often contains several
series — for example different vaccines, sex strata, or causes of death
— each with its own country / year coverage.
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
summarises the year range and observation count per `(location, series)`
so you can see what is available before deciding which series to
analyse.

``` r

# 3.b.1 (vaccine coverage) is published as four separate series
cov <- sdg_coverage("3.b.1", area = c("156", "608"))
print(cov)
dsir_metadata(cov)$result
```

All three coverage helpers count distinct observed years in `n_years`
and matching source records in `n_obs`, including records with a missing
estimate. A completed query with zero matches prints
`No matching observations`. Failed or incomplete queries return an empty
typed table with `dsir_metadata(cov)$result$complete` set to `FALSE`.
Only a completed query can establish absence within its selection.

[`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md)
keeps its 16-column long table by default. Use `clean = TRUE` for the
15-column DSIR schema. Add `keep_dimensions = TRUE` for the 23-column
table with units, population and cause hierarchy. This option requires
cleaning. To format displayed estimates, set `label_digits = 1` with
`label_last = TRUE` or `repel = TRUE` in a DSIR plot, or with
`repel = TRUE` in a DSIR map.

GHO-style `has_data()` /
[`count()`](https://dplyr.tidyverse.org/reference/count.html) helpers
are intentionally not provided for SDG because SDG data is generally
complete enough that pre-flight checks add little value.

### WHO backend selection (0.13.0)

GHO defaults to `backend = "auto"`, preferring the public xMart API at
`https://xmart-api-public.who.int`. Before filtering, automatic
indicator queries read its directory and make a bounded availability
request (at most one row) for the entire indicator. The same selection
rules apply to data, counts, availability, coverage, dimension discovery
and update timestamps:

| xMart result | Automatic behavior |
|----|----|
| Exact code absent from a successfully read, non-empty directory | Try legacy, with a warning |
| Verified zero observations for the entire indicator | Try legacy, with a warning |
| Indicator has observations, but requested filters match none | Keep the valid empty xMart result |
| HTTP, transport, parsing, schema or route failure | Report failure; do not switch |
| Only some countries or years are available | Return xMart coverage; do not fill gaps from legacy |

Fallback preserves known WHO ISO3/region codes and year filters. Named
dimensions, positional `dim1`-`dim3` filters and M49/native geography
codes block fallback because equivalent filters have not been
established. Dimension discovery can fall back only for `SpatialDim`,
`SpatialDimType`, `TimeDim` and `TimeDimType`. Blocked fallback warns
and returns empty/NA without dropping filters. Use an explicit backend
with its native conventions in these cases.

Each automatic result records the actual backend,
`requested_backend = "auto"` and any `fallback_reason` in
`attr(result, "who_provenance")`; this also applies to scalar counts and
availability results. Raw observations retain `Provider`. No result
combines providers. Decisions are checked afresh on subsequent calls.
Pin a backend for repeated analysis, since provider coverage and
published estimates may change. The 15-column default of
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
is unchanged.

``` r

gho_indicators('mortality', backend = 'xmart')
gho_dimensions('NCDMORT3070', 'DIM_SEX', backend = 'xmart')
ncd <- gho_data('NCDMORT3070', area = 'PHL', year_from = 2020,
                year_to = 2021, dimensions = list(DIM_SEX = 'TOTAL'),
                backend = 'xmart', clean = FALSE)
gho_clean(ncd, keep_dimensions = TRUE, keep_metadata = TRUE)
```

Named dimensions carry their meaning directly (`dim_sex`, `dim_age`,
etc.). For wide xMart tables, `Dim1`-`Dim3` follow the source table
dimension schema, ordered by sex, age, then other names. This may differ
from old positional breakdowns. The legacy sex codes and `AGEGROUP_` age
namespace remain supported in positional filters. Named filters retain
exact native source codes. Prefer named filters when updating analyses.

Migration checks on 2026-10-06 matched 18 observations per indicator
across France, Japan and the Philippines in 2020-2021. `NCDMORT3070`
values and bounds agreed exactly. `WHOSIS_000001` and `MDG_0000000001`
values and bounds differed after matching dimension codes; rounding
alone did not explain all differences. DSIR preserves each provider’s
published estimates. Record the provider and retrieval date when
comparing historical analyses. Raw observations have a `Provider` column
and a `who_provenance` attribute. `gho_clean(keep_metadata = TRUE)`
retains row-level origin as `provider`, which survives
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md).
Unknown imported origins remain `NA`. Missing indicator labels are
resolved with the recorded backend, even when the session option has
changed since retrieval.

Failures warn and return empty results without switching providers.
Reference lookups use a ten-minute memory cache. No keys, startup
requests or disk cache are required. Selection follows: explicit
`backend` argument, then the `DSIR.who_backend` option, then `"auto"`.
An argument never changes the session option. To choose a session
default once, use `options(DSIR.who_backend = "xmart")`. Other advanced
settings are `DSIR.who_base_url` (xMart HTTPS origin),
`DSIR.who_page_size` and `DSIR.who_max_rows`. Use
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
to save a reproducible pull explicitly.

An absent xMart directory code produces a warning. For legacy HTTP 404
responses, DSIR checks the exact code in its directory before reporting
absence. Successful observation queries with no matching rows give an
informational message:
[`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md)
returns `FALSE`,
[`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)
returns `0L`, and data/coverage queries return empty tables. Failed
requests or malformed responses warn; availability and count queries
return `NA`, never `FALSE` or zero.

If xMart redirects a query to an HTML error page, DSIR retries within
its three-attempt limit and warns if the service still does not return
JSON. An empty result accompanied by this warning is a failed request,
not evidence that no matching indicators or observations exist. Retry
later. To use the separate legacy GHO service explicitly for a
comparison or temporary workaround:

``` r

mortality_indicators <- gho_indicators('mortality', backend = 'legacy')
```

The legacy catalog and estimates can differ from xMart. Backend
selection applies to GHO functions; GHE continues to use its xMart
source.

### Global Health Estimates

Explore exact codes, then select a country, year, sex, age, cause and
measure. GHE is a separate module backed by `DEX_CMS/GHE_FULL`. It
returns long data with one row per measure. A download needs at least
one filter and is limited to one million source rows by default.

``` r

ghe_dimensions('sex')
ghe_dimensions('age')
ghe_dimensions('measure')
ghe_causes('diabetes')
ghe_causes('stroke')

# All published ages, sexes and causes for one country/year
phl_all_causes <- ghe_data(area = 'PHL', year = 2023, measure = 'deaths')

# Philippine all-age, both-sex deaths, all causes, 2023
phl_deaths <- ghe_data(area = 'PHL', year = 2023, sex = 'TOTAL',
                       age = 'TOTAL', cause = 0, measure = 'deaths')

# Age-specific death rates by sex
phl_rates <- ghe_data(area = 'PHL', year = 2023,
                      sex = c('FEMALE', 'MALE'), age = 'Y40T44',
                      cause = 0, measure = 'death_rate')
ghe_coverage(area = 'PHL', sex = 'TOTAL', age = 'TOTAL', cause = 0)
ghe_clean(phl_rates, keep_dimensions = TRUE)
```

Counts are persons or years; rates are per 100,000; shares are
percentages. Count uncertainty bounds are retained. Bounds for rates and
shares are absent in the provider and remain missing. All-age rates are
crude rates. Do not sum overlapping ages or cause-hierarchy totals.
`cause_group` is a published group, not an invented parent code.
Discovery lists describe the latest release; verify a selection with
[`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md).
New releases can revise earlier years.

### WHO 2026 standard population

Beginning with DSIR 0.11.0, `who_std_pop` uses the WHO 2026 Standard
Population. Its 18 groups end at `85+`. WHO’s rounded Table 1
percentages sum to 100.02; DSIR normalizes them to 100 and derives a
numeric standard million summing to 1,000,000. No finer split of `0-4`
or `85+` is fabricated.

``` r

who_std_pop
count <- seq_len(nrow(who_std_pop))
population <- rep(10000, nrow(who_std_pop))
age_standardize(count, population, who_std_pop$weight)
```

See the [WHO technical
report](https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/ghe2023_who_standard_population.pdf),
Table 1, page 6 (September 2026). The former 21-row object is replaced;
align observed age groups explicitly before computing a standardized
rate.

## Package maintenance

The [repository maintenance
guide](https://github.com/shanlong-who/DSIR/blob/main/.github/maintenance/repository-hygiene.md)
maps the source modules, documentation sources, data rebuild scripts and
website publication process.

## License

MIT — © 2026 Shanlong Ding
