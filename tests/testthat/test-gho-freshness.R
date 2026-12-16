freshness_gho_rows <- function() {
  tibble::tibble(IndicatorCode = "MDG_0000000020", IndicatorName = "TB incidence",
    SpatialDim = c("MNG", "MNG", "PHL", "PHL"), SpatialDimType = "COUNTRY",
    TimeDim = rep(2024:2025, 2), TimeDimType = "YEAR",
    NumericValue = c(23, 22, 62, 61), Low = c(17, 17, 34, 33),
    High = c(31, 30, 102, 100))
}

freshness_mock_gho <- function(rows, complete = TRUE, calls = NULL) {
  function(operation, ..., backend = NULL) {
    query <- list(...)
    actual <- if (identical(backend, "legacy")) "legacy" else "xmart"
    query$actual_backend <- actual
    if (!is.null(calls)) calls$backends <- c(calls$backends, actual)
    rows$Provider <- rep(actual, nrow(rows))
    DSIR:::.dsi_record(rows, "gho", actual, "https://example.org/gho", "observations",
      query, complete = complete, status = if (!complete) "failed" else if (nrow(rows)) "success" else "empty")
  }
}

freshness_with_reference <- function(code, csv = NULL, calls = NULL,
                                     edition = 2026, fail_page = FALSE) {
  repo <- paste0("gtbreport", edition)
  file <- paste0("TB_burden_estimates_countries_", edition, "-08-25.csv")
  if (is.null(csv)) {
    csv <- paste("iso3,year,e_inc_100k,e_inc_100k_lo,e_inc_100k_hi",
      "MNG,2024,23,17,31", "MNG,2025,22,17,30",
      "PHL,2024,62,34,102", "PHL,2025,61,33,100",
      "LAO,2025,11,9,13", sep = "\n")
  }
  urls <- c(
    "https://www.who.int/teams/global-tuberculosis-programme/data",
    paste0("https://api.github.com/repos/GTB-TME/", repo, "/contents/gtb_database/estimates"),
    paste0("https://raw.githubusercontent.com/GTB-TME/", repo, "/main/gtb_database/estimates/", file)
  )
  mock <- function(req) {
    if (!is.null(calls)) calls$urls <- c(calls$urls, req$url)
    step <- match(req$url, urls)
    if (is.na(step)) stop("Unexpected request in freshness test.")
    body <- switch(step,
      paste0("<a href='https://github.com/GTB-TME/", repo, "/tree/main/gtb_database/estimates'>Estimates</a>"),
      paste0('[{"name":"', file, '"}]'), csv)
    httr2::response(status_code = if (step == 1L && fail_page) 503L else 200L,
      headers = list("content-type" = c("text/html", "application/json", "text/csv")[step]),
      body = charToRaw(body))
  }
  httr2::with_mocked_responses(mock, code)
}

test_that("freshness is opt-in and verified metadata survives cleaning", {
  calls <- new.env()
  rows <- freshness_gho_rows()
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rows, calls = calls), .package = "DSIR")
  fetch <- function(...) gho_data("MDG_0000000020", "country", c("MNG", "PHL"), 2024, 2025,
    backend = "legacy", ...)
  expect_error(fetch(check_freshness = NA), "check_freshness")
  freshness_with_reference(plain <- fetch(clean = FALSE), calls = calls)
  expect_null(calls$urls)
  expect_null(dsir_metadata(plain)$freshness)

  freshness_with_reference({
    expect_message(checked <- fetch(clean = FALSE, check_freshness = TRUE), "legacy matches")
  }, calls = calls, edition = 2027)
  report <- dsir_metadata(checked)$freshness
  expect_identical(report$status, "verified")
  expect_identical(report$reference$edition, "WHO Global tuberculosis report 2027")
  expect_match(report$reference$sha256, "^[a-f0-9]{64}$")
  expect_equal(report$expected_rows, 4L)
  expect_length(calls$urls, 3L)
  expect_identical(calls$backends, c("legacy", "legacy"))
  expect_equal(as.data.frame(checked), as.data.frame(plain), ignore_attr = TRUE)
  cleaned <- gho_clean(checked)
  expect_identical(dsir_metadata(cleaned)$freshness, report)
  expect_identical(dsir_metadata(gho_clean(cleaned, output = "tibble"))$freshness, report)
  expect_output(print(dsir_metadata(cleaned)), "GHO freshness  verified", fixed = TRUE)
})

