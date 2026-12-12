test_that("imported factors retain labels for years, values and bounds", {
  years <- factor(c(2022, 2023))
  numbers <- factor(c("72", "81"))
  gho <- gho_clean(data.frame(IndicatorCode = "X", IndicatorName = "Test",
    SpatialDim = "PHL", TimeDim = years, NumericValue = numbers))
  sdg <- sdg_clean(data.frame(indicator = "X", geoAreaCode = "608",
    timePeriodStart = years, value = numbers, lowerBound = numbers, upperBound = numbers))
  for (x in list(gho, sdg)) {
    expect_identical(x$year, 2022:2023)
    expect_equal(x$value_num, c(72, 81))
  }
  expect_equal(sdg$low, c(72, 81))
  expect_equal(sdg$high, c(72, 81))
})

test_that("M49 query scope and GHO area records match the requested grid", {
  raw <- data.frame(IndicatorCode = "X", IndicatorName = "Example",
    SpatialDim = c("PHL", "GUM"), TimeDim = 2020L, NumericValue = c(40, 25),
    Unit = "percent", TimeDimType = "YEAR")
  raw <- .dsi_record(raw, "gho", "xmart", "fixture", kind = "observations",
    query = list(area = c("608", "GUM"), spatial_type = "country"), complete = TRUE)
  x <- gho_clean(raw, keep_metadata = TRUE)
  grid <- dsir_check_coverage(x, c("PHL", "GUM"), 2020)
  expect_equal(grid$status, c("observed", "observed"))
  expect_equal(grid$value_num, c(40, 25))
  raw$SpatialDim <- "PHL"
  raw$TimeDim <- 2020:2021
  p <- plot(gho_clean(raw), title = "Test", ylab = "%", caption = "")
  expect_identical(p$labels$title, "Test")
  expect_match(p$labels$subtitle, "PHL")
  expect_identical(p$labels$y, "%")
  expect_identical(p$labels$caption, "")
})
