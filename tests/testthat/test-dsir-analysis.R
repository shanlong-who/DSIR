test_that("all analysis methods work on one or many series without fetching data", {
  for (keys in list("iso3", character())) {
    x <- data.frame(year = c(2017, 2019, 2021), value_num = c(47, 36, 30))
    if (length(keys)) {
      x <- rbind(transform(x, iso3 = "AAA"), transform(x, iso3 = "BBB", value_num = c(17, 18, 19)))
    }
    t <- dsir_trend(x, by = keys, unit = "rate")
    p <- dsir_project(t)
    a <- dsir_assess(p, dsir_target(value = 25, direction = "lower", unit = "rate"))
    b <- dsir_compare(x, x, a$target, unit = "rate", editions = c("old", "new"))
    for (obj in list(t, p, a, b)) {
      expect_output(print(obj), "series")
      expect_s3_class(as.data.frame(obj), "data.frame")
      expect_equal(names(as.data.frame(obj)), names(obj$results))
      expect_equal(nrow(as.data.frame(obj)), nrow(obj$results))
      expect_s3_class(summary(obj), "tbl_df")
      expect_s3_class(plot(obj), "ggplot")
      expect_no_warning(ggplot2::ggplotGrob(plot(obj)))
    }
    expect_equal(sum(summary(a)$n), nrow(a$results))
    expect_no_warning(ggplot2::ggplotGrob(plot(a, type = "pace")))
    expect_no_warning(ggplot2::ggplotGrob(plot(a, type = "gap")))
    expect_error(plot(t, type = "gap"), "dsir_assess")
    expect_error(plot(a, country = "ABSENT"), "iso3")
    if (length(keys)) {
      single <- plot(b, country = "BBB")
      expect_equal(unique(single$data$series), "BBB")
      expect_equal(length(unique(single$data$stage)), 3L)
    }
  }
})

test_that("trajectory panels retain only finite values and split at missing years", {
  t <- dsir_trend(data.frame(year = c(2000:2003, 2006), value_num = c(50, 48, NA, 39, 30)))
  p <- plot(t)
  expect_equal(p$data$year, c(2000, 2001, 2003, 2006))
  expect_equal(p$data$run, c(1, 1, 2, 3))
  expect_error(plot(t, y = 2), "empty")
  expect_error(plot(t, title = 1), "strings")
  z <- dsir_trend(data.frame(year = 2020:2021, value_num = c(NA_real_, NA_real_)))
  expect_error(plot(z), "finite")
  ext <- data.frame(end_year = 2020, end_value = 70, projected = 80, target_year = 2030,
                    unit = "percent")
  a <- dsir_assess(ext, dsir_target(value = 85, direction = "higher", unit = "percent"))
  expect_error(plot(a, type = "pace"), "log-scale")
  expect_no_warning(ggplot2::ggplotGrob(plot(a)))
  expect_no_warning(ggplot2::ggplotGrob(plot(a, type = "gap")))
})
