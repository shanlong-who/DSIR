test_that("a shared SDG series keeps the requested indicator and all original links", {
  body <- paste0(
    '{"data":[{"indicator":["1.5.1","11.5.1","13.1.1"],',
    '"series":"VC_DSR_MISS","seriesDescription":"Missing persons",',
    '"geoAreaCode":"608","timePeriodStart":2023,"value":"8"}],',
    '"pageNumber":1,"totalPages":1,"totalElements":1}'
  )
  httr2::with_mocked_responses(who_page(body), {
    out <- sdg_data("11.5.1", keep_metadata = TRUE)
    expect_identical(out$id, "11.5.1")
    expect_identical(out$indicator, "Missing persons")
    expect_identical(out$indicator_codes[[1]], c("1.5.1", "11.5.1", "13.1.1"))
  })
  httr2::with_mocked_responses(who_page(body), {
    raw <- sdg_data("13.1.1", clean = FALSE)
    expect_identical(sdg_clean(raw)$id, "13.1.1")
  })
})

test_that("SDG code matching is per observation and preserves source order", {
  raw <- tibble::tibble(indicator = list(
    c("4.7.1", "12.8.1", "13.3.1"), c("4.7.1", "13.3.1"), "3.1.1",
    c("1.5.1", "11.5.1"), character()
  ))
  expect_identical(sdg_clean(raw)$id, c("4.7.1", "4.7.1", "3.1.1", "1.5.1", NA_character_))
  requested <- .dsi_record(raw, "sdg", "unsdg", "example",
    query = list(indicator = c("13.3.1", "12.8.1")))
  out <- sdg_clean(requested, keep_metadata = TRUE)
  expect_identical(out$id, c("12.8.1", "13.3.1", "3.1.1", "1.5.1", NA_character_))
  expect_identical(out$indicator_codes, raw$indicator)
})

test_that("rectangular SDG links retain their row association", {
  links <- rbind(c("1.5.1", "11.5.1"), c("4.7.1", "12.8.1"))
  raw <- .dsi_record(tibble::tibble(indicator = links), "sdg", "unsdg", "example",
    query = list(indicator = c("11.5.1", "12.8.1")))
  out <- sdg_clean(raw, keep_metadata = TRUE)
  expect_identical(out$id, c("11.5.1", "12.8.1"))
  expect_identical(out$indicator_codes, list(links[1, ], links[2, ]))
})

test_that("omitted wealth quintiles that collapse GHO keys trigger a warning", {
  raw <- tibble::tibble(
    Provider = "xmart", IndicatorCode = "MDG_0000000007", IndicatorName = "Example",
    SpatialDim = "PHL", TimeDim = 2023L, Dim1 = "SEX_BTSX", Dim1Type = "SEX",
    Dim2 = "AGEGROUP_Y_LT5", Dim2Type = "AGEGROUP", Dim3 = NA_character_,
    DIM_SEX = "TOTAL", DIM_AMR_GLASS_AWARE = NA_character_,
    DIM_POP_WEALTH_QUINTILE = c("TOTL", paste0("WQ", 1:5)), NumericValue = 1:6
  )
  expect_warning(compact <- gho_clean(raw), "dim_pop_wealth_quintile",
    class = "dsir_dimension_loss")
  expect_identical(names(compact), names(.dsi_clean_schema()))
  expect_true(all(is.na(compact$dim3)))
  expect_identical(compact$value_num, as.numeric(1:6))
  expect_no_warning(full <- gho_clean(raw, keep_dimensions = TRUE))
  expect_identical(full$dim_pop_wealth_quintile, raw$DIM_POP_WEALTH_QUINTILE)
  expect_identical(full$dim_sex, raw$DIM_SEX)
  expect_identical(full$dim3, compact$dim3)

  # A varying field is harmless for this check if it agrees within each key.
  raw$TimeDim <- rep(2021:2023, each = 2L)
  raw$DIM_POP_WEALTH_QUINTILE <- rep(c("WQ1", "WQ2", "WQ3"), each = 2L)
  expect_no_warning(gho_clean(raw))
  raw$DIM_POP_WEALTH_QUINTILE[3] <- NA_character_
  expect_warning(gho_clean(raw, keep_metadata = TRUE), class = "dsir_dimension_loss")
})

test_that("time ranges labelled YEAR keep their source detail and warn once", {
  raw <- tibble::tibble(SpatialDim = "PHL", TimeDim = c(NA_integer_, 2023L, NA_integer_),
    TimeDimType = "YEAR", TimeDimensionValue = c("2019-2022", "2023", "2016-2024"))
  expect_warning(out <- gho_clean(raw, keep_metadata = TRUE), "2 rows",
    class = "dsir_year_precision_loss")
  expect_identical(dsir_metadata(out)$cleaning$year_precision_lost, 2L)
  expect_identical(out$year, c(2023L, NA_integer_, NA_integer_))
  expect_identical(out$time_detail, c("2023", "2019-2022", "2016-2024"))
  imported <- tibble::tibble(TimeDim = "2019-2022")
  expect_warning(out <- gho_clean(imported, keep_metadata = TRUE),
    class = "dsir_year_precision_loss")
  expect_identical(out$time_detail, "2019-2022")
})

test_that("release origin is preserved only where recorded", {
  raw <- tibble::tibble(Provider = c("release", "unknown"), TimeDim = 2022:2023)
  expect_identical(gho_clean(raw, keep_metadata = TRUE)$provider, c("release", NA_character_))
  raw$Provider <- NULL
  attr(raw, "who_provenance") <- list(backend = "release")
  expect_identical(gho_clean(raw, keep_metadata = TRUE)$provider, rep("release", 2))
})
