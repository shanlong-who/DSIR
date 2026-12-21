test_that("historical rates agree with aarr on irregular calendars", {
  x <- data.frame(year = c(2022, 2014, 2018, 2016), value_num = c(42, 58, 51, 55))
  r <- dsir_trend(x, ci = TRUE, conf_level = 0.9)
  ref <- aarr(x$year, x$value_num, ci = TRUE, conf_level = 0.9)
  expect_s3_class(r, "dsir_trend")
  expect_equal(r$by, character())
  expect_equal(r$results$start_year, 2014)
  expect_equal(r$results$end_year, 2022)
  expect_equal(r$results$span, 8)
  expect_equal(r$results$missing_years, 5)
  expect_match(r$diagnostics$flags, "gaps")
  expect_equal(r$trajectories$year, sort(x$year))
  expect_equal(r$results$absolute_change, -16)
  expect_equal(r$results$relative_change, -16 / 58)
  expect_equal(r$results$annual_change, -2)
  expect_equal(r$results$trend, "decreasing")
  expect_equal(r$results$aarr, unname(ref["aarr"]))
  expect_equal(r$results$aarr_lower, unname(ref["lower"]))
  expect_equal(r$results$aarr_upper, unname(ref["upper"]))
  expect_equal(r$results$slope, log1p(-r$results$aarr))
  two <- dsir_trend(x, start = 2016, end = 2018, ci = TRUE)
  expect_match(two$results$flags, "sparse")
  expect_true(is.na(two$results$slope_lower))
  expect_equal(two$trajectories$year, c(2014, 2016, 2018))
  expect_equal(dsir_trend(x, method = "endpoint")$results$aarr,
               1 - (42 / 58)^(1 / 8))
  expect_error(dsir_trend(x, method = "endpoint", ci = TRUE), "regression")
})

test_that("series are grouped using explicit keys or recognised strata", {
  x <- expand.grid(iso3 = c("PHL", "LAO"), sex = c("F", "M"), year = 2018:2021)
  x$value_num <- 80 + x$year - 2018
  r <- dsir_trend(x, scale = "identity", unit = "percent", edition = "v2")
  expect_equal(r$by, c("iso3", "sex"))
  expect_equal(nrow(r$results), 4L)
  expect_equal(r$results$slope, rep(1, 4L))
  expect_true(all(is.na(r$results$aarr)))
  expect_equal(r$metadata$unit, "percent")
  expect_equal(r$metadata$edition, "v2")
  expect_error(dsir_trend(x, by = "iso3"), "strata")
  expect_error(dsir_trend(x, by = "sex"), "location|country")
  expect_error(dsir_trend(x, by = "not_a_key"), "grouping")
  expect_error(dsir_trend(transform(x, projected = 1), by = "projected"), "reserved")
  expect_error(dsir_trend(transform(x, unit = rep(c("count", "percent"), 8))), "unit")
  expect_error(dsir_trend(transform(x, unit = "count"), unit = "percent"), "unit")
  expect_error(dsir_trend(transform(x, edition = "v1"), edition = "v2"), "edition")
  expect_error(dsir_trend(transform(x, time_type = "month")), "annual")
})

test_that("invalid groups survive and cannot change the estimates of valid groups", {
  x <- data.frame(country = rep(LETTERS[1:6], each = 3L),
                  year = rep(2018:2020, 6L),
                  value_num = c(5, 4, 3, 4, 2, 5, 3, 0, 1, NA, 6, NA,
                                1, Inf, 2, NA, NA, NA))
  x$year[6] <- 2019
  z <- dsir_trend(x, method = "endpoint")
  expect_equal(z$results$country, LETTERS[1:6])
  expect_equal(z$results$diagnostic, c(NA, "duplicate_year", "non_positive",
                                      "insufficient_data", "non_finite", "no_data"))
  expect_true(all(is.na(z$results$slope[-1])))
  expect_equal(z$results$end_value[4], 6)
  expect_equal(z$results$slope[1], log(3 / 5) / 2)
  expect_false(anyDuplicated(z$trajectories[c("country", "year")]) > 0)
})

test_that("observations at requested boundaries are mandatory", {
  x <- data.frame(date = 2001:2005, score = c(80, NA, 81, 83, 80))
  fit <- function(...) dsir_trend(x, year = "date", value = "score", ...)
  expect_equal(fit(start = 2002)$results$diagnostic, "missing_start")
  expect_equal(fit(end = 2010)$results$diagnostic, "missing_end")
  expect_match(fit()$results$flags, "direction_reversal")
  expect_error(fit(end = 1999, start = 2002), "start")
  expect_error(fit(start = 1998.5), "year")
  expect_error(fit(conf_level = 1), "conf_level")
  expect_error(dsir_trend(x), "columns")
  expect_error(dsir_trend(data.frame(year = NA_real_, value_num = 1)), "years")
  expect_error(dsir_trend(data.frame(year = 2001:2002, value_num = c("1", "2"))), "numeric")
})

test_that("cleaned DSIR data retain metadata and reject lost context", {
  raw <- tibble::tibble(
    IndicatorCode = "EXAMPLE", IndicatorName = "Illustrative indicator",
    SpatialDim = rep(c("PHL", "LAO"), each = 3), TimeDim = rep(2021:2023, 2),
    NumericValue = c(12, 11, 10, 15, 14, 13), Unit = "percent"
  )
  x <- gho_clean(raw)
  r <- dsir_trend(x)
  expect_equal(r$by, "iso3")
  expect_equal(r$metadata$indicator_id, "EXAMPLE")
  expect_equal(r$metadata$unit, "percent")
  expect_equal(r$metadata$provenance$cleaning$function_name, "gho_clean")
  raw$Unit[1] <- "count"
  expect_error(dsir_trend(gho_clean(raw)), "omitted|unit")
})

test_that("flat observations stay flat on both reporting scales", {
  x <- data.frame(year = 2010:2023, value_num = 25)
  result <- dsir_trend(x, ci = TRUE)$results
  expect_identical(result$slope, 0)
  expect_identical(result$aarr, 0)
  expect_identical(result$aarr_lower, 0)
  expect_identical(result$aarr_upper, 0)
})
