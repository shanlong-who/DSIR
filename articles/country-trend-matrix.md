# Compare country health indicator trends

``` r

library(DSIR)
library(dplyr)
library(tibble)
```

Start with an explicit indicator definition, source, provider,
population stratum and year window. The example has two WHO GHO
indicators and three Western Pacific countries. Its offline observations
are illustrative. The same checks apply to actual downloads with
recorded query metadata.

``` r

plan <- tribble(
  ~label, ~source, ~backend, ~code, ~population, ~first.year, ~last.year, ~unit,
  "Measles second dose", "gho", "xmart", "MCV2", "Children eligible for MCV2", 2022L, 2024L, "percent",
  "Skilled birth attendance", "gho", "xmart", "MDG_0000000025", "Live births", 2019L, 2021L, "percent"
)
plan$dimensions <- list(NULL, NULL)
areas <- c("PHL", "FJI", "KIR")
use.live <- identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
```

## Confirm the requested observations

The default is an offline exercise. For a live report, check the
indicator definitions and population codes, then set `use.live <- TRUE`
after the plan and run all remaining blocks in order. When rendering,
setting `DSIR_RUN_LIVE_TESTS=true` also enables live queries.

This separate live check uses `wpro_cty` for the 28 Western Pacific
Member States in 2024. The 38 countries and areas in
`subset(who_areas, who_region == "WPR")` include 10 other areas. The
matrix below uses only the three countries in `areas`.

``` r

if (use.live) {
  mcv2 <- gho_data("MCV2", "country", wpro_cty, year_from = 2024, year_to = 2024,
    backend = "xmart", keep_dimensions = TRUE, keep_metadata = TRUE)
  mcv2.check <- dsir_check_coverage(mcv2, wpro_cty, 2024)
  print(count(mcv2.check, status))
}
```

Both modes use the same screening function. The illustrative table is
used only offline. It has no retrieval record, so an absent row stays
unverified.

``` r

observations <- tribble(
  ~IndicatorCode, ~SpatialDim, ~TimeDim, ~NumericValue,
  "MCV2", "PHL", 2022L, 69.84,
  "MCV2", "PHL", 2023L, 70.10,
  "MCV2", "PHL", 2024L, 71.24,
  "MCV2", "FJI", 2022L, 84.81,
  "MCV2", "FJI", 2023L, 84.86,
  "MCV2", "FJI", 2024L, 85.14,
  "MCV2", "KIR", 2022L, 49.40,
  "MCV2", "KIR", 2023L, NA_real_,
  "MCV2", "KIR", 2024L, 47.30,
  "MDG_0000000025", "PHL", 2019L, 92.10,
  "MDG_0000000025", "PHL", 2020L, 92.40,
  "MDG_0000000025", "PHL", 2021L, 93.70,
  "MDG_0000000025", "FJI", 2019L, 99.94,
  "MDG_0000000025", "FJI", 2020L, NA_real_,
  "MDG_0000000025", "FJI", 2021L, 99.89,
  "MDG_0000000025", "KIR", 2019L, 91.00,
  "MDG_0000000025", "KIR", 2020L, 91.30,
  "MDG_0000000025", "KIR", 2021L, NA_real_
)

screen_indicator <- function(selection, areas, observations = NULL) {
  stopifnot(identical(selection$source, "gho"))
  if (is.null(observations)) {
    values <- gho_data(selection$code, "country", areas,
      year_from = selection$first.year, year_to = selection$last.year,
      backend = selection$backend, dimensions = selection$dimensions[[1L]],
      keep_dimensions = TRUE, keep_metadata = TRUE)
  } else {
    raw <- observations %>%
      filter(IndicatorCode == selection$code) %>%
      mutate(IndicatorName = selection$label, TimeDimType = "YEAR", Unit = selection$unit)
    values <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  }
  dsir_check_coverage(values, areas, seq.int(selection$first.year, selection$last.year)) %>%
    mutate(label = selection$label, planned.population = selection$population, .before = 1)
}
```

## Choose the input for the matrix

With `use.live` enabled, the function downloads each indicator from
xMart. The population note describes the intended definition. Use
`dimensions` for exact published subgroup codes when needed. Check the
actual backend and resolve failures or ambiguous strata before
interpreting results. All subsequent tables use the same `audit`. A
failed download never substitutes practice data.

