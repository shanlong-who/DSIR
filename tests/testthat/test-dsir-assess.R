test_that("both judgments survive equality, risk, missingness and source labels", {
  x <- data.frame(iso3 = LETTERS[1:6], end_year = 2024, target_year = 2030,
    end_value = c(20, 30, 40, 25, 25, 28), projected = c(25, 25, 26, 27, NA, 25.00001),
    unit = "per 1000 live births")
  published <- data.frame(iso3 = c("B", "A"), official = c("published B", "published A"))
  a <- dsir_assess(x, dsir_target("3.2.1"), by = "iso3", official = published)
  z <- a$results
  expect_s3_class(a, "dsir_assessment")
  expect_identical(z$status, c("achieved", "on_track", "acceleration_needed",
    "at_risk", "insufficient_data", "acceleration_needed"))
  expect_equal(z$status3[4], "achieved")
  expect_identical(z$current_met, c(TRUE, FALSE, FALSE, TRUE, TRUE, FALSE))
  expect_identical(z$projected_met, c(TRUE, TRUE, FALSE, FALSE, NA, FALSE))
  expect_equal(z$gap[1:5], c(0, 0, 1, 2, NA))
  expect_equal(z$attainment_year, c(2024, 2030, NA, 2024, 2024, NA))
  expect_equal(z$official, c("published A", "published B", rep(NA_character_, 4)))
  expect_equal(z$required_aarr[3], required_aarr(40, 25, 6))
  expect_equal(z$required_change[4], 0)
  expect_error(dsir_assess(x, a$target), "keys")
  expect_error(dsir_assess(x, a$target, by = "iso3", official = published[c(1, 1), ]), "unique")
  expect_error(dsir_assess(x, a$target, by = "iso3", official = "no_label"), "official")
})

test_that("strict thresholds and externally supplied point estimates remain distinct", {
  x <- data.frame(end_year = 2024, end_value = 80, projected = 90,
    unit = "percent", target_year = 2030, label = "source decision")
  goal <- dsir_target(value = 90, unit = "percent", direction = "higher", comparator = ">")
  z <- dsir_assess(x, goal, official = "label")$results
  expect_equal(z$official, "source decision")
  expect_false(z$projected_met)
  expect_equal(z$gap, 0)
  expect_equal(z$required_growth, (90 / 80)^(1 / 6) - 1)
  expect_equal(z$required_change, 10 / 6)
  expect_true(is.na(z$required_aarr))
  expect_error(dsir_assess(x, dsir_target("3.2.1")), "unit")
  expect_error(dsir_assess(x, dsir_target(value = 0.5, unit = "percent",
    type = "relative", direction = "higher", baseline_year = 2015)), "fixed")
  x$target_year <- 2031
  expect_error(dsir_assess(x, goal), "deadline")
  x$target_year <- x$end_year <- 2030
  expect_error(dsir_assess(x, goal), "same value")
})

test_that("existing external labels are protected when computing status", {
  x <- data.frame(end_year = 2024, end_value = 22, projected = 27, target_year = 2030,
    unit = "per 1000 live births", official = "published label")
  goal <- dsir_target("3.2.1")
  z <- dsir_assess(x, goal)$results
  expect_equal(z$official, "published label")
  expect_equal(z$status, "at_risk")
  expect_error(dsir_assess(x, goal, official = "projected"), "Rename")
  names(x)[names(x) == "official"] <- "status"
  expect_error(dsir_assess(x, goal), "Rename")
  z <- dsir_assess(x, goal, official = "status")$results
  expect_equal(z$official, "published label")
  expect_equal(z$status, "at_risk")
})

test_that("boundary pace preserves the margin for groups that already meet the target", {
  d <- data.frame(year = c(2018, 2024), value_num = c(18, 22))
  goal <- dsir_target("3.2.1")
  z <- dsir_assess(dsir_project(d, unit = goal$unit, method = "endpoint"), goal)$results
  expect_equal(z$required_aarr, 0)
  expect_equal(z$required_change, 0)
  expect_equal(z$boundary_change, 0.5)
  expect_equal(22 * (1 + z$boundary_growth)^6, 25)
  expect_equal(z$pace_gap, -z$aarr)
  d$value_num <- c(40, 38)
  z <- dsir_assess(dsir_project(d, unit = goal$unit, method = "endpoint"), goal)$results
  expect_equal(z$boundary_growth, -z$required_aarr)
  expect_equal(z$pace_gap, z$required_aarr - z$aarr)
  expect_gt(z$pace_gap, 0)
})

test_that("country-specific targets match keys and leave nonmatches visible", {
  x <- data.frame(iso3 = c("AAA", "BBB", "CCC"), end_year = 2020,
    target_year = 2030, end_value = 60, projected = 35, unit = "rate")
  values <- data.frame(iso3 = c("BBB", "AAA"), value = c(0.5, 0.25), baseline_value = c(50, 80))
  goal <- dsir_target(value = values, unit = "rate", direction = "lower",
    type = "relative", baseline_year = 2015, baseline = "fixed")
  z <- dsir_assess(x, goal, by = "iso3")$results
  expect_equal(z$baseline_value, c(80, 50, NA))
  expect_equal(z$target_value, c(60, 25, NA))
  expect_equal(z$assessment_diagnostic, c(NA, NA, "missing_target"))
  expect_equal(z$status, c("achieved", "acceleration_needed", "insufficient_data"))
  expect_error(dsir_assess(x[1, ], goal), "keys")
})

