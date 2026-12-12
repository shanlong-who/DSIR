test_that("GHO batch retries only failed codes and keeps text, zeros and context", {
  calls <- character()
  local_mocked_bindings(gho_data = function(indicator, ...) {
    calls <<- c(calls, indicator)
    if (indicator == "RETRY" && sum(calls == "RETRY") == 1L) stop("fixture failure")
    raw <- data.frame(IndicatorCode = indicator, IndicatorName = "Test",
      SpatialDim = "PHL", TimeDim = 2020L, Unit = "percent",
      Value = switch(indicator, STATUS = "Not applicable", YES = "Yes", "0"),
      NumericValue = if (indicator %in% c("STATUS", "YES")) NA_real_ else 0)
    if (indicator == "EMPTY") raw <- raw[0, ]
    raw <- .dsi_record(raw, "gho", "legacy", "fixture", kind = "observations",
      query = list(actual_backend = "legacy"), complete = TRUE)
    gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  })
  inventory <- data.frame(indicator_code = c(" A", "A", "RETRY", "YES", "STATUS", "EMPTY", "", NA, "NA"))
  expect_warning(out <- gho_download(inventory, backend = "legacy"), "failed")
  expect_equal(out$status$status, c("success", "failed", "success", "status_only", "empty"))
  expect_equal(out$status$latest_year[4], 2020L)
  expect_true(is.na(out$status$latest_usable[4]))
  expect_equal(out$status$latest_usable[c(1, 3)], c(2020L, 2020L))
  expect_equal(nrow(out$data), 3L)
  expect_error(gho_download(out, area = "LAO"), "original")
  retry <- gho_download(out)
  expect_equal(calls, c("A", "RETRY", "YES", "STATUS", "EMPTY", "RETRY"))
  expect_equal(nrow(retry$data), 4L)
  expect_identical(retry$items$A, out$items$A)
  expect_equal(dsir_metadata(retry$items$RETRY)$result$status, "success")
  expect_identical(gho_download(retry), retry)
  expect_error(gho_download("A", backend = "both"), "backend")
  expect_error(gho_download(data.frame(code = "A")), "indicator_code")
})

test_that("information requests match exact codes and avoid unnecessary downloads", {
  local_mocked_bindings(gho_indicators = function(search, backend) {
    table <- tibble::tibble(IndicatorCode = "MH_6", IndicatorName = "Test", backend = "legacy")
    .dsi_record(table, "gho", c("xmart", "legacy"), "fixture", complete = TRUE)
  }, gho_coverage = function(...) {
    .dsi_record(tibble::tibble(location = "PHL", year_min = 2010L, year_max = 2018L),
                "gho", "legacy", "fixture", complete = TRUE)
  })
  expect_equal(gho_info("MH_6")$listed, c(FALSE, TRUE))
  expect_false(any(gho_info("Test")$listed))
  out <- gho_info("MH_6", area = "PHL")
  expect_identical(out$latest_year, c(NA_integer_, 2018L))
  expect_match(out$download[2], "legacy")
  expect_true(is.na(out$download[1]))
})
