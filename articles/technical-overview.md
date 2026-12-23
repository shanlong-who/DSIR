# DSIR technical overview

**DSIR**

[![CRAN
status](https://img.shields.io/cran/v/DSIR?color=087F83&label=CRAN)](https://CRAN.R-project.org/package=DSIR)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![Total CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/DSIR)](https://cran.r-project.org/package=DSIR)
[![R-CMD-check](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml)

Find WHO and UN indicators in R, check which countries and years have
comparable data, and turn the results into charts and tables.

**Start here** ·
[English](https://shanlong-who.github.io/DSIR/articles/function-guide.html)
·
[简体中文](https://shanlong-who.github.io/DSIR/zh/articles/function-guide.html)
·
[Français](https://shanlong-who.github.io/DSIR/fr/articles/function-guide.html)
· [Reference](https://shanlong-who.github.io/DSIR/reference/index.html)
· [Changelog](https://shanlong-who.github.io/DSIR/news/index.html)

| English | 简体中文 | Français |
|----|----|----|
| [DSIR Field Kit](https://shanlong-who.github.io/kit/) | [DSIR 实用工具包](https://shanlong-who.github.io/kit/zh/) | [Guide pratique DSIR](https://shanlong-who.github.io/kit/fr/) |
| [194-country atlas](https://shanlong-who.github.io/atlas/) | [194 国卫生指标手册](https://shanlong-who.github.io/atlas/zh/) | [Atlas de 194 pays](https://shanlong-who.github.io/atlas/fr/) |
| [Teaching materials](https://shanlong-who.github.io/teach/) | [教学资料](https://shanlong-who.github.io/teach/zh/) | [Ressources pédagogiques](https://shanlong-who.github.io/teach/fr/) |
| [AI guide](https://shanlong-who.github.io/ai/) | [AI 使用指南](https://shanlong-who.github.io/ai/zh/) | [Guide de l’IA](https://shanlong-who.github.io/ai/fr/) |

![Second-dose measles vaccine coverage in Lao PDR, the Philippines and
Viet Nam from 2022 through 2024. In 2024 the respective values were 54%,
71% and
95%.](https://raw.githubusercontent.com/shanlong-who/DSIR/465ae414042dc98334699148341324ea8b15a48e/pkgdown/mcv2-preview.png)

Second-dose measles vaccine coverage in Lao PDR, the Philippines and
Viet Nam from 2022 through 2024. In 2024 the respective values were 54%,
71% and 95%.

Chart adapted from WHO/UNICEF WUENIC, 2025 revision, via the [UNICEF
Data Warehouse](https://data.unicef.org/resources/dataset/immunization/)
on 19 December 2026 ([CC BY 3.0
IGO](https://creativecommons.org/licenses/by/3.0/igo/)). The example
below queries WHO GHO via xMart. Its estimates may differ.

## Install DSIR

DSIR 1.0.0 is available on
[CRAN](https://CRAN.R-project.org/package=DSIR). Use R 4.1 or later to
install or update the package.

``` r

install.packages("DSIR")
```

**Install DSIR 1.1.2 from GitHub for all examples.** CRAN 1.0.0 supports
the chart below. Version 1.1.0 introduced projections and target
assessment. Version 1.1.1 added data checks, sensitivity analysis and
reporting tools. Version 1.1.2 adds exact years for GHO and SDG and
batch downloads for GHE and SDG. Run the following block in a fresh R
session. Replace `@v1.1.2` with `@main` for the latest development
version.

``` r

if (!requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes")
}
remotes::install_github("shanlong-who/DSIR@v1.1.2", upgrade = "never")
packageVersion("DSIR")
```

### First result without internet access

Start a fresh R session after installation. Look up Lao PDR, the
Philippines and Viet Nam.

``` r

library(DSIR)
packageVersion("DSIR")
iso3_to_region(c("LAO", "PHL", "VNM"))
# [1] "WPR" "WPR" "WPR"
```

Use `wpro_cty` for the **28 Western Pacific Member States**. Use
`subset(who_areas, who_region == "WPR")` for the **38 countries and
areas**. Choose the roster before checking coverage.

### Draw the chart with WHO data

Request second-dose measles vaccine coverage (MCV2) from the WHO Global
Health Observatory (GHO). The example checks the requested country-years
before it draws the trend.

``` r

library(DSIR)
countries <- c("PHL", "LAO", "VNM")
x <- gho_data("MCV2", area = countries, backend = "xmart",
              year_from = 2022, year_to = 2024,
              keep_dimensions = TRUE, keep_metadata = TRUE)
coverage <- dsir_check_coverage(x, countries, 2022:2024)
print(coverage[, c("iso3", "year", "status")])
if (nrow(coverage) != length(countries) * 3L || !all(coverage$status %in% "observed")) {
  stop("Review missing or unexpected country-years before plotting.")
}
p <- plot(x, type = "trend", label_last = TRUE,
          title = "Second dose of measles vaccine (MCV2)", ylab = "Coverage (%)")
p
dsir_citation(x)
```

On 13 December 2026 the query returned nine observed country-years. Live
data can change. If the check stops, review the request warnings,
dimensions and coverage table. A failed request or a missing observation
should never become a zero. Check `dsir_metadata(x)$sources` before
citing a result.

## Choose a task

| I want to… | Start with |
|----|----|
| Search indicators and confirm availability | [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md), [`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md) and [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md) in the [GHO and GHE guide](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.html) |
| Get WHO Global Health Estimates (GHE) | [`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md) and [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md) for a cause, age, sex and measure |
| Find a UN SDG series | [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md), [`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md) and [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md) in the [function guide](https://shanlong-who.github.io/DSIR/articles/function-guide.html) |
| Compare countries | [`dsir_profile()`](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md) and [`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md) in the [country trend matrix](https://shanlong-who.github.io/DSIR/articles/country-trend-matrix.html) |
| Study mortality | [`life_table()`](https://shanlong-who.github.io/DSIR/reference/life_table.md), [`age_standardize()`](https://shanlong-who.github.io/DSIR/reference/age_standardize.md) and `who_std_pop` |
| Make charts, maps and tables | [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md), [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md) and [`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md) in the [reference](https://shanlong-who.github.io/DSIR/reference/index.html) |
| Track source revisions | [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md) and [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md) in the [snapshot guide](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html) |
| Assess targets and compare scenarios or editions | [`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md), [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md), [`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md) and [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md) in the [1.1.1 tutorial](https://shanlong-who.github.io/DSIR/articles/projections.md) |
| Work offline or resume a batch | [GHO cache and checkpoints](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html#offline-gho) |
| Cite the data behind a report | `dsir_citation(x)` or `dsir_citation(batch, format = "table")` |

A catalog match establishes that a series is listed. Check whether
observations exist for the requested years and population. Keep WHO
estimates separate from registered counts and check definitions before
combining sources.

Example · Read a life table

![Illustrative survival curve for a hypothetical cohort of 100,000
births, calculated from age-specific mortality
rates.](https://raw.githubusercontent.com/shanlong-who/DSIR/f9356320c2ceeee989dfd75bad42ebf1786dea34/man/figures/readme-life.png)

Illustrative survival curve for a hypothetical cohort of 100,000 births,
calculated from age-specific mortality rates.

These hypothetical rates come from
[`?life_table`](https://shanlong-who.github.io/DSIR/reference/life_table.md).
Each point shows survivors at the start of an age interval. The final
interval is open-ended.

    library(DSIR)
    age <- c(0, 1, seq(5, 85, by = 5))
    mx <- c(0.0200, 0.0010, 0.0004, 0.0003, 0.0005, 0.0007, 0.0009,
            0.0012, 0.0016, 0.0022, 0.0032, 0.0048, 0.0075, 0.0120,
            0.0190, 0.0310, 0.0520, 0.0860, 0.1500)
    lt <- life_table(age, mx)
    lt[, c("age", "lx")]

## Worked examples for 1.0.0

Run the blocks within each example in order. The `dsir_data` class, 15
core columns and core retrieval metadata are stable. Maps, provider
timestamps, official release checks and method-specific metadata remain
experimental. Online examples depend on the source service and may take
time.

In the R help pages, examples that contact WHO or the UN run
interactively. For a scripted run, set `DSIR_RUN_LIVE_TESTS=true` in
that process before calling
[`example()`](https://rdrr.io/r/utils/example.html). Local examples work
offline.

**Upgrading from 0.15.0.** Existing queries need no new arguments. Check
retrieval status before using empty tables. Invalid indicator identities
and conflicting page counts now cause the download to fail. For maps,
`download = "allow"` can check for updated boundaries. Use
`download = "never"` with a complete local map cache for offline work.
Keep the GHO observation cache separate from the map cache.

Batch downloads, metadata and raw GHO cleaning

**Exact years and batches in 1.1.2.** Use `year = 2024` or
`year = c(2015, 2024)` by name. Use `year_from` and/or `year_to`
separately for ranges. Positional arguments in older scripts keep their
original meaning. Check for overlapping causes and shared SDG series
before adding values across items.

**Batch download.** Select an Excel workbook with an `indicator_code`
column. Check the status before retrying.

``` r

library(DSIR)
library(readxl)
inventory <- read_excel(file.choose())
wpr <- subset(who_areas, who_region == "WPR")$iso3
batch <- gho_download(inventory, area = wpr, backend = "legacy")
batch$status
batch <- gho_download(batch)  # Retry failed requests only
names(batch$items)

deaths <- ghe_download(c(0, 10), area = "PHL", year = 2021,
                       sex = "TOTAL", age = "TOTAL", measure = "deaths")
child <- sdg_download(c("3.2.1", "3.2.2"), area = "PHL", year = c(2015, 2024))
deaths$status
child$status
```

**SDG metadata.** A series may link to several indicators. Within one
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
query, DSIR keeps each observation once. The cleaned `id` uses the first
linked code in source order matching the request, or the first link if
no match is available. Keep `indicator_codes` to inspect all links. Save
with [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) to preserve the
object class and metadata.

``` r

library(DSIR)
x <- sdg_data("3.2.1", area = "PHL", keep_dimensions = TRUE, keep_metadata = TRUE)
print(x)
summary(x)
head(x$indicator_codes)
```

``` r

# Inspect an already retrieved table; these calls do not access the network.
dsir_metadata(x)$sources
dsir_metadata(x)$query
dsir_metadata(x)$result
```

**GHO cleaning.** Start with a fresh raw GHO response. Keep the
dimensions and provenance. Inspect the original units before
transforming values.

``` r

library(DSIR)
library(dplyr)

# Use raw observations retrieved with clean = FALSE.
data.raw <- gho_data("MCV2", area = c("PHL", "LAO", "VNM"),
                     backend = "xmart", year_from = 2022, year_to = 2024,
                     clean = FALSE)
data.clean <- gho_clean(data.raw, keep_dimensions = TRUE, keep_metadata = TRUE)
summary(data.clean)
dsir_metadata(data.clean)$provenance
dsir_metadata(data.clean)$sources
dsir_metadata(data.clean)$cleaning

data.flagged <- data.clean %>% mutate(flag.high = value_num > 90)
data.changed <- data.clean %>% mutate(value_num = value_num / 100)
dsir_metadata(data.changed)$processing

# Ordinary tibble output retains acquisition and cleaning attributes.
data.table <- gho_clean(data.raw, output = "tibble")
data.s3 <- as_dsir_data(data.table)
```

Use a time series for one country or compare the same year across
countries. For stratified series, retain the relevant dimensions and
check the age and sex groups first.

``` r

plot(data.clean, country = "PHL")
plot(data.clean, year = 2023, repel = TRUE)
```

**Offline catalogs.** Inspect bundled directories and their scope.

``` r

library(DSIR)
table(gho_catalog$backend)
sdg_catalog[sdg_catalog$goal == "3", c("code", "description")]
ghe_catalog[ghe_catalog$kind == "measure", c("code", "label", "unit")]
dsir_metadata(gho_catalog)$sources
dsir_metadata(sdg_catalog)$catalog_version
dsir_metadata(ghe_catalog)$scope
```

Maps · Check polygons, point coordinates and coverage

![MCV2 point map for 2024. The inset flags a reported centre outside the
Western Pacific view for
review.](https://raw.githubusercontent.com/shanlong-who/DSIR/f9356320c2ceeee989dfd75bad42ebf1786dea34/man/figures/readme-map2.png)

MCV2 point map for 2024. The inset flags a reported centre outside the
Western Pacific view for review.

The point example below uses WHO centre coordinates. The inset flags
**KIR** because the supplied coordinates fall outside the regional view.
Treat this as a source-quality check. Verify the location before using
the map in a report.

**Polygons.** Install `sf`. Select one observation per area for the same
year. The first request allows a download and the second uses the cache.
Detailed boundaries can be large. By default an allowed download checks
for updates after seven days.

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

**Template for your own files.** Supply `analysis` and `borders` with
matching keys before running this block.

``` r

# Ordinary tables can use any character/factor area key and supplied sf polygons.
# analysis has columns area_code, rate and unit; borders has area_code and geometry.
map <- dsir_map(analysis, value = "rate", country = "area_code",
                boundaries = borders, boundary_key = "area_code")
```

Use `repair = TRUE` only for supplied geometry you have permission to
modify. WHO boundary data must remain unmodified. DSIR never repairs
downloaded or cached WHO boundaries. Empty Philippine geometry was
encountered during development. Verify polygon availability before
mapping. Missing estimates appear in grey. Missing or invalid boundaries
cause an error.

**Point map.** This requests centres for the Member State selection.
Check the outlier records. Map metadata describes the inputs at creation
and does not track later ggplot edits.

``` r

library(DSIR)
library(ggplot2)
mcv2 <- gho_data("MCV2", "country", wpro_cty, year = 2024,
                backend = "xmart")
map <- dsir_map(mcv2, year = 2024, type = "point", download = "allow")
map <- map + labs(title = "MCV2 coverage in the Western Pacific") +
  guides(fill = guide_colourbar(title = "Coverage (%)"),
         colour = guide_colourbar(title = "Coverage (%)")) +
  theme(plot.title.position = "plot", plot.caption.position = "plot")
map
dsir_metadata(map)$boundaries$outliers
```

**Spatial audit.** Check all 38 countries and areas separately. An
unverified location still needs review.

``` r

audit <- dsir_map_status(region = "WPR", type = "both")
audit[!is.na(audit$issue), ]
```

Country codes, Member States and area lookups

``` r

library(DSIR)
library(dplyr)

who_countries

# Filter Member States in the Western Pacific Region
who_countries %>%
  filter(who_region == "WPR") %>%
  select(iso3, name_short, is_pic)
```

``` r

wpro_cty   # 28 Western Pacific Member States (since May 2025)
afro_cty   # 47 African Region Member States
amro_cty   # 35 Region of the Americas Member States
searo_cty  # 10 South-East Asia Region Member States
euro_cty   # 53 European Region Member States
emro_cty   # 21 Eastern Mediterranean Region Member States
pic_cty    # 14 Pacific Island Country Member States (subset of WPR)
```

``` r

iso3_to_region("phl")                          # "WPR"
iso3_to_region(c("PHL", "FRA", "ZAF", "XYZ"))  # "WPR" "EUR" "AFR" NA
```

``` r

iso3_to_m49("PHL")                             # "608"
iso3_to_m49(c("PHL", "FRA", "JPN"))            # "608" "250" "392"
iso3_to_m49(c("PRI", "PHL"))                   # NA "608"

m49_to_iso3(c("608", "250", "392"))            # "PHL" "FRA" "JPN"
m49_to_iso3(c("076", "76"))                    # "BRA" "BRA"
m49_to_iso3("900")                             # NA  (world aggregate)
```

Plot themes, scales and table defaults

For tables, install the optional `flextable` package (0.9.0 or later).
The defaults apply to subsequent flextables in the current R session.

``` r

library(DSIR)
library(ggplot2)
library(dplyr)

# Single panel — theme_dsi()
who_countries %>%
  count(who_region) %>%
  ggplot(aes(reorder(who_region, n), n)) +
  geom_col(fill = "#0093D5") +
  coord_flip() +
  scale_y_dsi_col() +
  theme_dsi() +
  labs(title = "WHO Member States by region", x = NULL, y = NULL)

# Faceted — theme_dsi_facet()
who_countries %>%
  count(who_region, is_pic) %>%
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

``` r

# Vertical bars
ggplot(mtcars, aes(factor(cyl))) +
  geom_bar(fill = "#0093D5") +
  scale_y_dsi_col() +
  theme_dsi() +
  labs(title = "Cars by cylinder count", x = "Cylinders", y = NULL)
```

``` r

dsi_flextable_defaults()
```

``` r

df <- data.frame(
  region = c("AFR", "AMR", "EUR", "WPR", "SEAR", "EMR"),
  countries = c(47, 35, 53, 28, 10, 21)
)
DSIR::ggpie(df, "region", "countries", .offset = 1.2)
```

Compare snapshots and calculate trends

Keep the backend, filters and definitions fixed. Run the second
retrieval later to detect revisions. For an average annual rate of
reduction, use one positive value per year.

``` r

library(DSIR)
library(dplyr)
dir.create("snapshots", showWarnings = FALSE)
# Repeat exactly the same query later, using the same backend.
old_data <- gho_data("WHS4_100", area = "PHL", backend = "xmart", clean = FALSE)
data_snapshot(old_data, file = "snapshots/gho_old.rds")

new_data <- gho_data("WHS4_100", area = "PHL", backend = "xmart", clean = FALSE)
data_snapshot(new_data, file = "snapshots/gho_new.rds")

result <- compare_snapshots("snapshots/gho_old.rds", "snapshots/gho_new.rds")
result$summary
result$modified
```

``` r

library(DSIR)
geomean(c(0.6, 0.8, 0.95))                      # ~0.770
geomean(c(0.6, 0.8, 0.95), w = c(2, 1, 1))      # weighted version
```

``` r

years  <- 2000:2015
values <- 100 * (1 - 0.024) ^ (years - 2000)
aarr(years, values)                             # 0.024 = 2.4%/yr decline
aarr(years, values, method = "endpoint")        # first/last years only

# Trend and 95% confidence limits as percentages: 3.94, 2.51, 5.35
100 * aarr(2019:2023, c(100, 94, 93, 87, 85), ci = TRUE)

# Slots into a grouped summarise() on cleaned indicator data
gho_data("NCDMORT3070", area = wpro_cty, dim1 = "SEX_BTSX") %>%
  dplyr::summarise(aarr = aarr(year, value_num), .by = iso3)
```

GHO · Availability, update dates and dimensions

For annual country estimates, `backend = "auto"` prefers legacy for TB
incidence, MCV2, DTP3 and neonatal, infant and under-five mortality.
This requires country scope or known ISO3 country codes and no dimension
filters. Other queries start with xMart. A filtered empty result,
incomplete coverage or a failed request never triggers a switch. Pin the
backend for comparisons and retain dimensions to check for multiple
strata per country-year.

Provider timestamps record activity in a system. They cannot identify a
publication edition. To compare supported estimates with an official
source, use `check_freshness = TRUE`. To read a supported edition
directly, use the experimental `backend = "release"` with
`release = "gtb-2026"` for TB incidence or `release = "wuenic-2025"` for
MCV2 and DTP3. See [provider selection and release
examples](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.html).

``` r

library(DSIR)
library(dplyr)
# Yes / no for a given indicator + filter (TRUE / FALSE / NA on failure)
gho_has_data("WHOSIS_000001", area = "FRA")

# Row count the same filter would return — useful for sizing a download
gho_count("WHOSIS_000001", area = wpro_cty)

# Per-country year coverage and observation counts
gho_coverage("WHOSIS_000001", area = c("FRA", "DEU", "JPN"))
```

``` r

gho_last_updated("WHS4_100")
gho_last_updated("WHS4_100", backend = "xmart")
gho_last_updated("WHS4_100", backend = "xmart", diagnostics = TRUE)

# Optional sequential queries for a small set of indicators.
codes <- c("WHS4_100", "NCDMORT3070")
updates <- lapply(codes, gho_last_updated, backend = "legacy")
do.call(rbind, updates)
```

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

``` r

raw <- gho_data("FINANCIALHARDSHIP_PROPORTIONOFPOP", area = "PHL",
                backend = "legacy", clean = FALSE)
gho_detailed <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
gho_detailed %>%
  dplyr::select(provider, iso3, year, value_num, dim1_type, dim1, dim2_type, dim2)
```

SDG · Series, population groups and coverage

A database timestamp describes the database as a whole. Check
series-specific years, units and dimensions separately. The same
indicator can contain several series.

``` r

library(DSIR)
library(dplyr)
sdg_last_updated()
```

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

``` r

codebook <- sdg_dimensions("3.8.2", include_attributes = TRUE)
codebook %>%
  dplyr::select(series, kind, dimension, code, label, sdmx)
```

``` r

financial_hardship %>%
  dplyr::select(dplyr::any_of(c(
    "iso3", "year", "value_num", "attr_units", "attr_nature", "data_source"
  )))
head(financial_hardship$footnotes, 1L) # Every note for the first observation
```

``` r

library(DSIR)
gho <- gho_data("NCDMORT3070", area = wpro_cty)
sdg <- sdg_data("3.4.1",        area = wpro_cty)
bind_indicators(gho, sdg)
```

``` r

# 3.b.1 (vaccine coverage) is published as four separate series
cov <- sdg_coverage("3.b.1", area = c("156", "608"))
print(cov)
dsir_metadata(cov)$result
```

WHO · xMart, legacy, GHE and age standardization

Use an explicit source for comparisons. Confirm the measure and age
bands before interpreting mortality estimates.

``` r

library(DSIR)
gho_indicators('mortality', backend = 'xmart')
gho_dimensions('NCDMORT3070', 'DIM_SEX', backend = 'xmart')
ncd <- gho_data('NCDMORT3070', area = 'PHL', year_from = 2020,
                year_to = 2021, dimensions = list(DIM_SEX = 'TOTAL'),
                backend = 'xmart', clean = FALSE)
gho_clean(ncd, keep_dimensions = TRUE, keep_metadata = TRUE)
```

``` r

mortality_indicators <- gho_indicators('mortality', backend = 'legacy')
```

``` r

library(DSIR)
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

Match age groups to the standard population before calculating a rate.
Keep the published 0–4 and 85+ groups intact. Record the weights and
package version when comparing analyses.

``` r

library(DSIR)
who_std_pop
count <- seq_len(nrow(who_std_pop))
population <- rep(10000, nrow(who_std_pop))
age_standardize(count, population, who_std_pop$weight)
```

See the [WHO technical
report](https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/ghe2023_who_standard_population.pdf),
Table 1, page 6.

## Work offline and cite the original download

GHO disk caching is off by default. Pin the provider and save the exact
query before going offline. A refresh checks the indicator, locations
and response completeness. Use the coverage table to check for missing
country-years separately.

``` r

library(DSIR)
countries <- c("PHL", "LAO", "VNM")
x <- gho_data("MCV2", area = countries, year_from = 2022, year_to = 2024,
              backend = "xmart", cache = "refresh", check_freshness = TRUE)
dsir_metadata(x)$freshness

# Later, repeat the same query without contacting WHO.
saved <- gho_data("MCV2", area = countries, year_from = 2022, year_to = 2024,
                  backend = "xmart", cache = "only",
                  keep_dimensions = TRUE, keep_metadata = TRUE)
dsir_metadata(saved)$delivery
dsir_check_coverage(saved, countries, 2022:2024)
dsir_citation(saved)
```

A cache hit retains the original retrieval date. Use `cache = "prefer"`
to reuse a record for seven days before trying to refresh it. With
`on_failure = "cache"`, a temporary outage can return a matching record
up to `max_stale` days old (30 by default). Inspect
`dsir_metadata(x)$refresh` before using it in a report. A valid empty
response stays empty. A provider error never authorizes a switch to a
different source.

For longer jobs, choose a new local directory and keep it until you
finish the report. After an interruption, repeat the call with the same
settings and `resume = TRUE`.

``` r

library(DSIR)
job <- file.path(tools::R_user_dir("DSIR", "data"), "vaccination-2024")
batch <- gho_download(c("MCV2", "WHS4_100"), area = c("PHL", "LAO", "VNM"),
                      year_from = 2022, year_to = 2024, backend = "xmart",
                      checkpoint = job)
batch$status
dsir_citation(batch, format = "table")
```

## Project an indicator and assess a target

Use **DSIR 1.1.1 or later** from GitHub for this example. Check
`packageVersion("DSIR")` in a fresh R session before continuing.

Suppose under-five mortality declined from 40 to 30 deaths per 1,000
live births in six years. Would a further six years at the same annual
rate bring it to 25 or less?

``` r

library(DSIR)
rates <- data.frame(year = c(2018, 2021, 2024), value_num = c(40, 34, 30))
goal <- dsir_target("3.2.1")
check <- dsir_preflight(rates, method = "endpoint", target = goal, unit = goal$unit)
check$issues
trend <- dsir_trend(rates, method = "endpoint", unit = "per 1000 live births")
path <- dsir_project(trend, to = 2030, direction = "lower")
assessment <- dsir_assess(path, goal, digits = 0)
assessment$results[, c("end_value", "projected", "target_value", "status", "rounding_risk")]
summary(assessment, compact = TRUE)
100 * required_aarr(30, 25, 6)
scenarios <- dsir_sensitivity(
  rates, goal, list(main = list(method = "endpoint"), flat = list(method = "constant")),
  unit = goal$unit
)
scenarios$summary
```

The simulated rate reaches 22.5 in 2030. The historical decline of about
4.68% per year exceeds the required 2.99%. These are conditional
projections without a probability of attainment. Holding the rate at 30
instead would miss the target. Compare decisions only for paired series.
Review gained and lost coverage separately. Use
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
to repeat the same years with revised estimates before adding new years.
The [offline
tutorial](https://shanlong-who.github.io/DSIR/articles/projections.md)
covers a worsening trend, bounded coverage and changes in the baseline
used to set a target. Inspect the three estimates in `comparison$table`
and `plot(comparison, type = "revision")` for a
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
result.

## Using DSIR with an AI assistant

Use the [function
index](https://shanlong-who.github.io/DSIR/functions.json) to check
names and arguments against the documented revision. The [documentation
index](https://shanlong-who.github.io/DSIR/llms.txt) links to the
guides. Share only public or simulated examples.

For example, ask the assistant to keep the source, units and population
breakdowns, check each requested country and year, and flag failed
requests separately from missing data. Verify the result against the
original source before reporting it.

## Citation and support

Use `citation("DSIR")` for the
[software](https://doi.org/10.32614/CRAN.package.DSIR) and
`dsir_citation(x)` for the data. Review the source, units, filters and
any missing citation fields.

[Ask a question or report a
problem](https://github.com/shanlong-who/DSIR/issues/new/choose). For a
bug report, include a reproducible example and review
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) for private
details before posting. See [how to
contribute](https://github.com/shanlong-who/DSIR/blob/main/.github/CONTRIBUTING.md).

[Share your
experience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)
with DSIR in research, teaching or reporting. Sharing is voluntary. Your
GitHub issue and username are public. We ask for separate permission to
list a case.

[Earlier detailed
examples](https://github.com/shanlong-who/DSIR/blob/9b585c90f495ff33f8a92b66cce1706dfee8790d/README.md)
· [Repository maintenance
guide](https://github.com/shanlong-who/DSIR/blob/main/.github/maintenance/repository-hygiene.md)

## License

MIT — © 2026 Shanlong Ding