test_that("revised baselines use the exact year outside the trend window", {
  d <- data.frame(year = c(2015, 2020, 2024), value_num = c(80, 82, 85))
  goal <- function(value, type, ..., baseline_year = 2015) {
    dsir_target(value = value, type = type, unit = "percent",
      direction = "higher", baseline_year = baseline_year, ...)
  }
  p <- dsir_project(d, scale = "logit", bounds = c(0, 100), start = 2020, unit = "percent")
  relative <- dsir_assess(p, goal(0.1, "relative"))
  change <- dsir_assess(p, goal(10, "change"))
  fixed <- dsir_assess(p, goal(0.1, "relative", baseline = "fixed", baseline_value = 70))
  expect_equal(relative$results$target_value, 88)
  expect_equal(change$results$target_value, 90)
  expect_equal(fixed$results$target_value, 77)
  expect_equal(fixed$results$required_growth, 0)
  missing <- dsir_assess(p, goal(10, "change", baseline_year = 2016))$results
  expect_equal(missing$assessment_diagnostic, "missing_baseline")
  expect_true(is.na(missing$target_value))
  expect_true(is.na(missing$current_met))
  expect_equal(dsir_assess(p, goal(30, "change"))$results$assessment_diagnostic, "invalid_target")
})

test_that("direct observations take priority at and before the deadline", {
  d <- data.frame(year = c(2015, 2020, 2024), value_num = c(50, 30, 25))
  p <- dsir_project(d, unit = "rate")
  at <- function(year) {
    dsir_assess(p, dsir_target(year = year, value = 25, direction = "lower", unit = "rate"))$results
  }
  expect_equal(at(2020)$projected, 30)
  expect_equal(at(2020)$status, "not_met")
  expect_true(at(2020)$current_met)
  expect_true(is.na(at(2020)$required_change))
  expect_true(is.na(at(2021)$projected))
  expect_equal(at(2021)$status, "insufficient_data")
  expect_equal(at(2024)$status, "achieved")
  expect_true(is.na(at(2024)$required_aarr))
  expect_error(at(2031), "through")
})

test_that("attainment uses all supplied projection years and respects the deadline", {
  d <- data.frame(year = 2023:2024, value_num = c(33, 32))
  goal <- dsir_target("3.2.1")
  p <- dsir_project(d, to = 2035, method = "endpoint", scale = "identity", unit = goal$unit)
  z <- dsir_assess(p, goal)
  expect_equal(z$results$projected, 26)
  expect_equal(z$results$attainment_year, 2031)
  expect_equal(z$results$status, "acceleration_needed")
  path <- z$trajectories[z$trajectories$type == "target", ]
  expect_equal(path$year, 2024:2030)
  expect_equal(path$value, seq(32, 25, length.out = 7))
  p <- dsir_project(d, method = "constant", unit = goal$unit)
  z <- dsir_assess(p, goal)
  expect_true(is.na(z$results$attainment_year))
  expect_equal(z$trajectories$value[z$trajectories$type == "target"],
               32 * (25 / 32)^((0:6) / 6))
  p <- dsir_project(d[2, ], unit = goal$unit)
  z <- dsir_assess(p, goal)
  expect_false(z$results$current_met)
  expect_true(is.na(z$results$projected_met))
  expect_equal(z$results$status, "insufficient_data")
  expect_equal(z$results$assessment_diagnostic, "insufficient_data")
})

test_that("units, codes, scale factors and area type protect national thresholds", {
  goal <- dsir_target("3.2.1")
  d <- data.frame(year = 2020:2022, value_num = c(40, 35, 32))
  expect_error(dsir_assess(dsir_project(d), goal), "unit")
  expect_error(dsir_assess(dsir_project(d, unit = goal$unit, direction = "higher"), goal),
               "direction")
  d$spatial_type <- "REGION"
  expect_error(dsir_assess(dsir_project(d, unit = goal$unit), goal), "scope")
  d$spatial_type <- "COUNTRY"
  d$id <- "WHOSIS_000003"
  expect_error(dsir_assess(dsir_project(d, unit = goal$unit), goal), "indicator")
  raw <- data.frame(indicator = "3.2.1", geoAreaCode = 608, series = "SH_DYN_MORT",
    timePeriodStart = 2020:2022, value = c("40", "35", "32"))
  raw$attributes <- data.frame(Units = rep("PER_1000_LIVE_BIRTHS", 3), UnitMultiplier = rep("0", 3))
  for (keep in c(FALSE, TRUE)) {
    fit <- function(x) dsir_assess(dsir_project(sdg_clean(x, keep_metadata = keep)), goal)
    expect_equal(fit(raw)$results$target_value, 25)
    copy <- raw
    copy$attributes$UnitMultiplier <- "3"
    expect_error(fit(copy), "scaled")
    copy <- raw
    copy$series <- "SH_DYN_MORTN"
    expect_error(fit(copy), "series")
    copy <- raw
    copy$geoAreaCode <- 1
    expect_error(fit(copy), "scope")
  }
})
