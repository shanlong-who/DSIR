test_that("the compact revision table keeps series together and all values unrounded", {
  old <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 3),
                    year = rep(c(2018, 2021, 2024), 2),
                    value_num = c(40, 33, 30, 30, 31, 33))
  new <- rbind(transform(old, value_num = c(40, 35, 32, 30, 29, 27)),
               data.frame(iso3 = c("AAA", "BBB"), year = 2025, value_num = c(30, 26)))
  x <- dsir_compare(old, new[8:1, ], dsir_target("3.2.1"), method = "endpoint",
                    unit = "per 1000 live births", editions = c("First", "Second"))
  tab <- x$table
  expect_equal(tab$iso3, rep(x$results$iso3, each = 3))
  expect_equal(tab$stage, rep(c("A", "B", "C"), 2))
  expect_equal(tab$edition, rep(c("First", "Second", "Second"), 2))
  expect_equal(tab$end_year, rep(c(2024, 2024, 2025), 2))
  expect_true(all(tab$start_year == 2018 & tab$target_year == 2030))
  expect_true(all(tab$unit == "per 1000 live births" & tab$target_value == 25))
  expect_true(all(tab$revision_comparable))
  expect_equal(tab$projected[1:3], c(22.5, 25.6, 30 * (30 / 40)^(5 / 7)))
  expect_identical(tab$projected[tab$stage == "C"], x$results$projected_c)
  expect_equal(tab$projected_met[1:3], c(TRUE, FALSE, TRUE))
  p <- plot(x, type = "revision", country = "AAA", title = "Revised data")
  expect_equal(p$labels$title, "Revised data")
  expect_equal(p$labels$y, x$target$unit)
  expect_equal(p$data$decision, c("Met", "Missed", "Met"))
  expect_equal(unique(p$data$series), "AAA")
  expect_no_warning(ggplot2::ggplotGrob(p))
  x$table <- NULL
  expect_identical(plot(x, type = "revision", country = "AAA")$data, p$data)
  expect_error(plot(x, type = "revision", country = "XXX"), "iso3")
  expect_error(plot(x$assessments$A, type = "revision"), "dsir_compare")
})

test_that("revision plots keep changing thresholds distinct from stable projections", {
  old <- data.frame(year = 2015:2017, value_num = c(100, 55, 55))
  new <- old
  new$value_num[1] <- 120
  rule <- dsir_target(value = 0.5, type = "relative", direction = "lower",
                      baseline_year = 2015, unit = "rate")
  x <- dsir_compare(old, new, rule, start = 2016, unit = "rate", editions = c("v1", "v2"))
  expect_equal(x$table$target_value, c(50, 60, 60))
  expect_equal(x$table$projected, rep(55, 3))
  expect_equal(x$table$projected_met, c(FALSE, TRUE, TRUE))
  p <- plot(x, type = "revision")
  expect_no_warning(ggplot2::ggplotGrob(p))
  expect_equal(p$data$target_value, x$table$target_value)
  expect_equal(p$data$projected, x$table$projected)
})

test_that("revision displays distinguish unequal support, missing rows and missing fits", {
  old <- data.frame(iso3 = rep(c("AAA", "BBB", "CCC"), each = 3),
                    year = rep(2018:2020, 3), value_num = 21:29)
  new <- old[-c(2, 4:6, 9), ]
  new <- rbind(new, data.frame(iso3 = "DDD", year = 2018:2020, value_num = 28:30))
  x <- dsir_compare(old, new, dsir_target("3.2.1"), end = 2020, new_end = 2020,
                    unit = "per 1000 live births", editions = c("First", "Second"))
  expect_false(any(x$table$revision_comparable))
  expect_true(all(is.finite(x$table$projected[x$table$iso3 == "AAA"])))
  expect_equal(sum(x$table$assessment_diagnostic == "unmatched_series", na.rm = TRUE), 3)
  expect_equal(sum(x$table$assessment_diagnostic == "missing_end", na.rm = TRUE), 2)
  p <- plot(x, type = "revision")
  expect_true(all(grepl("A/B not comparable", p$data$series, fixed = TRUE)))
  expect_equal(sum(p$data$decision == "Unknown"), 5)
  expect_no_warning(ggplot2::ggplotGrob(p))
  keyed <- transform(old, stage = "national")
  y <- dsir_compare(keyed, keyed, x$target, by = c("iso3", "stage"), unit = x$target$unit,
                    editions = c("one", "two"))
  expect_true(all(y$table$stage.1 == "national"))
  expect_equal(y$table$stage, rep(c("A", "B", "C"), 3))
})
