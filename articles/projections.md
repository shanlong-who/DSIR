# Project health indicators and assess targets

If a country’s mortality rate has already reached a target, can the
trend still put attainment at risk? Work through two simulated
countries, then repeat the analysis after a data revision. Finally, use
vaccination estimates from three Western Pacific countries.

## Install DSIR 1.1.1 from GitHub

DSIR 1.1.0 introduced six functions for trends, projections and target
assessment. Use **DSIR 1.1.1 or later** for the data checks, sensitivity
analysis, rounding flags, compact summary and revision chart in this
tutorial. CRAN 1.0.0 predates both versions. Run this block once online
in a fresh R session. After installation the examples run offline.

``` r

if (!requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes")
}
remotes::install_github("shanlong-who/DSIR@v1.1.1", upgrade = "never")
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
#> [1] '1.1.1'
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

## Check the years before fitting

Both countries have the two endpoints needed for this scenario. The four
missing years in each series are worth reporting. A missing endpoint
would block the calculation. Check `blocking` to tell these cases apart.

``` r

check <- dsir_preflight(
  old, by = "country", start = 2018, end = 2024, method = "endpoint",
  scale = "log", unit = mortality.unit, target = goal
)
check$results[, c("country", "n_eligible", "earliest_start", "ready")]
#> # A tibble: 2 × 4
#>   country n_eligible earliest_start ready
#>   <chr>        <int>          <int> <lgl>
#> 1 A                3           2018 TRUE 
#> 2 B                3           2018 TRUE
check$issues
#> # A tibble: 8 × 4
#>   country  year issue        blocking
#>   <chr>   <int> <chr>        <lgl>   
#> 1 A        2019 missing_year FALSE   
#> 2 A        2020 missing_year FALSE   
#> 3 A        2022 missing_year FALSE   
#> 4 A        2023 missing_year FALSE   
#> 5 B        2019 missing_year FALSE   
#> 6 B        2020 missing_year FALSE   
#> 7 B        2022 missing_year FALSE   
#> 8 B        2023 missing_year FALSE
```

The earliest usable start is a diagnostic. Changing the window changes
the question, so choose the years explicitly.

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
summary(assessment, compact = TRUE)
#> # A tibble: 1 × 12
#>   total current_known current_met projected_known projected_met at_risk
#>   <int>         <int>       <int>           <int>         <int>   <int>
#> 1     2             2           1               2             1       1
#> # ℹ 6 more variables: rounding_risk <int>, achieved <int>, on_track <int>,
#> #   acceleration_needed <int>, not_met <int>, insufficient_data <int>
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

The compact summary counts one country meeting the target now and one in
2030. They are different countries. The `at_risk` count makes the
potential loss of attainment visible even when the total stays the same.

``` r

plot(assessment)
```

![The projected under-five mortality rate is below 25 in country A and
above 25 in country B in
2030.](projections_files/figure-html/target-path-1.png)

### Check what rounding could hide

Suppose a separate projection gives 25.24. At zero decimal places it
looks equal to the ceiling of 25. DSIR compares the original values. Use
`digits` to check the precision planned for your report.

``` r

example.point <- data.frame(end_year = 2024, end_value = 26,
                            target_year = 2030, projected = 25.24,
                            unit = mortality.unit)
near <- dsir_assess(example.point, goal, digits = 0)
near$results[, c("projected", "target_value", "projected_met", "rounding_risk")]
#> # A tibble: 1 × 4
#>   projected target_value projected_met rounding_risk
#>       <dbl>        <dbl> <lgl>         <lgl>        
#> 1      25.2           25 FALSE         TRUE
```

Here `projected_met` is false and `rounding_risk` is true. Show more
decimal places. Check `current_rounding_risk` for the latest value too.

### Change the assumption about worsening trends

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
change$table[, c("country", "stage", "edition", "end_year",
                 "projected", "target_value", "projected_met")]
#> # A tibble: 6 × 7
#>   country stage edition end_year projected target_value projected_met
#>   <chr>   <chr> <chr>      <dbl>     <dbl>        <dbl> <lgl>        
#> 1 A       A     First       2024      22.5           25 TRUE         
#> 2 A       B     Second      2024      25.6           25 FALSE        
#> 3 A       C     Second      2025      24.4           25 TRUE         
#> 4 B       A     First       2024      26.9           25 FALSE        
#> 5 B       B     Second      2024      26.9           25 FALSE        
#> 6 B       C     Second      2025      25.4           25 FALSE
change$results[, c("country", "revision_changed", "extension_changed",
                   "overall_changed")]
#> # A tibble: 2 × 4
#>   country revision_changed extension_changed overall_changed
#>   <chr>   <lgl>            <lgl>             <lgl>          
#> 1 A       TRUE             TRUE              FALSE          
#> 2 B       FALSE            FALSE             FALSE
```

For country A, read the three calculations in order.

1.  The first edition through 2024 gives 22.5.
2.  The second edition over the same years gives 25.6.
3.  Extending the second edition through 2025 gives about 24.4.

``` r

plot(change, type = "revision")
```

![Country A crosses above 25 under the revised estimates and back below
25 when 2025 is included. Country B remains above 25 in all three
runs.](projections_files/figure-html/revision-chart-1.png)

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

Use
[`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
to compare two fitting windows. Put the reference scenario first. Both
scenarios use the same edition, threshold and deadline.

``` r

dtp <- data.frame(
  iso3 = rep(c("LAO", "PHL", "VNM"), each = 11),
  year = rep(2015:2025, 3),
  value_num = c(82, 82, 78, 75, 66, 61, 65, 70, 74, 67, 67,
                76, 84, 84, 84, 84, 83, 69, 84, 89, 71, 71,
                97, 96, 94, 75, 89, 94, 83, 91, 65, 97, 97)
)
benchmark <- dsir_target(value = 90, direction = "higher", unit = "percent")
windows <- dsir_sensitivity(
  dtp, benchmark, by = "iso3", end = 2025, edition = "WUENIC 2025",
  scenarios = list(main = list(start = 2015), recent = list(start = 2020)),
  scale = "logit", bounds = c(0, 100), unit = "percent"
)
windows$summary
#> # A tibble: 1 × 10
#>   reference scenario total paired changed gained  lost neither newly_met
#>   <chr>     <chr>    <int>  <int>   <int>  <int> <int>   <int>     <int>
#> 1 main      recent       3      3       0      0     0       0         0
#> # ℹ 1 more variable: newly_missed <int>
windows$results[, c("iso3", "reference_projected", "projected",
                    "eligibility", "changed")]
#> # A tibble: 3 × 5
#>   iso3  reference_projected projected eligibility changed
#>   <chr>               <dbl>     <dbl> <chr>       <lgl>  
#> 1 LAO                  58.0      72.3 paired      FALSE  
#> 2 PHL                  67.2      62.4 paired      FALSE  
#> 3 VNM                  96.5      99.0 paired      FALSE
```

All three countries are assessable under both scenarios (`paired`).
Count changes in projected attainment only within that group. The
`gained` and `lost` counts refer to changes in data eligibility. The
chart shows the reference scenario.

``` r

plot(windows$assessments$main)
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
