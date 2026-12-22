# Your first health indicator chart in R

Start with a small example. Then use the tables to find a function for
your task. A function name is followed by parentheses. Inside the
parentheses, write an argument such as `area = "PHL"` to select the
Philippines. Quotation marks tell R that `"PHL"` is text.

## Your first chart

1.  Install DSIR from CRAN once in a fresh R session. This chart
    requires DSIR 1.0.0 or later. Run
    [`library(DSIR)`](https://github.com/shanlong-who/DSIR) each time
    you start R and check the installed version before continuing.

``` r

install.packages("DSIR")
library(DSIR)
packageVersion("DSIR")
```

2.  Copy the whole block below into the Console. The numbers are made up
    for practice. After installation you can run this block without an
    internet connection. The arrow `<-` saves a result under a name.

``` r

library(DSIR)

practice <- data.frame(
  IndicatorCode = "EXAMPLE",
  IndicatorName = "Example vaccination coverage",
  SpatialDim = "PHL",
  TimeDim = 2022:2024,
  TimeDimType = "YEAR",
  NumericValue = c(72, 77, 81),
  Unit = "percent"
)

clean <- gho_clean(practice, keep_metadata = TRUE)
print(clean)
```

    ## <dsir_data> EXAMPLE | gho | not recorded
    ## Coverage: 1 location | Years: 2022-2024
    ## # A tibble: 3 × 29
    ##   source id      indicator    location iso3  location_name  year value value_num
    ##   <chr>  <chr>   <chr>        <chr>    <chr> <chr>         <int> <chr>     <dbl>
    ## 1 gho    EXAMPLE Example vac… PHL      PHL   Philippines    2022 NA           72
    ## 2 gho    EXAMPLE Example vac… PHL      PHL   Philippines    2023 NA           77
    ## 3 gho    EXAMPLE Example vac… PHL      PHL   Philippines    2024 NA           81
    ## # ℹ 20 more variables: low <dbl>, high <dbl>, series <chr>, dim1 <chr>,
    ## #   dim2 <chr>, dim3 <chr>, provider <chr>, observation_id <chr>,
    ## #   spatial_type <chr>, time_type <chr>, data_source_type <chr>,
    ## #   data_source <chr>, updated <chr>, parent_location <chr>,
    ## #   parent_location_name <chr>, time_detail <chr>, time_start <chr>,
    ## #   time_end <chr>, footnotes <list>, unit <chr>

``` r

summary(clean)
```

    ## <dsir_data summary> 3 rows; 29 columns
    ## Current coverage: 1 countries; 1 locations; 3 years
    ## Year range: 2022-2024 
    ## State: as_supplied | Metadata: as_supplied 
    ## Current indicators and series:
    ## # A tibble: 1 × 6
    ##   source provider id      series indicator                    unit   
    ##   <chr>  <chr>    <chr>   <chr>  <chr>                        <chr>  
    ## 1 gho    NA       EXAMPLE NA     Example vaccination coverage percent
    ## Missing values by column:
    ## # A tibble: 29 × 2
    ##    column        n_missing
    ##    <chr>             <int>
    ##  1 source                0
    ##  2 id                    0
    ##  3 indicator             0
    ##  4 location              0
    ##  5 iso3                  0
    ##  6 location_name         0
    ##  7 year                  0
    ##  8 value                 3
    ##  9 value_num             0
    ## 10 low                   3
    ## # ℹ 19 more rows
    ## Non-finite numeric values: 0

``` r

chart <- plot(clean, type = "trend")
chart
```

![](function-guide_files/figure-html/first-chart-1.png)

The table contains one row per year.
[`summary()`](https://rdrr.io/r/base/summary.html) describes its
coverage and missing values. RStudio shows the chart in the Plots tab.

3.  Save the chart when you are happy with it.
    [`getwd()`](https://rdrr.io/r/base/getwd.html) shows the folder
    where R saved the file.

``` r

ggplot2::ggsave("coverage.png", chart, width = 6.5, height = 4)
getwd()
```

4.  When you are ready, try real data. This step needs an internet
    connection. `MCV2` is the GHO code for second-dose measles vaccine
    coverage. The argument `area` takes country codes, and `year_from`
    and `year_to` set the year range. The example uses xMart for the
    Philippines. Check that each of the three years has a single usable
    estimate before plotting. If the check stops, inspect `coverage` for
    the reason. Cite the downloaded data with
    [`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md).

``` r

library(DSIR)

mcv2 <- gho_data("MCV2", area = "PHL", year_from = 2022, year_to = 2024,
  backend = "xmart", keep_dimensions = TRUE, keep_metadata = TRUE)
coverage <- dsir_check_coverage(mcv2, "PHL", 2022:2024)
print(coverage[, c("iso3", "year", "status")])
if (nrow(coverage) != 3L || !all(coverage$status %in% "observed")) {
  stop("Review the coverage table before plotting.")
}
plot(mcv2, type = "trend", label_last = TRUE,
     title = "MCV2", ylab = "Coverage (%)")
dsir_citation(mcv2)
```

Use
[`?gho_data`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
in the Console to see the full help for that function. If R cannot find
a DSIR function, run
[`library(DSIR)`](https://github.com/shanlong-who/DSIR) and check
`packageVersion("DSIR")`. For a full reporting workflow, see the
[country trend matrix
tutorial](https://shanlong-who.github.io/DSIR/articles/country-trend-matrix.md).

## Find and download WHO GHO data

**GHO** stands for the WHO Global Health Observatory. Look up the
indicator code first, then select countries, years and any population
breakdown you need. A first download needs internet access. For a repeat
query, see [offline access and batch
recovery](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html#offline-gho).

The GHO and SDG examples with `year` require DSIR 1.1.2 or later.
[Select exact
years](https://shanlong-who.github.io/DSIR/articles/DSIR.html#select-years)
with `year = 2024` or `year = c(2015, 2020, 2024)`. For an inclusive
range, use `year_from` and `year_to` without `year`.

| Function | What it does and how to use it |
|----|----|
| [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md) | Finds indicators by keyword. Try `gho_indicators(search = "measles")` and use the returned indicator code. Use `gho_indicators("SDGSUICIDE", backend = "both")` to search both directories. Shared codes appear once per provider, xMart first. Use the selected row’s backend to download data. |
| [`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md) | Compare both providers for one exact code. Add `area` or `year` to check coverage. Use `details = TRUE` to download observations and inspect usable years. |
| [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md) | Supply codes or a table with `indicator_code`. Set `year` once for the whole batch. Check `batch$status` before using `batch$data`. Retry failures with `gho_download(batch)`. For a restart, set a `checkpoint` directory before downloading and repeat the request with `resume = TRUE`. |
| [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md) | Lists available values for a dimension of an indicator. Try `gho_dimensions("MCV2", dimension = "SpatialDimType")`. |
| [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md) | Fetch one indicator for the selected `area` and `year`. Set `clean = FALSE` for provider columns. Pin the backend and use `cache = "prefer"` to reuse observations or `"only"` to read offline. For TB incidence, MCV2 and DTP3, use `check_freshness = TRUE` to compare estimates or `backend = "release"` with a `release` identifier to read [official releases](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.md) directly. |
| [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md) | Standardizes a GHO table you already have. Use `gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)` to retain extra detail. |
| [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md) | Checks whether a selection has records. Try `gho_has_data("MCV2", area = "PHL", year = 2024)`. An unsuccessful request returns `NA`. |
| [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md) | Counts matching records. Try `gho_count("MCV2", area = "PHL", year = 2024)`. Counts can include multiple strata per year. |
| [`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md) | Shows the year range, distinct years and records by area. Incomplete downloads return no summary. Try `gho_coverage("MCV2", area = c("PHL", "LAO"), year = 2020:2024)`. |
| [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md) | Checks the update time the provider reports. Try `gho_last_updated("MCV2", diagnostics = TRUE)` to inspect the result and its status. |

## Find and download WHO mortality and burden estimates

**GHE** stands for WHO Global Health Estimates. Select a cause, measure,
sex, age group, year and country before comparing estimates.

| Function | What it does and how to use it |
|----|----|
| [`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md) | Finds GHE causes. Try `ghe_causes(search = "diabetes")` and read the cause code. |
| [`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md) | Lists choices for one dimension. Try `ghe_dimensions("measure")` to see which measures you can request. |
| [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md) | Downloads a GHE long table. Use `clean = TRUE` for a DSIR table and add `keep_dimensions = TRUE` for units and population. Try `ghe_data("PHL", year = 2021, sex = "TOTAL", age = "TOTAL", cause = 0, measure = "deaths")`. Cause 0 means all causes. |
| [`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md) | Track a [batch by cause](https://shanlong-who.github.io/DSIR/articles/DSIR.html#batch-downloads) in DSIR 1.1.2. Pass the cause codes first. Inspect `batch$status` and retry failures with `ghe_download(batch)`. Avoid adding cause totals to their components. |
| [`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md) | Summarizes the years available for the selected cause and population group. Try `ghe_coverage("PHL", sex = "TOTAL", age = "TOTAL", cause = 0)`. |
| [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md) | Puts a GHE result into the standard DSIR format. Use `ghe_clean(estimates, keep_dimensions = TRUE)` to keep fields such as sex, age and unit. |

## Find and download UN SDG data

**SDG** stands for Sustainable Development Goals. An indicator can have
several series. A series code identifies the specific set of
observations to download.

| Function | What it does and how to use it |
|----|----|
| [`sdg_goals()`](https://shanlong-who.github.io/DSIR/reference/sdg_goals.md) | Lists the goals. Set `include_children = TRUE` to include their targets. |
| [`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md) | Lists targets. Set `include_children = TRUE` to include their indicators. |
| [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md) | Finds indicators. Try `sdg_indicators(search = "mortality")`. |
| [`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md) | Lists valid geographic area codes from the UN. Call it without arguments. |
| [`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md) | Looks up dimension codes and labels. Use `sdg_dimensions("3.6.1", include_attributes = TRUE)` to also see attribute codes. |
| [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md) | Shows the available years and counts by area and series. Try `sdg_coverage("3.6.1", area = "PHL", year = c(2015, 2020))` to choose a series. |
| [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md) | Downloads observations. Use `sdg_data("3.6.1", area = "PHL", series = "SH_STA_TRAF", year = 2020)` for the road traffic death rate. Use ISO3 or UN M49 area codes in a single query. |
| [`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md) | Track a [batch by indicator](https://shanlong-who.github.io/DSIR/articles/DSIR.html#batch-downloads) in DSIR 1.1.2. Check `batch$status` and inspect `batch$items` for shared series. Use `sdg_download(batch)` to retry failures. |
| [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md) | Standardizes an existing raw SDG table. Set `keep_dimensions = TRUE` and `keep_metadata = TRUE` to retain strata and attributes. |
| [`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md) | Checks the provider’s database-wide update timestamp. Call it without arguments. An individual series may follow a different update schedule. |

## Check and organize your data

| Function | What it does and how to use it |
|----|----|
| [`as_dsir_data()`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md) | Converts a table that already has the cleaned DSIR columns into an object that supports the methods below. Use `as_dsir_data(table)` after checking its column names and types. |
| [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md) | Stacks cleaned tables row by row. Use `bind_indicators(a, b)`. Check each indicator and unit before comparing values. |
| [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md) | Shows recorded source, query and cleaning details when available. Try `dsir_metadata(mcv2)$sources` after downloading the example. |
| [`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md) | Cite a recorded download, snapshot or batch offline. Use `dsir_citation(batch, format = "table")` for a source table. Check missing fields and cite the software separately with `citation("DSIR")`. |
| [`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md) | Checks each requested country and year. Try `dsir_check_coverage(mcv2, "PHL", 2022:2024)`. It distinguishes a usable value, a missing value, no matching row, a failed request and a cell that needs review. |
| [`dsir_profile()`](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md) | Inspect usable responses and repeated country-years for one indicator. Use `who_areas` for areas beyond Member States. A shared year alone does not establish comparability. |
| [`print()`](https://rdrr.io/r/base/print.html) | Previews the cleaned table and its context. Try `print(clean)` or type the table name on its own. |
| [`summary()`](https://rdrr.io/r/base/summary.html) | Describes coverage, population breakdowns and missing values. Try `summary(clean)`. |
| [`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md) | Converts a three-letter country code into a UN M49 code. Try `iso3_to_m49("PHL")`. |
| [`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md) | Converts a UN M49 code into a country code. Try `m49_to_iso3("608")`. |
| [`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md) | Looks up the WHO region with a case-insensitive ISO3 code. Try `iso3_to_region("phl", long = TRUE)` for the full name. |

DSIR also includes tables you can open without downloading data.
`who_countries` has country names and codes. `wpro_cty`, `afro_cty`,
`amro_cty`, `emro_cty`, `euro_cty`, `searo_cty` and `pic_cty` supply
regional selections. `gho_catalog`, `ghe_catalog` and `sdg_catalog` are
dated code directories. `who_std_pop` supplies age-standardization
weights.

## Calculate health measures

| Function | What it does and how to use it |
|----|----|
| [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md) | Estimates the average annual rate of reduction. Try `100 * aarr(2019:2023, c(100, 94, 93, 87, 85), ci = TRUE)` for the trend and its 95% limits in percent. Supply one value per year. |
| [`age_standardize()`](https://shanlong-who.github.io/DSIR/reference/age_standardize.md) | Calculates a directly standardized rate. Supply event `count`, population `pop` and standard weights `stdpop` for the same age groups in the same order. Set `per` for the rate scale and `ci = TRUE` for an interval. |
| [`life_table()`](https://shanlong-who.github.io/DSIR/reference/life_table.md) | Builds a period life table from the lower bounds of age groups `age` and their death rates `mx` per person-year. Set `sex` if needed. The `ex` column gives remaining life expectancy. |
| [`geomean()`](https://shanlong-who.github.io/DSIR/reference/geomean.md) | Calculates a geometric mean. Try `geomean(c(0.6, 0.8, 0.95))`. Set `w` for optional weights. |

## Project a trend and assess a target

DSIR 1.1.0 introduced the six core functions. DSIR 1.1.1 adds
[`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md),
[`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
and the reporting options below. Follow the [projection
tutorial](https://shanlong-who.github.io/DSIR/articles/projections.md)
to install 1.1.2 from GitHub, explore a revision to simulated mortality
rates and compare two time windows for vaccination coverage.

| Function | What it does and how to use it |
|----|----|
| [`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md) | Check years, bounds and baseline values before fitting. Look at `issues` to see which problems block the analysis. |
| [`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md) | Estimate historical change for each series. Use `by` to identify groups and inspect `diagnostics` before projecting a trend. |
| [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md) | Extend a trend to a given year under a stated scenario. Choose the original, log or logit scale. No prediction interval is implied. |
| [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md) | Define your own threshold or use `dsir_target("3.2.1")` for the national under-five mortality target in 2030. |
| [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md) | Compare the latest and target-year values with a threshold. Set `digits` to check rounding. Use `summary(x, compact = TRUE)` to count groups at risk of losing attainment. |
| [`required_aarr()`](https://shanlong-who.github.io/DSIR/reference/required_aarr.md) | Find the minimum annual reduction for a positive upper limit. Multiply `required_aarr(30, 25, 6)` by 100 to express it as a percentage. |
| [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md) | Separate historical revisions from the effect of adding years. Inspect `x$table` and `plot(x, type = "revision")` for the three assessments. |
| [`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md) | Compare named scenarios with the first one. Count changes in attainment among paired series and report any changes in eligibility separately. |

## Make charts, maps and report tables

| Function | What it does and how to use it |
|----|----|
| [`plot()`](https://rdrr.io/r/graphics/plot.default.html) | Plots DSIR observations. Use `type = "trend"` for changes over time or `type = "compare", year = 2024` for a common year. For comparisons, `country_order = c("CHN", "PHL")` places China and the Philippines at the top when both are selected. Use `repel = TRUE` to space out value labels or `label_last = TRUE` to label trend endpoints. |
| [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md) | Map one estimate per country for a common year with sf. Try `dsir_map(mcv2, year = 2024, type = "point", download = "allow")`. This checks for edits every seven days when drawing. Use `auto_refresh = FALSE` to opt out, or `download = "never"` to stay offline. See the [map example](https://shanlong-who.github.io/DSIR/articles/visualizing-indicators.md). Repair is off by default. Use `repair = TRUE` only for supplied polygons you may modify. |
| [`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md) | List local records without going online. Try `dsir_map_cache("PHL")` for boundaries and points. Valid files may still be outdated. |
| [`dsir_map_status()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_status.md) | Check a polygon with `dsir_map_status("PHL")` or a region with `dsir_map_status(region = "WPR", type = "both")`. Centre checks download detailed boundaries by default. Use `type = "point", spatial = FALSE` for coordinates alone. No cache changes. |
| [`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md) | Download selected records without plotting. Try `dsir_map_update(c("PHL", "LAO"), type = "point")`. Review the status of each country. Failed replacements leave old files intact. |
| [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md) | Applies the DSIR style to a ggplot. Add `+ theme_dsi(base_size = 12)` to your plot. |
| [`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md) | Styles plots split into panels. Add `+ theme_dsi_facet()` to a faceted plot. Set `base_size` to adjust text size. |
| [`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md) | Makes a pie chart. Existing scripts can keep using `DSIR::ggpie(table, "category", "value")`. Set `.label = FALSE` to hide slice labels. For new projects, try `ggforma::ggpie(table, "category", "value")` from [ggforma](https://github.com/shanlong-who/ggforma). |
| [`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md) | Aligns horizontal bars with the axis when x is numeric. Add `+ scale_x_dsi_col()` to your ggplot. |
| [`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md) | Aligns vertical bars with the axis when y is numeric. Add `+ scale_y_dsi_col()` to your ggplot. |
| [`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md) | Sets DSIR formatting defaults for new flextables in the current R session. Call `dsi_flextable_defaults(font_size = 11)` before creating your table. |

DSIR maintains its pie chart helper for compatibility and bug fixes. It
continues to maintain both
[`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
and
[`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md).

## Save data and track changes

| Function | What it does and how to use it |
|----|----|
| [`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md) | Caches an expression in a local RDS file. Use `refresh = TRUE` to run it again. Pass the full GHO batch to protect a previous file if any indicator fails. `batch$data` alone loses that information. |
| [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md) | Saves an extract and its query context for audit. Use `data_snapshot(raw, file = "old.rds")` with raw GHO or SDG observations, or the output from [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md). |
| [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md) | Compares saved extracts with the same source and query selection. Use `compare_snapshots("old.rds", "new.rds")` to find added, removed and revised records. |

## What did you use DSIR for?

[Share your
experience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)
with a public example. Sharing is voluntary. Your GitHub issue and
username are public. We ask for separate permission to list a case.
