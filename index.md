# From Global Health Data to Clear Insights

![DSIR logo](reference/figures/logo.png)

DSIR

Data Science Infrastructure for Global Health

DSIR is an open-source R package that simplifies access to global health
data, supports consistent data processing, and provides reusable tools
for analysis and visualization.

[![CRAN
version](https://www.r-pkg.org/badges/version/DSIR)](https://CRAN.R-project.org/package=DSIR)
[![Total CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/DSIR)](https://cran.r-project.org/package=DSIR)
[![R CMD check
status](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)

[Explore Features](#core-capabilities) [Get Started](#getting-started)

[Technical Overview
→](https://shanlong-who.github.io/DSIR/articles/technical-overview.md)
[GitHub →](https://github.com/shanlong-who/DSIR)

Open source · Available on CRAN · MIT licence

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

Try a real example

## Second-dose measles vaccination coverage

Compare Lao PDR, the Philippines and Viet Nam from 2022 to 2024. Check
the years and breakdowns before plotting.

``` r

library(DSIR)
areas <- c("LAO", "PHL", "VNM")
x <- gho_data("MCV2", area = areas,
  year_from = 2022, year_to = 2024,
  backend = "xmart", keep_dimensions = TRUE)
dsir_profile(x, area = areas)
plot(x, type = "trend", label_last = TRUE,
  title = "MCV2", subtitle = "", ylab = "%",
  caption = "WHO GHO / xMart")
```

WHO GHO, xMart · 2026-12-12. Live values may change.

![MCV2, 2024 (%) — LAO 66, PHL 71, VNM
95](reference/figures/mcv2-preview.png)

[Compare data
sources](https://shanlong-who.github.io/DSIR/reference/gho_info.md)
[Download a list of
indicators](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
[Check usable
years](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md)
[Prepare a country
report](https://shanlong-who.github.io/DSIR/articles/country-trend-matrix.md)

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

  Retrieve health-related SDG series and analyse changes over time.

- ### Prepare reproducible reports

  Reuse data preparation steps, charts and table styles across
  analytical outputs.

These are potential uses of the package, not claims of official adoption
by WHO.

Package updates

## New in DSIR 1.0.0

Save GHO observations locally, work offline and resume interrupted
batches.

Check a supported release and cite the original source, even when you
read a cached copy.

[Try the offline workflow
→](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html#offline-gho)

The person behind the project

## Developed and maintained by Shanlong Ding

Technical Officer (Data Analyst)  
WHO Regional Office for the Western Pacific

[View GitHub profile →](https://github.com/shanlong-who)

DSIR is a personally maintained open-source project. It is not an
official WHO software product and is not endorsed or published by WHO.

Start with the package

## Getting started

Choose one version. Use GitHub for the examples on this page.

**GitHub · 1.0.0**

``` r

install.packages("remotes")
remotes::install_github("shanlong-who/DSIR", upgrade = "never")
library(DSIR)
```

**CRAN**

``` r

install.packages("DSIR")
library(DSIR)
```

[Beginner function guide
→](https://shanlong-who.github.io/DSIR/articles/function-guide.md) [CRAN
Package →](https://CRAN.R-project.org/package=DSIR) [Function Reference
→](https://shanlong-who.github.io/DSIR/reference/index.md) [Tutorials /
Articles →](https://shanlong-who.github.io/DSIR/articles/index.md) [Full
Technical Overview
→](https://shanlong-who.github.io/DSIR/articles/technical-overview.md)
[GitHub Repository & Technical README
→](https://github.com/shanlong-who/DSIR#readme) [Release Notes
→](https://shanlong-who.github.io/DSIR/news/index.md)
