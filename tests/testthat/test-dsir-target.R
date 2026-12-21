test_that("required rates use annual compounding and explicit limits", {
  pace <- required_aarr(c(40, 25, 18, NA), 25, 6)
  expect_equal(40 * (1 - pace[1])^6, 25, tolerance = 1e-12)
  expect_equal(pace[-1], c(0, 0, NA))
  expect_equal(required_aarr(100, c(81, 64), 2), c(0.1, 0.2))
  expect_equal(required_aarr(100, 81, c(1, 2)), c(0.19, 0.1))
  expect_equal(required_aarr(40, 25, 6), aarr(c(2024, 2030), c(40, 25), method = "endpoint"))
  expect_error(required_aarr(1:2, 3:5, 2))
  expect_error(required_aarr(40, 0, 6), "positive")
  expect_error(required_aarr(40, 25, 0), "positive")
  expect_error(required_aarr(c(-1, 40), 25, 6), "positive")
  expect_error(required_aarr(40, Inf, 6), "positive")
  expect_error(required_aarr("40", 25, 6), "numeric")
})

test_that("the two UN thresholds carry fixed geographic and rate definitions", {
  under5 <- dsir_target("3.2.1")
  neonatal <- dsir_target("3.2.2")
  expect_s3_class(under5, "dsir_target")
  expect_equal(c(under5$value, neonatal$value), c(25, 12))
  for (goal in list(under5, neonatal)) {
    expect_equal(goal$scope, "national")
    expect_equal(goal$unit, "per 1000 live births")
    expect_equal(goal$year, 2030)
    expect_equal(goal$comparator, "<=")
    expect_equal(goal$direction, "lower")
    expect_match(goal$source, "sdgs.un.org")
    expect_output(print(goal), "national")
  }
  expect_error(dsir_target("3.2.1", value = 35), "ID alone")
  expect_error(dsir_target("3.2.2", scope = "global"), "ID alone")
  expect_error(dsir_target("3.1.1"))
})

test_that("custom definitions preserve source, version and applicability", {
  custom <- dsir_target(id = "local", value = 90, direction = "higher",
    unit = "percent", scope = "regional", comparator = ">", source = "Plan", version = "2025")
  expect_equal(custom$comparator, ">")
  expect_equal(custom$scope, "regional")
  expect_equal(custom$version, "2025")
  expect_equal(custom$source, "Plan")
  expect_error(dsir_target(value = 90, direction = "higher"), "unit")
  expect_error(dsir_target(value = 90, direction = "higher", unit = " "), "unit")
  expect_error(dsir_target(value = 90, unit = "percent"), "direction")
  expect_error(dsir_target(value = 90, direction = "higher", unit = "percent",
    comparator = "<="), "comparator")
  expect_error(dsir_target(value = c(80, 90), unit = "percent", direction = "higher"), "finite")
  expect_error(dsir_target(value = 90, year = 2030.5, unit = "percent", direction = "higher"), "year")
  expect_error(dsir_target(value = 90, unit = "percent", direction = "higher",
    baseline_year = 2020), "baseline")
})

test_that("change targets validate baselines as part of the definition", {
  goal <- function(value = 0.1, ..., baseline_year = 2015) {
    dsir_target(value = value, unit = "rate", direction = "lower",
      type = "relative", baseline_year = baseline_year, ...)
  }
  expect_error(goal(-0.5), "non-negative")
  expect_error(goal(50), "reductions")
  expect_error(goal(baseline_year = 2030), "precede")
  expect_error(goal(baseline = "fixed"), "baseline_value")
  expect_error(goal(baseline_value = 10), "fixed")
  expect_error(goal(baseline = "fixed", baseline_value = 0), "positive")
  tab <- data.frame(iso3 = c("AAA", "BBB"), value = c(0.5, 0.25), baseline_value = c(50, 60))
  expect_error(goal(tab), "fixed")
  expect_error(goal(tab, baseline = "fixed", baseline_value = 80), "only one place")
  x <- goal(tab, baseline = "fixed")
  expect_identical(x$keys, "iso3")
  expect_output(print(x), "fixed")
  tab$iso3[1] <- "BBB"
  expect_error(goal(tab, baseline = "fixed"), "unique")
  tab$iso3[1] <- NA_character_
  expect_error(goal(tab, baseline = "fixed"), "complete")
})
