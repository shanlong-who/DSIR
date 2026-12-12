test_that("area coverage separates status, zero, missing areas and repeated strata", {
  expect_equal(sum(who_areas$is_member), 194L)
  expect_equal(sum(who_areas$who_region %in% "WPR"), 38L)
  expect_equal(.dsi_area_iso(c("316", "608")), c("GUM", "PHL"))
  expect_equal(.dsi_area_m49("GUM"), "316")
  raw <- data.frame(IndicatorCode = "X", IndicatorName = "Policy",
    SpatialDim = c("GUM","PHL","PHL","GUM","GUM"), TimeDim = c(2020,2020,2021,2021,2021),
    Value = c("Yes","No","0","Not available","Yes"), NumericValue = c(NA,NA,0,NA,NA))
  x <- gho_clean(raw)
  a <- dsir_profile(x)
  expect_equal(a$usable, 4L)
  expect_equal(a$latest_common_year, 2020L)
  expect_equal(a$multiple$iso3, "GUM")
  expect_equal(a$responses$n[a$responses$answer == "Yes"], 2L)
  expect_true(is.na(dsir_profile(x, c("GUM","PHL","LAO"))$latest_common_year))
  expect_equal(dsir_profile(x[0, ])$rows, 0L)
  expect_match(.dsi_selection_hint(data.frame(dim_age = c("TOTAL","Y10T19")), "dim_age"), "filter")
  expect_false(grepl("TOTAL", .dsi_selection_hint(data.frame(dim_age = "Y10T19"), "dim_age")))
})
