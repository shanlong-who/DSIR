# From Global Health Data to Clear Insights

![DSIR logo](reference/figures/logo.png)

DSIR

Data Science Infrastructure for Global Health

DSIR is an open-source R package for working with WHO GHO, WHO GHE and
UN SDG data. Check which countries and years have data, compare trends
and cite the sources behind your charts.

[![CRAN
version](https://www.r-pkg.org/badges/version/DSIR)](https://CRAN.R-project.org/package=DSIR)
[![Total CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/DSIR)](https://cran.r-project.org/package=DSIR)
[![R CMD check
status](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)

[Get Started](#getting-started) [Explore
Tutorials](https://shanlong-who.github.io/DSIR/articles/index.md)

[Technical Overview
→](https://shanlong-who.github.io/DSIR/articles/technical-overview.md)
[GitHub →](https://github.com/shanlong-who/DSIR) [Cite DSIR
→](https://shanlong-who.github.io/DSIR/authors.html#citation)

DSIR 1.0.0 is available on CRAN. [Release notes
→](https://shanlong-who.github.io/DSIR/news/index.md)  
[DSIR 1.1.2 on GitHub · Exact years and batch downloads
→](https://shanlong-who.github.io/DSIR/articles/DSIR.html#select-years)  
[Projections and targets tutorial
→](https://shanlong-who.github.io/DSIR/articles/projections.md)

1.  01
    **Access**WHO GHO · WHO GHE · UN SDG
2.  02
    **Prepare**Clean tables, country codes and data context
3.  03
    **Analyse**Health indicators, mortality and progress
4.  04
    **Present**Consistent charts and analytical tables

Reusable tools for each stage of your analysis.

A consistent R workflow

[**DSIR Field Kit →**Explore examples and download the
kit.](https://shanlong-who.github.io/kit/) [**194-country atlas
→**Choose a country to view its health
indicators.](https://shanlong-who.github.io/atlas/) [**Teaching
materials →**Get the slides, workbook and teaching
guide.](https://shanlong-who.github.io/teach/) [**AI guide →**Check AI
answers against the original data.](https://shanlong-who.github.io/ai/)

01 / Installation

## Install DSIR

Use R 4.1 or later to install or update DSIR from CRAN.

``` r

install.packages("DSIR")
```

GitHub · DSIR 1.1.2 for exact years and batch downloads

Use 1.1.2 for `year` in GHO and SDG,
[`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
and
[`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md).
Projections and targets arrived in 1.1.0 and scenario comparisons in
1.1.1. CRAN 1.0.0 lacks these features. Replace `@main` below with
`@v1.1.2` to install this release.

``` r

if (!requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes")
}
remotes::install_github(
  "shanlong-who/DSIR@main",
  upgrade = "never"
)
```

Check your version in step 2. The chart in step 3 requires DSIR 1.0.0 or
later.

02 / Offline

## Your first result in R

Restart R after installation. Look up the WHO region for Lao PDR, the
Philippines and Viet Nam.

``` r

library(DSIR)
packageVersion("DSIR")
iso3_to_region(c("LAO", "PHL", "VNM"))
# [1] "WPR" "WPR" "WPR"
```

All three return WPR, the Western Pacific Region.

[Practise with an offline chart
→](https://shanlong-who.github.io/DSIR/articles/function-guide.md)

03 / WHO data · Online

## Second-dose measles vaccination coverage

Compare Lao PDR, the Philippines and Viet Nam from 2022 to 2024. Check
the years and breakdowns before plotting.

``` r

library(DSIR)
areas <- c("LAO", "PHL", "VNM")
x <- gho_data(
  "MCV2", area = areas, backend = "xmart",
  year_from = 2022, year_to = 2024,
  keep_dimensions = TRUE, keep_metadata = TRUE
)
coverage <- dsir_check_coverage(x, areas, 2022:2024)
print(coverage[, c("iso3", "year", "status")])
if (nrow(coverage) != 9L ||
    !all(coverage$status %in% "observed")) {
  stop("Review the coverage table before plotting.")
}
plot(x, type = "trend", label_last = TRUE,
     title = "MCV2", ylab = "Coverage (%)")
dsir_citation(x)
```

Check all nine country-years before plotting. If the check stops,
inspect the warnings and population groups. Never replace a missing
value with zero.

The code queries WHO GHO via xMart. The illustration uses a separate
UNICEF extract, so your results may differ.

![MCV2, 2024 (%) — LAO 54, PHL 71, VNM
95](reference/figures/mcv2-preview.png)

Chart adapted from WHO/UNICEF WUENIC, 2025 revision · [UNICEF Data
Warehouse](https://data.unicef.org/resources/dataset/immunization/) ·
2026-12-19 · [CC BY 3.0
IGO](https://creativecommons.org/licenses/by/3.0/igo/)

[Compare data
sources](https://shanlong-who.github.io/DSIR/reference/gho_info.md)
[Download a list of
indicators](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
[Check usable
years](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md)
[Country trend
matrix](https://shanlong-who.github.io/DSIR/articles/country-trend-matrix.md)

The everyday challenge

## Why DSIR?

Health data are spread across platforms, with different table structures
and geographical identifiers. Analysts repeatedly retrieve, clean and
format data, while keeping their work reproducible and their reports
consistent.

DSIR brings commonly used global health data sources and analytical
utilities into a consistent R workflow, reducing repetitive data
preparation and supporting reproducible analyses.

For technical teams preparing country comparisons, monitoring indicators
and producing public health reports.

What you can do

## Core capabilities

01 / ACCESS

### Access Global Health Data

Retrieve observations from WHO Global Health Observatory (GHO), WHO
Global Health Estimates (GHE), and UN Sustainable Development Goals
(SDG) services. Select countries, years and population breakdowns.

[Explore WHO data access
→](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.md)

02 / PREPARE

### Harmonize Data

Work with a consistent cleaned table structure, WHO Member State
metadata and country identifiers. Keep additional dimensions and source
information when needed.

[See data preparation tools
→](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)

03 / ANALYSE

### Analyse Health Indicators

Use life tables, direct age standardization and measures of annual
progress to support mortality analysis and indicator monitoring.

[Explore analytical methods
→](https://shanlong-who.github.io/DSIR/reference/age_standardize.md)

04 / PRESENT

### Visualize and Present Results

Draw trends and same-year country comparisons with plot(). Use DSIR
themes and flextable formatting in reports, or explore country patterns
with experimental maps.

[View visualization examples
→](https://shanlong-who.github.io/DSIR/articles/visualizing-indicators.md)

A common table structure does not make indicator definitions or
estimation methods comparable. Check source methods, population
breakdowns and units before comparing results.

From tools to tasks

## Practical applications

For WHO technical teams and public health researchers working with
international health data.

- ### Monitor health indicators

  Explore observations across countries and years, keeping population
  groups and data sources visible.

- ### Explore mortality and disease burden

  Examine WHO estimates by cause, age, sex, country and year.

- ### Assess progress towards SDG targets

  Retrieve health-related SDG series and analyse changes over time. [Try
  the SDG 3.2 example in DSIR
  1.1.2.](https://shanlong-who.github.io/DSIR/articles/projections.md)

- ### Prepare reproducible reports

  Reuse data preparation steps, charts and table styles across
  analytical outputs.

These are potential uses of the package, not claims of official adoption
by WHO.

Featured project · Quarto

## Create a country health profile

Change the country code to explore vaccination, child survival and
tuberculosis in one HTML report. Start with four offline examples or use
DSIR to retrieve data from WHO.

The examples use UNICEF and World Bank data. Live reports use the WHO
GHO legacy API. [Data sources and licences
↗](https://shanlong-who.github.io/dsir-country-profile/data.html)

[Preview reports](https://shanlong-who.github.io/dsir-country-profile/)
[Download
template](https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip)

[Follow the tutorial
→](https://shanlong-who.github.io/DSIR/articles/country-profile.md)
[Project on GitHub
↗](https://github.com/shanlong-who/dsir-country-profile)

[![Open the Philippines report in
English](reference/figures/profile-preview.png)](https://shanlong-who.github.io/dsir-country-profile/reports/PHL.html)

Philippines report adapted from UNICEF Data Warehouse (WHO/UNICEF
WUENIC, UN IGME) · [CC BY 3.0
IGO](https://creativecommons.org/licenses/by/3.0/igo/)  
The World Bank: World Development Indicators: Global Tuberculosis
Report, World Health Organization (WHO) · [CC BY
4.0](https://creativecommons.org/licenses/by/4.0/) · [World Bank dataset
terms](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets)

Package updates

## New in DSIR 1.1.2

Need only 2015 and 2024? Use `year = c(2015, 2024)` in a GHO or SDG
query. For a single year, write `year = 2024`.

Track each cause with
[`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
or each indicator with
[`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md).
Check the status and retry failed requests.

[Choose years and download a batch
→](https://shanlong-who.github.io/DSIR/articles/DSIR.html#select-years)

[Try the offline workflow
→](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html#offline-gho)

The person behind the project

## Developed and maintained by Shanlong Ding

Technical Officer (Data Analyst)  
WHO Regional Office for the Western Pacific

[View GitHub profile →](https://github.com/shanlong-who)

DSIR is a personally maintained open-source project. It is not an
official WHO software product and is not endorsed or published by WHO.

Community

## Support and citation

Ask a question, report a problem or suggest a feature on GitHub. Include
your DSIR version and a small example using public or simulated data.

Using DSIR in research, teaching or reporting? [Share your
experience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)

Sharing is voluntary. Your GitHub issue and username are public. We ask
for separate permission to list a case.

Cite the software with citation(“DSIR”) and the data with
dsir_citation(x).

[Cite DSIR →](https://shanlong-who.github.io/DSIR/authors.html#citation)
[Cite the data
→](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
[GitHub Issues →](https://github.com/shanlong-who/DSIR/issues)
[Technical overview
→](https://shanlong-who.github.io/DSIR/articles/technical-overview.md)
[Updates →](https://shanlong-who.github.io/DSIR/news/index.md) [CRAN
→](https://cran.r-project.org/package=DSIR) [DSIR 1.1.2 source code
→](https://github.com/shanlong-who/DSIR/tree/56c33c0da9ec1071dcef3878b9ca82a78fa785c1/R)
[How to contribute
→](https://github.com/shanlong-who/DSIR/blob/main/.github/CONTRIBUTING.md)