test_that("freshness flags missing country-years and changes to history on the chosen backend", {
  calls <- new.env()
  rows <- freshness_gho_rows()[c(1, 3, 4), ]
  rows$NumericValue[1] <- 24
  rows$High[2] <- 103
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rows, calls = calls), .package = "DSIR")
  freshness_with_reference({
    expect_warning(checked <- gho_data("MDG_0000000020", area = c("MNG", "PHL"),
      year_from = 2024, backend = "auto", check_freshness = TRUE),
      "1 missing, 0 extra, and 2 changed", class = "dsir_gho_freshness_warning")
  })
  report <- dsir_metadata(checked)$freshness
  expect_identical(report$status, "mismatch")
  expect_identical(report$backend, "xmart")
  expect_identical(report$missing$iso3, "MNG")
  expect_identical(report$missing$year, 2025L)
  expect_identical(report$changed$year, c(2024L, 2024L))
  expect_identical(report$changed$estimate_changed, c(TRUE, FALSE))
  expect_identical(report$changed$high_changed, c(FALSE, TRUE))
  expect_identical(sort(checked$value_num), sort(rows$NumericValue))
  expect_identical(calls$backends, "xmart")
})

test_that("a verified empty GHO response still detects missing official rows", {
  rows <- freshness_gho_rows()[0, ]
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rows), .package = "DSIR")
  freshness_with_reference({
    expect_warning(x <- gho_data("MDG_0000000020", "country", "PHL", 2025, 2025,
      check_freshness = TRUE), "1 missing", class = "dsir_gho_freshness_warning")
  })
  expect_equal(nrow(x), 0L)
  expect_identical(dsir_metadata(x)$freshness$missing$iso3, "PHL")
  expect_identical(dsir_metadata(x)$freshness$missing$year, 2025L)
})

test_that("freshness does not treat extra or ambiguous observations as verified", {
  rows <- freshness_gho_rows()
  extra <- rows[1L, ]
  extra$TimeDim <- 2026L
  fetch <- function() {
    gho_data("MDG_0000000020", "country", c("PHL", "MNG"), check_freshness = TRUE)
  }
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rbind(rows, extra)), .package = "DSIR")
  freshness_with_reference({
    expect_warning(x <- fetch(), "0 missing, 1 extra", class = "dsir_gho_freshness_warning")
  })
  expect_identical(dsir_metadata(x)$freshness$extra$year, 2026L)

  calls <- new.env()
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rbind(rows, rows[1L, ])), .package = "DSIR")
  freshness_with_reference({
    expect_warning(x <- fetch(), "identifiers are missing, invalid, or ambiguous",
      class = "dsir_gho_freshness_warning")
  }, calls = calls)
  expect_null(calls$urls)
  expect_identical(dsir_metadata(x)$freshness$status, "unverified")
})

test_that("unverifiable requests keep their data and explain the problem", {
  rows <- freshness_gho_rows()
  calls <- new.env()
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rows), .package = "DSIR")
  freshness_with_reference({
    expect_warning(x <- gho_data("UNREGISTERED", check_freshness = TRUE),
      "No official release comparison", class = "dsir_gho_freshness_warning")
    expect_identical(dsir_metadata(x)$freshness$status, "unverified")
    expect_warning(gho_data("MDG_0000000020", "country", dim1 = "SEX_BTSX",
      check_freshness = TRUE), "unstratified country data", class = "dsir_gho_freshness_warning")
  }, calls = calls)
  expect_null(calls$urls)

  fetch <- function(end = 2025) gho_data("MDG_0000000020", "country", c("PHL", "MNG"),
    2024, end, check_freshness = TRUE)
  freshness_with_reference({
    expect_warning(x <- fetch(), "could not be verified", class = "dsir_gho_freshness_warning")
  }, fail_page = TRUE)
  expect_match(dsir_metadata(x)$freshness$reason, "503")
  expect_equal(nrow(x), 4L)
  freshness_with_reference({
    expect_warning(x <- fetch(2026), "does not cover the full requested year range",
      class = "dsir_gho_freshness_warning")
  })
  expect_identical(dsir_metadata(x)$freshness$status, "unverified")
  expect_identical(dsir_metadata(x)$freshness$reference$edition, "WHO Global tuberculosis report 2026")
  freshness_with_reference({
    expect_warning(fetch(), "does not have the expected country estimates schema",
      class = "dsir_gho_freshness_warning")
  }, csv = "iso3,year\nMNG,2025")
  testthat::local_mocked_bindings(.who_gho = freshness_mock_gho(rows[0, ], complete = FALSE),
    .package = "DSIR")
  freshness_with_reference({
    expect_warning(x <- fetch(), "GHO retrieval is incomplete", class = "dsir_gho_freshness_warning")
  }, calls = calls)
  expect_null(calls$urls)
  expect_identical(dsir_metadata(x)$freshness$status, "unverified")
})
