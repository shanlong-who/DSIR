test_that("preflight reveals concurrent problems and later start candidates", {
  x <- data.frame(yr = c(2016, 2017, 2018, 2020), pct = c(12, 0, 18, 29))
  z <- dsir_preflight(x, year = "yr", value = "pct", start = 2015,
                      scale = "logit", bounds = c(0, 100))
  expect_identical(z$issues$year, c(2015L, 2017L, 2019L))
  expect_equal(z$issues$issue, c("missing_start", "logit_boundary", "missing_year"))
  expect_equal(z$issues$blocking, c(TRUE, TRUE, FALSE))
  r <- z$results
  expect_false(r$ready)
  expect_true(is.na(r$target_ready))
  expect_true(r$missing_start)
  expect_false(r$missing_end)
  expect_identical(r$eligible_years[[1]], c(2016L, 2018L, 2020L))
  expect_identical(r$invalid_years[[1]], 2017L)
  expect_identical(r$missing_years[[1]], c(2015L, 2019L))
  expect_equal(r$earliest_start, 2018L)
  expect_equal(r$first_eligible_year, 2016L)
  expect_equal(r$last_eligible_year, 2020L)
  expect_equal(r$n_eligible, 3L)
  expect_equal(r$start_year, 2015L)
  x$pct[2] <- 10
  ok <- dsir_preflight(x, year = "yr", value = "pct")
  expect_true(ok$results$ready)
  expect_false(ok$issues$blocking)
})

test_that("preflight isolates bad series and respects trend rules", {
  x <- data.frame(iso3 = rep(c("A", "B", "C", "D"), each = 4),
    year = rep(2017:2020, 4), value_num = c(30, 25, 20, 17, 0, 2, Inf, 5,
                                            98, 101, 20, 100, NA, 2, 1, NA))
  x$year[6] <- 2017
  p <- dsir_preflight(x, start = 2017, end = 2020, bounds = c(0, 100))
  expect_identical(p$results$ready, c(TRUE, FALSE, FALSE, FALSE))
  expect_equal(p$issues$year[p$issues$issue == "duplicate_year"], 2017L)
  expect_equal(p$issues$year[p$issues$issue == "non_finite"], 2019L)
  expect_equal(p$issues$iso3[p$issues$issue == "outside_bounds"], "C")
  expect_equal(p$results$earliest_start, c(2017, NA, 2019, NA))
  expect_equal(p$results$missing_end, c(FALSE, FALSE, FALSE, TRUE))
  for (scale in c("log", "identity", "logit")) {
    for (method in c("regression", "endpoint", "constant")) {
      chk <- dsir_preflight(x, method = method, scale = scale, bounds = c(0, 100))
      fit <- dsir_project(x, method = method, scale = scale, bounds = c(0, 100),
                          to = 2021)
      # A valid fit can later project outside the bounds.
      expect_identical(chk$results$trend_ready, is.finite(fit$results$applied_slope))
    }
  }
})

test_that("preflight handles empty windows, one value and constant scenarios", {
  x <- data.frame(year = 2020, value_num = 0)
  trend <- dsir_preflight(x)
  expect_setequal(trend$issues$issue, c("non_positive", "insufficient_data"))
  hold <- dsir_preflight(x, method = "constant", scale = "logit")
  expect_true(hold$results$ready)
  expect_equal(nrow(hold$issues), 0L)
  expect_identical(hold$results$earliest_start, 2020L)
  expect_false(dsir_preflight(x, start = 2021)$results$ready)
  expect_false(dsir_preflight(x, end = 2019)$results$ready)
  x$value_num <- NA
  none <- dsir_preflight(x, start = 2015, end = 2020)
  expect_identical(none$results$eligible_years[[1]], integer())
  expect_true(is.na(none$results$earliest_start))
  expect_identical(none$results$missing_years[[1]], 2015:2020)
})

test_that("preflight resolves targets independently of trend support", {
  x <- data.frame(iso3 = rep(c("A", "B", "C"), each = 3), year = rep(2015:2017, 3),
                  value_num = c(0, 2, 1, 15, 12, 10, NA, 6, 5), unit = "rate")
  goal <- dsir_target(value = 0.8, type = "relative", baseline_year = 2015,
                      direction = "lower", unit = "rate")
  z <- dsir_preflight(x, target = goal, start = 2016)
  expect_true(all(z$results$trend_ready))
  expect_identical(z$results$ready, c(FALSE, TRUE, FALSE))
  expect_identical(z$issues$issue, c("invalid_baseline", "missing_baseline"))
  expect_identical(z$issues$year, c(2015L, 2015L))
  expect_identical(z$issues$iso3, c("A", "C"))
  both <- dsir_preflight(x, target = goal, start = 2015)
  expect_setequal(both$issues$issue[both$issues$iso3 == "A"],
                  c("non_positive", "invalid_baseline"))
  fixed <- dsir_target(value = data.frame(iso3 = c("A", "B"), value = 0.8,
                                         baseline_value = c(25, 12)),
                       type = "relative", baseline_year = 2015, baseline = "fixed",
                       direction = "lower", unit = "rate")
  z <- dsir_preflight(x, target = fixed, start = 2016)
  expect_identical(z$results$ready, c(TRUE, TRUE, FALSE))
  expect_identical(z$issues$issue, "missing_target")
  expect_equal(z$issues$year, 2030)
  high <- dsir_target(value = 101, unit = "rate", direction = "higher")
  z <- dsir_preflight(x, start = 2016, bounds = c(0, 100), target = high)
  expect_true(all(z$issues$issue == "invalid_target"))
})

test_that("preflight enforces data, key and target contracts", {
  x <- data.frame(year = 2010:2012, value_num = 1:3)
  expect_error(dsir_preflight(x, start = 2012, end = 2011), "start")
  expect_error(dsir_preflight(x, end = 2012.1), "whole")
  expect_error(dsir_preflight(x, target = "3.2.1"), "target")
  expect_error(dsir_preflight(x, target = dsir_target("3.2.1")), "unit")
  expect_error(dsir_preflight(transform(x, ready = "A"), by = "ready"), "conflict")
  expect_error(dsir_preflight(transform(x, unit = c("%", "%", "rate"))), "unit")
  expect_error(dsir_preflight(x, bounds = c(-1, 1)), "bounds")
})