``` r

data.input <- if (use.live) NULL else observations
audit <- bind_rows(lapply(seq_len(nrow(plan)), function(i) {
  screen_indicator(plan[i, ], areas, data.input)
})) %>%
  mutate(dataset = if (use.live) "Live" else "Illustrative", .before = 1)
audit %>%
  select(dataset, label, iso3, year, backend, indicator, unit, status, value_num, reason)
```

    ## # A tibble: 18 × 10
    ##    dataset     label iso3   year backend indicator unit  status value_num reason
    ##    <chr>       <chr> <chr> <int> <chr>   <chr>     <chr> <chr>      <dbl> <chr> 
    ##  1 Illustrati… Meas… PHL    2022 NA      MCV2      perc… obser…      69.8 NA    
    ##  2 Illustrati… Meas… PHL    2023 NA      MCV2      perc… obser…      70.1 NA    
    ##  3 Illustrati… Meas… PHL    2024 NA      MCV2      perc… obser…      71.2 NA    
    ##  4 Illustrati… Meas… FJI    2022 NA      MCV2      perc… obser…      84.8 NA    
    ##  5 Illustrati… Meas… FJI    2023 NA      MCV2      perc… obser…      84.9 NA    
    ##  6 Illustrati… Meas… FJI    2024 NA      MCV2      perc… obser…      85.1 NA    
    ##  7 Illustrati… Meas… KIR    2022 NA      MCV2      perc… obser…      49.4 NA    
    ##  8 Illustrati… Meas… KIR    2023 NA      MCV2      perc… missi…      NA   The e…
    ##  9 Illustrati… Meas… KIR    2024 NA      MCV2      perc… obser…      47.3 NA    
    ## 10 Illustrati… Skil… PHL    2019 NA      MDG_0000… perc… obser…      92.1 NA    
    ## 11 Illustrati… Skil… PHL    2020 NA      MDG_0000… perc… obser…      92.4 NA    
    ## 12 Illustrati… Skil… PHL    2021 NA      MDG_0000… perc… obser…      93.7 NA    
    ## 13 Illustrati… Skil… FJI    2019 NA      MDG_0000… perc… obser…      99.9 NA    
    ## 14 Illustrati… Skil… FJI    2020 NA      MDG_0000… perc… missi…      NA   The e…
    ## 15 Illustrati… Skil… FJI    2021 NA      MDG_0000… perc… obser…      99.9 NA    
    ## 16 Illustrati… Skil… KIR    2019 NA      MDG_0000… perc… obser…      91   NA    
    ## 17 Illustrati… Skil… KIR    2020 NA      MDG_0000… perc… obser…      91.3 NA    
    ## 18 Illustrati… Skil… KIR    2021 NA      MDG_0000… perc… missi…      NA   The e…

``` r

count(audit, dataset, label, status)
```

    ## # A tibble: 4 × 4
    ##   dataset      label                    status            n
    ##   <chr>        <chr>                    <chr>         <int>
    ## 1 Illustrative Measles second dose      missing_value     1
    ## 2 Illustrative Measles second dose      observed          8
    ## 3 Illustrative Skilled birth attendance missing_value     2
    ## 4 Illustrative Skilled birth attendance observed          7

## Calculate at full precision

Here each country uses the first and last eligible estimate within the
declared window. Keep both actual years because countries can have
different endpoints. For a strict same-period comparison, require both
planned years instead. Changes are in percentage points for these two
indicators.

``` r

compare_cell <- function(data) {
  eligible <- data[data$status == "observed", , drop = FALSE]
  flag <- if (any(data$status == "request_failed")) {
    "request_failed"
  } else if (any(data$status == "needs_review")) {
    "needs_review"
  } else if (nrow(eligible) < 2L) {
    "insufficient_years"
  } else "compared"

  ends <- match(c(min(data$year), max(data$year)), eligible$year)
  if (flag == "compared") ends <- c(which.min(eligible$year), which.max(eligible$year))
  tibble(status = flag, first.year = eligible$year[ends[1L]],
    last.year = eligible$year[ends[2L]], first.value = eligible$value_num[ends[1L]],
    last.value = eligible$value_num[ends[2L]],
    change = if (flag == "compared") diff(eligible$value_num[ends]) else NA_real_)
}

cells <- audit %>%
  reframe(compare_cell(pick(year, status, value_num)), .by = c(dataset, label, iso3))
cells
```

    ## # A tibble: 6 × 9
    ##   dataset label iso3  status first.year last.year first.value last.value  change
    ##   <chr>   <chr> <chr> <chr>       <int>     <int>       <dbl>      <dbl>   <dbl>
    ## 1 Illust… Meas… PHL   compa…       2022      2024        69.8       71.2  1.40  
    ## 2 Illust… Meas… FJI   compa…       2022      2024        84.8       85.1  0.330 
    ## 3 Illust… Meas… KIR   compa…       2022      2024        49.4       47.3 -2.10  
    ## 4 Illust… Skil… PHL   compa…       2019      2021        92.1       93.7  1.60  
    ## 5 Illust… Skil… FJI   compa…       2019      2021        99.9       99.9 -0.0500
    ## 6 Illust… Skil… KIR   compa…       2019      2020        91         91.3  0.300

## Format and review the matrix

Calculate direction from the unrounded values. If the shown endpoint
values tie while the estimates differ, flag that cell for the reader.
Keep the annual audit and the full-precision cell table with the
formatted matrix.

``` r

display <- cells %>%
  mutate(direction = case_when(
    is.na(change) ~ NA_character_,
    change > 0 ~ "Increased",
    change < 0 ~ "Decreased",
    TRUE ~ "Unchanged"
  ),
  tied.display = !is.na(change) & change != 0 &
    sprintf("%.1f", first.value) == sprintf("%.1f", last.value),
  cell = if_else(status == "compared",
    sprintf("%s %.1f to %s %.1f (%s%s)", first.year, first.value, last.year,
      last.value, direction, if_else(tied.display, ", unrounded", "")),
    status))

management <- reshape(as.data.frame(select(display, dataset, label, iso3, cell)),
  idvar = c("dataset", "label"), timevar = "iso3", direction = "wide")
names(management) <- sub("^cell\\.", "", names(management))
management
```

    ##        dataset                    label                                PHL
    ## 1 Illustrative      Measles second dose 2022 69.8 to 2024 71.2 (Increased)
    ## 4 Illustrative Skilled birth attendance 2019 92.1 to 2021 93.7 (Increased)
    ##                                             FJI
    ## 1            2022 84.8 to 2024 85.1 (Increased)
    ## 4 2019 99.9 to 2021 99.9 (Decreased, unrounded)
    ##                                  KIR
    ## 1 2022 49.4 to 2024 47.3 (Decreased)
    ## 4 2019 91.0 to 2020 91.3 (Increased)

For a workbook, retain the matrix, the full-precision cells and the
annual audit as separate sheets. Record the source, indicator definition
and selection with the report so another analyst can rerun and verify
it.
