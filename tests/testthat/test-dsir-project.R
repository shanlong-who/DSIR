test_that("fixed periods give the same endpoint projection as a constant annual decline", {
  x <- data.frame(year = c(2010, 2015, 2023, 2024), value_num = c(50, 44, 32, 30))
  p <- dsir_project(x, start = 2010, end = 2023, method = "endpoint")
  expect_s3_class(p, "dsir_projection")
  expect_equal(p$results$projected, 32 * (32 / 50)^(7 / 13))
  expect_equal(p$results$projected, 32 * (1 - p$results$aarr)^7)
  expect_equal(p$trajectories$year, c(2010, 2015, 2023:2030))
  expect_equal(p$trajectories$type, rep(c("historical", "projected"), c(3, 7)))
  expect_equal(p$trajectories$value[4], 32 * (32 / 50)^(1 / 13))
  expect_equal(dsir_project(dsir_trend(x), to = 2035)$results,
               dsir_project(x, to = 2035)$results)
  expect_error(dsir_project(dsir_trend(x), scale = "identity"), "fitting")
})

test_that("scenario, fitted and observed anchor choices are explicit", {
  x <- data.frame(year = 2019:2021, value_num = c(50, 40, 60))
  fit <- dsir_trend(x, scale = "identity")
  p <- dsir_project(fit, to = 2022)
  expect_equal(p$results$projected, 65)
  expect_equal(dsir_project(fit, to = 2022, anchor = "fitted")$results$projected, 60)
  held <- dsir_project(fit, to = 2022, worsening = "hold", direction = "lower")
  expect_equal(held$results$projected, 60)
  expect_equal(held$results$slope, 5)
  expect_equal(held$results$applied_slope, 0)
  expect_equal(dsir_project(fit, to = 2022, rate = -1)$results$projected, 59)
  expect_equal(dsir_project(fit, to = 2022, worsening = "hold", direction = "higher",
                            rate = -1)$results$projected, 60)
  expect_equal(dsir_project(x, to = 2025, rate = log(0.97))$results$projected, 60 * 0.97^4)
  expect_error(dsir_project(x, worsening = "hold"), "direction")
  expect_error(dsir_project(x, method = "endpoint", anchor = "fitted"), "anchor")
  expect_error(dsir_project(x, method = "constant", rate = 1), "rate")
  expect_error(dsir_project(x, rate = Inf), "rate")
  expect_error(dsir_project(x, to = c(2030, 2035)), "year")
})

test_that("logit projections use the original bounds and reject endpoints", {
  x <- data.frame(year = 2022:2023, value_num = c(50, 80))
  p <- dsir_project(x, to = 2024, scale = "logit", bounds = c(0, 100))
  expect_equal(p$results$projected, 100 * 16 / 17)
  expect_equal(p$results$slope, log(4))
  expect_equal(dsir_project(x, scale = "logit")$results$diagnostic, "outside_bounds")
  x$value_num[2] <- 100
  b <- dsir_project(x, scale = "logit", bounds = c(0, 100))
  expect_equal(b$results$diagnostic, "logit_boundary")
  expect_equal(b$results$end_value, 100)
  expect_true(is.na(b$results$projected))
  expect_equal(dsir_project(x, method = "constant", scale = "logit",
                            bounds = c(0, 100))$results$projected, 100)
  expect_error(dsir_project(x, scale = "logit", bounds = c(0, Inf)), "bounds")
})

test_that("invalid future values are marked, and one point can anchor a supplied scenario", {
  x <- data.frame(year = 2022:2023, value_num = c(90, 95))
  p <- dsir_project(x, to = 2025, scale = "identity", bounds = c(0, 100))
  expect_equal(p$results$diagnostic, "projection_out_of_bounds")
  expect_equal(p$trajectories$value, c(90, 95, 100, NA))
  expect_match(p$diagnostics$flags, "long_horizon")
  one <- x[1, ]
  expect_true(is.na(dsir_project(one)$results$projected))
  expect_equal(dsir_project(one, method = "constant")$results$projected, 90)
  expect_equal(dsir_project(one, scale = "identity", rate = -2)$results$projected, 74)
  expect_true(is.na(dsir_project(one, end = 2023, rate = -2)$results$projected))
  expect_equal(dsir_project(one, to = 2022)$results$projected, 90)
  gap <- dsir_project(one, to = 2018)
  expect_equal(gap$results$diagnostic, "missing_target_year")
  expect_true(is.na(gap$results$projected))
})

test_that("retrospective and future requests respect each series' own history", {
  x <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 2),
                  year = c(2018, 2023, 2016, 2018), value_num = c(30, 26, 10, 12))
  r <- dsir_project(x, to = 2023, scale = "identity")
  expect_equal(r$results$projected, c(26, 17))
  expect_match(r$results$flags[2], "older_series")
  expect_equal(r$trajectories$iso3[r$trajectories$type == "projected"], rep("BBB", 5))
  m <- dsir_project(x, to = 2023, end = 2011, scale = "identity")
  expect_equal(nrow(m$trajectories), 0)
  expect_true(all(is.na(m$results$projected)))
})

test_that("exact log endpoints stay exact without rounding nearby projections", {
  x <- data.frame(year = c(2010, 2020), value_num = c(100, 50))
  for (method in c("endpoint", "regression")) {
    fit <- dsir_project(x, method = method)
    expect_identical(fit$results$projected, 25)
    higher <- transform(x, value_num = c(100, 50 + 1e-11))
    expect_gt(dsir_project(higher, method = method)$results$projected, 25)
    lower <- transform(x, value_num = c(100, 50 - 1e-11))
    expect_lt(dsir_project(lower, method = method)$results$projected, 25)
  }
  zero <- transform(x, value_num = c(100, 1e-300))
  expect_equal(dsir_project(zero)$results$diagnostic, "projection_out_of_bounds")
  expect_true(is.na(dsir_project(zero)$results$projected))
  huge <- transform(x, value_num = c(1e-300, 1e300))
  expect_equal(dsir_project(huge)$results$diagnostic, "projection_out_of_bounds")
  # An infinite intermediate factor can correspond to a finite result.
  small <- transform(x, value_num = c(1e-300, 1e-100))
  expect_equal(dsir_project(small, to = 2040)$results$projected, 1e300)
})

test_that("observations after the cutoff cannot influence the fitted trajectory", {
  d <- data.frame(year = 2017:2023, value_num = c(84, 80, 77, 73, 70, 65, 1))
  before <- dsir_project(d[1:6, ], end = 2022)
  extended <- dsir_project(d, end = 2022)
  expect_identical(before$results, extended$results)
  expect_identical(before$trajectories, extended$trajectories)
  none <- dsir_project(d, end = 2010)
  expect_true(is.na(none$results$start_value))
  expect_true(is.na(none$results$end_value))
  expect_true(none$results$start_year <= 2010)
  empty <- dsir_project(transform(d, value_num = NA))
  expect_equal(empty$results$diagnostic, "no_data")
  expect_true(is.na(empty$results$projected))
})
