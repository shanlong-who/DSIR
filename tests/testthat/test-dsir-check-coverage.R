coverage_check_fixture <- function() {
  raw <- tibble::tibble(IndicatorCode = "MCV2", IndicatorName = "Measles vaccination",
    SpatialDim = c("PHL", "LAO"), TimeDim = 2024L, TimeDimType = "YEAR",
    Unit = "percent", Dim1 = "SEX_BTSX", Dim1Type = "SEX",
    NumericValue = c(0, NA_real_))
  query <- list(indicator = "MCV2", spatial_type = "country", area = c("PHL", "LAO", "KIR"),
    year_from = 2024L, year_to = 2024L)
  .dsi_record(raw, "gho", "xmart", "https://example.org/gho", kind = "observations",
    query = query, complete = TRUE)
}

test_that("the requested grid distinguishes true zero, missing values and verified absence", {
  raw <- coverage_check_fixture()
  x <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  out <- dsir_check_coverage(x, c("PHL", "LAO", "KIR", "CHN"), c(2024, 2025))
  expect_identical(out$status, c("observed", "needs_review", "missing_value", "needs_review",
    "no_observation", "needs_review", "needs_review", "needs_review"))
  expect_equal(out$value_num[1L], 0)
  expect_identical(unique(out$backend), "xmart")
  expect_match(out$strata[1L], "SEX_BTSX")
  expect_true(all(out$indicator == "MCV2"))
  shortened <- dsir_check_coverage(x[x$iso3 == "PHL", ], c("PHL", "LAO"), 2024)
  expect_identical(shortened$status, c("observed", "needs_review"))
  expect_error(dsir_check_coverage(x, "phl", 2024), "uppercase")
  expect_error(dsir_check_coverage(x, "PHL", 2024.5), "integer")
})

test_that("failed requests and incomparable estimates cannot be passed as observations", {
  raw <- coverage_check_fixture()
  failed <- raw[0, ]
  attr(failed, "dsir_metadata")$result <- list(status = "failed", complete = FALSE, rows = 0L)
  expect_identical(dsir_check_coverage(gho_clean(failed), c("PHL", "KIR"), 2024)$status,
    rep("request_failed", 2))
  raw$Unit <- c("percent", "count")
  x <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  out <- dsir_check_coverage(x, c("PHL", "LAO"), 2024)
  expect_true(all(out$status == "needs_review"))
  expect_match(out$reason[1L], "unit")
  duplicate <- gho_clean(raw[c(1L, 1L), ], keep_metadata = TRUE)
  out <- dsir_check_coverage(duplicate, "PHL", 2024)
  expect_match(out$reason, "Multiple")
})

test_that("SDG absence uses the normalized request area and retains UN metadata", {
  raw <- tibble::tibble(indicator = list("3.6.1"), series = "SH_STA_TRAF",
    geoAreaCode = "608", timePeriodStart = 2021L, value = "15",
    dimensions = data.frame(Sex = "BOTHSEX"), attributes = data.frame(Units = "PER_100000_POP"))
  raw <- .dsi_record(raw, "sdg", "unsdg", "https://example.org/sdg",
    kind = "observations", query = list(indicator = "3.6.1", area_codes = c("608", "418"),
      year_from = 2021L, year_to = 2021L, series = "SH_STA_TRAF"), complete = TRUE)
  out <- dsir_check_coverage(sdg_clean(raw, TRUE, TRUE), c("PHL", "LAO", "CHN"), 2021)
  expect_identical(out$status, c("observed", "no_observation", "needs_review"))
  expect_identical(unique(out$unit), "PER_100000_POP")
})

test_that("GHE coverage respects discrete requested years and population identity", {
  raw <- tibble::tibble(iso3 = "PHL", location_name = "Philippines", year = 2021L,
    sex = "TOTAL", age = "TOTAL", cause_code = "0", cause_name = "All causes",
    measure = "deaths", value = 0, low = NA_real_, high = NA_real_,
    population = 100000, unit = "deaths", level = 0L, cause_group = "0", rankable = FALSE)
  raw <- .dsi_record(raw, "ghe", "xmart", "https://example.org/ghe",
    kind = "observations", query = list(area = "PHL", year = c(2019L, 2021L),
      cause = 0, measure = "deaths"), complete = TRUE)
  out <- dsir_check_coverage(ghe_clean(raw, keep_dimensions = TRUE), "PHL", 2019:2021)
  expect_identical(out$status, c("no_observation", "needs_review", "observed"))
  expect_identical(unique(out$series), "deaths")
  expect_equal(out$value_num[3L], 0)
})
