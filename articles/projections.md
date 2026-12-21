# Project health indicators and assess targets

If a country’s mortality rate has already reached a target, can the
trend still put attainment at risk? Work through two simulated
countries, then repeat the analysis after a data revision. Finally, use
vaccination estimates from three Western Pacific countries.

## Install DSIR 1.1.0 from GitHub

These six functions require **DSIR 1.1.0 or later**. CRAN 1.0.0 predates
them. Run this block once online in a fresh R session. After
installation the examples run offline.

``` r

if (!requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes")
}
remotes::install_github("shanlong-who/DSIR@v1.1.0", upgrade = "never")
```

## Choose a series and a threshold

[SDG target 3.2](https://sdgs.un.org/goals/goal3) sets national
thresholds for 2030. Under-five mortality (indicator 3.2.1) should be at
most 25 deaths per 1,000 live births. Neonatal mortality (3.2.2) has a
separate ceiling of 12. Use the correct age group and denominator. Both
definitions are available offline. Use
[`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md)
when you need the UN target directory.

``` r

library(DSIR)
packageVersion("DSIR")
#> [1] '1.1.0'
goal <- dsir_target("3.2.1")
goal
#> Target 3.2.1 | national | 2030 
#> <= 25 per 1000 live births
old <- data.frame(
  country = rep(c("A", "B"), each = 3),
  year = rep(c(2018, 2021, 2024), 2),
  value_num = c(40, 34, 30, 18, 20, 22)
)
mortality.unit <- "per 1000 live births"
```

With your own data, first verify the indicator, unit, edition, geography
and population. For a cleaned DSIR table you might group by `iso3` and
the relevant dimension columns. For other tables name the year and value
columns explicitly if they differ from the defaults. Keep a single value
per group and year. Retain earlier baseline years when selecting a trend
window with `start`.

## Estimate the trend, then extend it

Use the two endpoints here so the calculation can be checked by hand.
Six years elapsed between 2018 and 2024. A decline from 40 to 30 gives
an annual reduction of about 4.68%. The log-scale slope is negative,
while the average annual rate of reduction (AARR) is positive. The
default regression instead uses all available years. Any confidence
interval requested for that regression describes the historical trend
only.

``` r

trend <- dsir_trend(
  old, by = "country", method = "endpoint", scale = "log",
  start = 2018, end = 2024, unit = mortality.unit, edition = "First"
)
trend$results[, c("country", "end_year", "end_value", "aarr")]
#> # A tibble: 2 × 4
#>   country end_year end_value    aarr
#>   <chr>      <int>     <dbl>   <dbl>
#> 1 A           2024        30  0.0468
#> 2 B           2024        22 -0.0340
trend$diagnostics
#> # A tibble: 2 × 3
#>   country diagnostic flags
#>   <chr>   <chr>      <chr>
#> 1 A       NA         gaps 
#> 2 B       NA         gaps
path <- dsir_project(trend, to = 2030, direction = "lower")
assessment <- dsir_assess(path, goal)
fields <- c("country", "projected", "current_met", "projected_met", "status")
assessment$results[, fields]
#> # A tibble: 2 × 5
#>   country projected current_met projected_met status  
#>   <chr>       <dbl> <lgl>       <lgl>         <chr>   
#> 1 A            22.5 FALSE       TRUE          on_track
#> 2 B            26.9 TRUE        FALSE         at_risk
100 * required_aarr(current = 30, target = 25, years = 6)
#> [1] 2.992988
```

The `gaps` flag reflects the missing years between measurements. DSIR
leaves those years empty. Country A needs a decline of about 2.99% per
year. At the historical pace, the 2030 projection is 30 × (30 / 40) =
22.5. A is `on_track`. Country B is already below 25. Its upward trend
would take it above 25 by 2030, so it is `at_risk`. Always use the full
precision for the decision. These labels describe the specified
scenario. They do not give an official assessment or a probability of
reaching the target.

``` r

plot(assessment)
```

![The projected under-five mortality rate is below 25 in country A and
above 25 in country B in
2030.](projections_files/figure-html/target-path-1.png)

Keeping the latest value when a trend worsens changes the assumption. B
now stays at 22. Compare the two scenarios before choosing one for a
report. To try a specified 3% annual decline, use `rate = log(0.97)` on
the log scale. To keep all series flat, use `method = "constant"` with
the original table.

``` r

held <- dsir_project(trend, to = 2030, direction = "lower", worsening = "hold")
dsir_assess(held, goal)$results[, fields]
#> # A tibble: 2 × 5
#>   country projected current_met projected_met status  
#>   <chr>       <dbl> <lgl>       <lgl>         <chr>   
#> 1 A            22.5 FALSE       TRUE          on_track
#> 2 B            22   TRUE        TRUE          achieved
```

## Repeat the same years before extending the window

A new edition revises A’s 2024 estimate from 30 to 32 and adds 2025 for
both countries. Keep the same definition, units, groups, method and
target. Record each edition, its source and the date it became
available. The last estimated year may be earlier than publication.

``` r

new <- old
new$value_num[new$country == "A" & new$year == 2024] <- 32
new <- rbind(new, data.frame(
  country = c("A", "B"), year = 2025, value_num = c(30, 22)
))
change <- dsir_compare(
  old, new, goal, by = "country", unit = mortality.unit,
  start = 2018, end = 2024, new_end = 2025,
  method = "endpoint", scale = "log", editions = c("First", "Second")
)
change$results[, c("country", "projected_a", "projected_b", "projected_c")]
#> # A tibble: 2 × 4
#>   country projected_a projected_b projected_c
#>   <chr>         <dbl>       <dbl>       <dbl>
#> 1 A              22.5        25.6        24.4
#> 2 B              26.9        26.9        25.4
change$results[, c("country", "revision_changed", "extension_changed",
                   "overall_changed")]
#> # A tibble: 2 × 4
#>   country revision_changed extension_changed overall_changed
#>   <chr>   <lgl>            <lgl>             <lgl>          
#> 1 A       TRUE             TRUE              FALSE          
#> 2 B       FALSE            FALSE             FALSE
```

For country A, read the three calculations in order.

| Calculation | Edition | Years   | Projection for 2030 |
|-------------|---------|---------|--------------------:|
| A           | First   | 2018–24 |                22.5 |
| B           | Second  | 2018–24 |                25.6 |
| C           | Second  | 2018–25 |          About 24.4 |

The final comparison hides two changes of direction. Replacing the
historical estimates takes the projection above 25. Adding one year
brings it back below 25. The comparison cannot identify which new
survey, method or event led to a revision. [Data
snapshots](https://shanlong-who.github.io/DSIR/articles/data-snapshots.md)
help track the observations behind an assessment.

## Use the right scale for coverage

For a percentage strictly between 0 and 100, specify both bounds with
`scale = "logit"`. Exact 0 or 100 cannot enter that trend. Examine
diagnostics and investigate the observations before deciding what to do.
For annual changes in original units, such as years of life expectancy,
consider `scale = "identity"`.

``` r

coverage <- data.frame(year = c(2018, 2021, 2024), value_num = c(80, 84, 88))
p <- dsir_project(coverage, to = 2030, scale = "logit",
                  bounds = c(0, 100), direction = "higher", unit = "percent")
relative <- dsir_target(value = 0.10, type = "relative", baseline_year = 2018,
                        direction = "higher", unit = "percent")
points <- dsir_target(value = 10, type = "change", baseline_year = 2018,
                      direction = "higher", unit = "percent")
show_target <- function(goal) {
  result <- dsir_assess(p, goal)$results
  data.frame(type = goal$type, result[, c("target_value", "current_met", "projected_met")])
}
rbind(show_target(relative), show_target(points))
#>       type target_value current_met projected_met
#> 1 relative           88        TRUE          TRUE
#> 2   change           90       FALSE          TRUE
```

Starting at 80%, a relative increase of 10% gives a threshold of 88%. An
increase of 10 percentage points gives 90%. Current attainment differs.
These are illustrative local targets. Both use the baseline from the
data edition supplied. If a policy locks the original baseline at 80%,
set `baseline = "fixed"` and `baseline_value = 80` in the definition.

## Try vaccination estimates from the Western Pacific

Use national coverage of the third dose of diphtheria, tetanus and
pertussis vaccine (DTP3) in Lao PDR, the Philippines and Viet Nam. The
33 percentages below come from the [WHO/UNICEF estimates of national
immunization
coverage](https://data.unicef.org/resources/dataset/immunization/), 2025
revision, series `IM_DTP3`, accessed 21 December 2026 via the UNICEF
Data Warehouse ([CC BY 3.0
IGO](https://creativecommons.org/licenses/by/3.0/igo/)). The 90%
threshold is illustrative. The calculations are our own.

``` r

dtp <- data.frame(
  iso3 = rep(c("LAO", "PHL", "VNM"), each = 11),
  year = rep(2015:2025, 3),
  value_num = c(82, 82, 78, 75, 66, 61, 65, 70, 74, 67, 67,
                76, 84, 84, 84, 84, 83, 69, 84, 89, 71, 71,
                97, 96, 94, 75, 89, 94, 83, 91, 65, 97, 97)
)
benchmark <- dsir_target(value = 90, direction = "higher", unit = "percent")
check_window <- function(first) {
  scenario <- dsir_project(
    dtp, by = "iso3", start = first, end = 2025, to = 2030,
    scale = "logit", bounds = c(0, 100), unit = "percent",
    edition = "WUENIC 2025", direction = "higher"
  )
  dsir_assess(scenario, benchmark)
}
long <- check_window(2015)
recent <- check_window(2020)
show <- c("iso3", "start_year", "end_value", "projected", "status")
rbind(long$results[, show], recent$results[, show])
#> # A tibble: 6 × 5
#>   iso3  start_year end_value projected status             
#>   <chr>      <int>     <dbl>     <dbl> <chr>              
#> 1 LAO         2015        67      58.0 acceleration_needed
#> 2 PHL         2015        71      67.2 acceleration_needed
#> 3 VNM         2015        97      96.5 achieved           
#> 4 LAO         2020        67      72.3 acceleration_needed
#> 5 PHL         2020        71      62.4 acceleration_needed
#> 6 VNM         2020        97      99.0 achieved
```

``` r

plot(long)
```

![The 2015 to 2025 trends for Lao PDR and the Philippines project below
90 percent. Viet Nam stays above 90
percent.](projections_files/figure-html/wpr-chart-1.png)

For Lao PDR both scenarios start from 67% in 2025. Starting the
regression in 2015 gives about 58% in 2030. Starting in 2020 gives about
72%. The sign of the fitted slope changes. Both paths fall short of 90%.
Show the decision alongside its sensitivity to the choice of years.

## Report the assumptions

Report the data source and edition, time window, transformation, anchor,
treatment of worsening trends, target definition, geographic scope and
any unassessable groups. Inspect `results`, `diagnostics` and `metadata`
before sharing a chart. New estimates can change previous judgements
even if the policy goal remains the same.
