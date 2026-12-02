# Reviewing a country indicator trend matrix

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
```

## Confirm the requested observations

The live example below is opt-in. For a report, verify source
definitions and population codes before downloading. Pin the provider
and retain the available dimensions and metadata. The MCV2 check shows
how to review one common year for every country in the bundled Western
Pacific vector.

``` r

mcv2 <- gho_data("MCV2", "country", wpro_cty, year_from = 2024, year_to = 2024,
  backend = "xmart", keep_dimensions = TRUE, keep_metadata = TRUE)
mcv2.check <- dsir_check_coverage(mcv2, wpro_cty, 2024)
count(mcv2.check, status)
```

For this offline walkthrough, screen a small fixed table against the
same kind of requested grid. The illustrative table has no retrieval
record, so an absent row stays unverified.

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

audit <- bind_rows(lapply(seq_len(nrow(plan)), function(i) {
  screen_indicator(plan[i, ], areas, observations)
}))
audit %>%
  select(label, iso3, year, indicator, unit, status, value_num, reason)
```

    ## # A tibble: 18 × 8
    ##    label                    iso3   year indicator  unit  status value_num reason
    ##    <chr>                    <chr> <int> <chr>      <chr> <chr>      <dbl> <chr> 
    ##  1 Measles second dose      PHL    2022 MCV2       perc… obser…      69.8 NA    
    ##  2 Measles second dose      PHL    2023 MCV2       perc… obser…      70.1 NA    
    ##  3 Measles second dose      PHL    2024 MCV2       perc… obser…      71.2 NA    
    ##  4 Measles second dose      FJI    2022 MCV2       perc… obser…      84.8 NA    
    ##  5 Measles second dose      FJI    2023 MCV2       perc… obser…      84.9 NA    
    ##  6 Measles second dose      FJI    2024 MCV2       perc… obser…      85.1 NA    
    ##  7 Measles second dose      KIR    2022 MCV2       perc… obser…      49.4 NA    
    ##  8 Measles second dose      KIR    2023 MCV2       perc… missi…      NA   The e…
    ##  9 Measles second dose      KIR    2024 MCV2       perc… obser…      47.3 NA    
    ## 10 Skilled birth attendance PHL    2019 MDG_00000… perc… obser…      92.1 NA    
    ## 11 Skilled birth attendance PHL    2020 MDG_00000… perc… obser…      92.4 NA    
    ## 12 Skilled birth attendance PHL    2021 MDG_00000… perc… obser…      93.7 NA    
    ## 13 Skilled birth attendance FJI    2019 MDG_00000… perc… obser…      99.9 NA    
    ## 14 Skilled birth attendance FJI    2020 MDG_00000… perc… missi…      NA   The e…
    ## 15 Skilled birth attendance FJI    2021 MDG_00000… perc… obser…      99.9 NA    
    ## 16 Skilled birth attendance KIR    2019 MDG_00000… perc… obser…      91   NA    
    ## 17 Skilled birth attendance KIR    2020 MDG_00000… perc… obser…      91.3 NA    
    ## 18 Skilled birth attendance KIR    2021 MDG_00000… perc… missi…      NA   The e…

For a live report, omit the illustrative observations to run the plan.
The population note describes the intended definition, while the
optional `dimensions` list applies exact published codes when needed.
The audit shows the actual backend when recorded. Review failed requests
and ambiguous strata before interpreting a country cell.

``` r

live.audit <- bind_rows(lapply(seq_len(nrow(plan)), function(i) {
  screen_indicator(plan[i, ], areas)
}))
count(live.audit, label, status)
```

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
  reframe(compare_cell(pick(year, status, value_num)), .by = c(label, iso3))
cells
```

    ## # A tibble: 6 × 8
    ##   label         iso3  status first.year last.year first.value last.value  change
    ##   <chr>         <chr> <chr>       <int>     <int>       <dbl>      <dbl>   <dbl>
    ## 1 Measles seco… PHL   compa…       2022      2024        69.8       71.2  1.40  
    ## 2 Measles seco… FJI   compa…       2022      2024        84.8       85.1  0.330 
    ## 3 Measles seco… KIR   compa…       2022      2024        49.4       47.3 -2.10  
    ## 4 Skilled birt… PHL   compa…       2019      2021        92.1       93.7  1.60  
    ## 5 Skilled birt… FJI   compa…       2019      2021        99.9       99.9 -0.0500
    ## 6 Skilled birt… KIR   compa…       2019      2020        91         91.3  0.300

## Format and review the matrix

Calculate direction from the unrounded values. If the shown endpoint
values tie while the estimates differ, flag that cell for the reader.
Keep the annual audit and the full-precision cell table with the
formatted matrix.

``` r

display <- cells %>%
  mutate(direction = case_when(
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

management <- reshape(as.data.frame(select(display, label, iso3, cell)),
  idvar = "label", timevar = "iso3", direction = "wide")
names(management) <- sub("^cell\\.", "", names(management))
management
```

    ##                      label                                PHL
    ## 1      Measles second dose 2022 69.8 to 2024 71.2 (Increased)
    ## 4 Skilled birth attendance 2019 92.1 to 2021 93.7 (Increased)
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
