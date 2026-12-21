test_that("display checks leave values and full precision decisions intact", {
  ext <- data.frame(
    id_key = letters[1:6], unit = "rate", end_year = 2024, target_year = 2030,
    end_value = c(25.22, 25, 24.99, 28, 24, NA),
    projected = c(25.24061, 25, 24.8, 24, NA, 26)
  )
  goal <- dsir_target(value = 25, unit = "rate", direction = "lower")
  a <- dsir_assess(ext, goal, by = "id_key")
  b <- dsir_assess(ext, goal, by = "id_key", digits = 2)
  expect_identical(a$results$projected, ext$projected)
  expect_identical(a$results$projected_met, c(FALSE, TRUE, TRUE, TRUE, NA, FALSE))
  expect_identical(a$results$rounding_risk, c(TRUE, FALSE, TRUE, FALSE, NA, FALSE))
  expect_identical(a$results$current_rounding_risk, c(TRUE, FALSE, TRUE, FALSE, FALSE, NA))
  expect_identical(a$diagnostics$rounding_risk, a$results$rounding_risk)
  expect_false(any(b$results$rounding_risk, na.rm = TRUE))
  expect_identical(a$results$status, b$results$status)
  expect_identical(a$results$gap, b$results$gap)
  expect_output(print(a), "Rounding to 0 decimal places hides a gap in 2 series")
  expect_false(any(grepl("Rounding", utils::capture.output(print(b)), fixed = TRUE)))
  for (bad in list(-1, 1.5, NA, NULL, 16, Inf, 1:2, "1", matrix(2))) {
    expect_error(dsir_assess(ext, goal, by = "id_key", digits = bad), "digits")
  }
})

test_that("strict comparators and noninteger thresholds use full values", {
  d <- data.frame(end_year = 2025, end_value = 89.65, projected = 89.7,
                  unit = "percent", target_year = 2030)
  goal <- dsir_target(value = 89.65, direction = "higher", comparator = ">", unit = "percent")
  z <- dsir_assess(d, goal)
  expect_false(z$results$current_met)
  expect_false(z$results$current_rounding_risk)
  expect_true(z$results$projected_met)
  expect_true(z$results$rounding_risk)
  expect_equal(z$results$status, "on_track")
})

test_that("compact summaries retain at-risk cases and separate known denominators", {
  x <- data.frame(iso3 = LETTERS[1:7], end_year = c(rep(2025, 6), 2031),
                  end_value = c(96, 90, 84, 78, 91, 70, 95), unit = "percent",
                  target_year = 2030, projected = c(89.72, 91, 90, 88, NA, NA, 85))
  goal <- dsir_target(value = 90, direction = "higher", unit = "percent")
  a <- dsir_assess(x, goal, by = "iso3")
  expect_equal(a$results$status3[1], "achieved")
  expect_equal(summary(a)$n[summary(a)$outcome == "at_risk"], 1L)
  z <- summary(a, compact = TRUE)
  expect_equal(z$total, 7L)
  expect_equal(c(z$current_known, z$current_met), c(7L, 4L))
  expect_equal(c(z$projected_known, z$projected_met), c(5L, 2L))
  expect_equal(c(z$achieved, z$on_track, z$at_risk, z$acceleration_needed,
                 z$not_met, z$insufficient_data, z$rounding_risk), c(1L, 1L, 1L, 1L, 1L, 2L, 1L))
  old <- a
  old$results$rounding_risk <- old$results$current_rounding_risk <- NULL
  old$metadata$digits <- NULL
  expect_identical(summary(old, compact = TRUE), z)
  expect_error(summary(a, compact = NA), "compact")
  expect_error(summary(dsir_trend(data.frame(year = 1:2, value_num = 2:3)), compact = TRUE),
               "assessment")
  expect_error(plot(a, type = "revision"), "dsir_compare")
  expect_error(dsir_assess(transform(x, rounding_risk = iso3), goal, by = "rounding_risk"),
               "conflicts")
})
