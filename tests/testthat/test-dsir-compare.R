cmp_fixture <- function() {
  old <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 3), year = rep(2018:2020, 2),
                    value_num = c(32, 28, 28, 30, 30, 30))
  new <- old
  new$value_num <- c(32, 32, 32, 30, 28, 27)
  new <- rbind(new, data.frame(iso3 = c("AAA", "BBB"), year = 2021, value_num = c(26, 27)))
  list(old = old, new = new[nrow(new):1L, ], target = dsir_target("3.2.1"),
       unit = "per 1000 live births", editions = c("v1", "v2"), method = "endpoint")
}

test_that("edition comparisons retain reversals, flow counts and independent labels", {
  p <- cmp_fixture()
  p$official_old <- data.frame(iso3 = c("BBB", "AAA"), met = c(FALSE, TRUE))
  p$official_new <- data.frame(iso3 = c("AAA", "BBB"), met = c(FALSE, TRUE))
  x <- do.call(dsir_compare, p)
  out <- x$results
  expect_s3_class(x, "dsir_assessment_comparison")
  expect_equal(out$projected_a, c(28 * (28 / 32)^5, 30))
  expect_equal(out$projected_b, c(32, 27 * (27 / 30)^5))
  expect_equal(out$projected_c, c(26 * (26 / 32)^3, 27 * (27 / 30)^3))
  expect_equal(out$historical_revision, c(4, -3))
  expect_equal(out$projection_revision + out$extension_effect, out$overall_change)
  expect_true(all(out$revision_changed))
  expect_equal(out$extension_changed, c(TRUE, FALSE))
  expect_equal(out$overall_changed, c(FALSE, TRUE))
  expect_true(all(out$official_changed & out$revision_concordant))
  expect_equal(x$flows$comparison, c("revision", "extension", "overall", "official"))
  expect_equal(x$flows$entries, c(1, 0, 0, 1))
  expect_equal(x$flows$exits, c(1, 1, 1, 1))
  expect_equal(x$flows$gross, c(2, 1, 1, 2))
  expect_equal(x$flows$offset, c(2, 0, 0, 2))
  expect_equal(x$flows$net, c(0, -1, -1, 0))
  expect_setequal(x$trajectories$assessment, c("A", "B", "C"))
  expect_equal(x$metadata$end, 2020)
  expect_equal(x$metadata$new_end, 2021)
  expect_equal(x$metadata$settings$B$edition, "v2")
  expect_equal(x$target, p$target)
  expect_identical(summary(x), x$flows)
  p$official_old$met[1] <- NA
  x <- do.call(dsir_compare, p)
  expect_equal(x$flows$unknown, c(0, 0, 0, 1))
  expect_true(is.na(x$results$official_changed[2L]))
})

test_that("missing countries, years and endpoints never masquerade as crossings", {
  p <- cmp_fixture()
  p$new$iso3[p$new$iso3 == "BBB"] <- "CCC"
  x <- do.call(dsir_compare, p)
  expect_setequal(x$results$iso3, c("AAA", "BBB", "CCC"))
  expect_equal(x$flows$comparable, c(1, 2, 1))
  expect_equal(x$flows$unknown, c(2, 1, 2))
  expect_equal(x$results$diagnostic[2:3], rep("unmatched_series", 2))
  p <- cmp_fixture()
  p$new <- subset(p$new, !(year == 2019 & iso3 == "AAA"))
  p$method <- "regression"
  x <- do.call(dsir_compare, p)
  expect_equal(x$results$common_years, c(FALSE, TRUE))
  expect_equal(x$results$diagnostic[1], "unequal_fitting_years")
  expect_true(is.na(x$results$revision_changed[1]))
  expect_true(is.na(x$results$projection_revision[1]))
  expect_equal(x$flows$comparable, c(1, 2, 2))
  p$method <- "endpoint"
  expect_equal(do.call(dsir_compare, p)$flows$comparable, c(2, 2, 2))
  p$new <- subset(p$new, year != 2020)
  x <- do.call(dsir_compare, p)
  expect_true(all(is.na(x$results$met_b)))
  expect_equal(x$flows$unknown, c(2, 2, 0))
})

test_that("revised baselines can move a target without moving the projection", {
  a <- data.frame(year = 2015:2017, value_num = c(100, 55, 55))
  b <- a
  b$value_num[1] <- 120
  run <- function(...) {
    target <- dsir_target(value = 0.5, year = 2030, direction = "lower", unit = "rate",
                          baseline_year = 2015, type = "relative", ...)
    dsir_compare(a, b, target, start = 2016, unit = "rate", editions = c("1", "2"))
  }
  revised <- run()
  expect_equal(revised$results$threshold_revision, 10)
  expect_equal(revised$results$projection_revision, 0)
  expect_true(revised$results$revision_changed)
  expect_false(revised$results$extension_changed)
  fixed <- run(baseline = "fixed", baseline_value = 100)
  expect_false(fixed$results$revision_changed)
  expect_equal(fixed$results$target_c, 50)
})

test_that("snapshots require the existing observation identity contract", {
  old <- snapshot_test_data()
  new <- old
  new$NumericValue <- old$NumericValue / 2
  t <- dsir_target(value = 15, direction = "lower", unit = "rate")
  x <- dsir_compare(data_snapshot(old), data_snapshot(new), t, unit = "rate")
  expect_equal(x$metadata$snapshots$n_value_modified, 4)
  expect_equal(nrow(x$results), 2)
  expect_error(dsir_compare(data_snapshot(old), new, t), "two snapshots")
  expect_error(dsir_compare(data_snapshot(old), data_snapshot(new, scope = list(iso = "PHL")),
                            t, unit = "rate"), "scope")
})

test_that("incompatible specification and measurement contexts are rejected", {
  p <- cmp_fixture()
  fail <- function(pattern) expect_error(do.call(dsir_compare, p), pattern)
  p$editions <- NULL
  fail("editions")
  p$editions <- c("old", "old")
  fail("editions")
  p$editions <- c("one", "two")
  p$new_end <- 2019
  fail("years")
  p$new_end <- 2031
  fail("years")
  p$new_end <- 2021
  p$new$sex <- "F"
  p$old$sex <- "M"
  fail("sex")
  p$old$sex <- "F"
  p$official_new <- data.frame(iso3 = "AAA", met = FALSE)
  fail("official")
  p$official_old <- rbind(p$official_new, p$official_new)
  fail("unique")
  p$official_old <- data.frame(iso3 = "AAA", met = "FALSE")
  fail("logical")
})
