test_that("window contrasts separate paired decisions from eligibility", {
  x <- data.frame(
    place = rep(letters[1:5], each = 3), t = rep(c(2015, 2020, 2025), 5),
    y = c(50, 90, 80, 95, 60, 80, NA, 70, 85, 70, NA, 85, NA, NA, 85)
  )
  target <- dsir_target(value = 90, direction = "higher", unit = "points")
  s <- dsir_sensitivity(x, target, list(first = list(), recent = list(start = 2020)),
                        by = "place", year = "t", value = "y", start = 2015,
                        end = 2025, scale = "identity", method = "endpoint", unit = "points")
  expect_s3_class(s, "dsir_sensitivity")
  expect_identical(s$results$place, letters[1:5])
  expect_identical(s$results$eligibility, c("paired", "paired", "gained", "lost", "neither"))
  expect_identical(s$results$changed, c(TRUE, TRUE, NA, NA, NA))
  expect_equal(s$results$reference_projected, c(95, 72.5, NA, 92.5, NA))
  expect_equal(s$results$projected, c(70, 100, 100, NA, NA))
  expect_equal(s$summary, tibble::tibble(
    reference = "first", scenario = "recent", total = 5L, paired = 2L,
    changed = 2L, gained = 1L, lost = 1L, neither = 1L, newly_met = 1L, newly_missed = 1L
  ))
  expect_equal(s$settings$first$start, 2015)
  expect_equal(s$settings$recent$start, 2020)
  expect_identical(s$assessments$recent$results$diagnostic[4], "missing_start")
  expect_output(print(s), "recent")
})

test_that("each alternative uses the same reference and all settings are retained", {
  d <- data.frame(year = 2020:2022, value_num = c(15, 26, 20))
  target <- dsir_target(value = 25, year = 2024, direction = "lower", unit = "points")
  scenarios <- list(decline = list(), continued = list(rate = NULL),
                    held = list(rate = NULL, worsening = "hold"),
                    fit = list(rate = NULL, method = "regression", anchor = "fitted"))
  s <- dsir_sensitivity(d, target, scenarios, method = "endpoint", scale = "identity",
                        rate = -1, unit = "points", edition = "First")
  expect_equal(s$results$reference_projected, rep(18, 3))
  expect_equal(s$results$projected, c(25, 20, 61 / 3 + 7.5))
  expect_equal(s$summary$changed, c(0, 0, 1))
  expect_equal(s$results$status, c("achieved", "achieved", "at_risk"))
  expect_identical(s$summary$reference, rep("decline", 3))
  expect_identical(s$summary$scenario, names(scenarios)[-1L])
  expect_identical(s$settings$fit$anchor, "fitted")
  expect_identical(s$settings$fit$edition, "First")
  expect_null(s$settings$continued$rate)
  expect_identical(s$settings$decline$rate, -1)
  expect_identical(s$target, target)
  expect_identical(s$assessments$held$target, target)
  expect_s3_class(s$assessments$held, "dsir_assessment")
})

test_that("keyed targets and strata are preserved with no paired decisions", {
  d <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 2), sex = rep(c("F", "M"), 2),
                  year = 2025, value_num = 85)
  target <- dsir_target(value = data.frame(iso3 = c("BBB", "AAA"), value = c(80, 90)),
                        direction = "higher", unit = "percent")
  s <- dsir_sensitivity(d, target, list(base = list(), flat = list(method = "constant")),
                        scale = "logit", bounds = c(0, 100), unit = "percent")
  expect_identical(s$by, c("iso3", "sex"))
  expect_identical(s$results$projected_met, c(FALSE, FALSE, TRUE, TRUE))
  expect_true(all(is.na(s$results$changed)))
  expect_equal(s$summary$paired, 0)
  expect_equal(s$summary$changed, 0)
  expect_equal(s$summary$gained, 4)
})

test_that("malformed scenarios and incompatible settings fail explicitly", {
  d <- data.frame(year = 2020:2021, value_num = c(10, 12))
  goal <- dsir_target("3.2.1")
  run <- function(scenarios, ...) dsir_sensitivity(d, goal, scenarios,
    unit = "per 1000 live births", ...)
  for (bad in list(list(one = list()), list(list(), list()), list(a = list(), a = list()),
                   list(a = list(), b = NULL), list(a = list(), b = 1),
                   list(a = list(), b = list(2010)), list(a = list(), b = list(edition = "v2")),
                   list(a = list(), b = list(start = 2019, start = 2020)),
                   list(a = list(), b = list(to = 2035)))) {
    expect_error(run(bad), "scenario|Scenario")
  }
  good <- list(a = list(), b = list(method = "endpoint"))
  expect_error(run(good, foo = 13), "shared")
  expect_error(run(good, direction = "higher"), "shared")
  expect_error(run(good, start = 2010, start = 2020), "shared")
  expect_error(run(good, anchor = "fitted"), "anchor")
  expect_error(run(good, by = "scenario"), "grouping")
  d$scenario <- "a"
  expect_error(run(good, by = "scenario"), "conflict")
})
