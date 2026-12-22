year_release_csv <- function() {
  paste("iso3,year,e_inc_100k,e_inc_100k_lo,e_inc_100k_hi",
    "PHL,2021,69,45,92", "PHL,2022,67,44,91", "PHL,2023,65,42,90",
    "PHL,2024,63,40,88", "LAO,2024,80,70,90", sep = "\n")
}

test_that("GHO cache separates sparse selections and reuses equivalent ranges", {
  csv <- year_release_csv()
  hash <- digest::digest(charToRaw(csv), algo = "sha256", serialize = FALSE)
  testthat::local_mocked_bindings(.gho_release_pins = c("gtb-2026" = hash), .package = "DSIR")
  cache <- tempfile()
  calls <- 0L
  fetch <- function(..., cache_mode = "prefer") gho_data("MDG_0000000020", area = "PHL",
    backend = "release", release = "gtb-2026", cache = cache_mode, cache_dir = cache,
    clean = FALSE, ...)
  httr2::with_mocked_responses(function(req) {
    calls <<- calls + 1L
    httr2::response(200L, headers = list("content-type" = "text/csv"), body = charToRaw(csv))
  }, {
    sparse <- fetch(year = c(2024, 2021, 2024))
    expect_identical(sparse$TimeDim, c(2021L, 2024L))
    expect_identical(dsir_metadata(sparse)$query[["year"]], c(2021L, 2024L))
    expect_match(dsir_citation(sparse), "year=2021, 2024", fixed = TRUE)
    expect_identical(dsir_check_coverage(gho_clean(sparse, keep_metadata = TRUE),
      "PHL", 2021:2024)$status, c("observed", "needs_review", "needs_review", "observed"))
    replay <- fetch(year = c(2021L, 2024L), cache_mode = "only")
    expect_identical(dsir_metadata(replay)$delivery$mode, "offline")
    expect_identical(replay$TimeDim, sparse$TimeDim)
    expect_warning(fetch(year = c(2021, 2022, 2024), cache_mode = "only"), "No usable offline")
    expect_warning(fetch(cache_mode = "only"), "No usable offline")
    range <- fetch(year_from = 2021, year_to = 2024)
    expect_identical(range$TimeDim, 2021:2024)
    expect_identical(fetch(year = 2021:2024, cache_mode = "only")$TimeDim, 2021:2024)
    expect_identical(fetch(year = 2024)$TimeDim, 2024L)
    expect_identical(fetch(year_from = 2024L, year_to = 2024L,
      cache_mode = "only")$TimeDim, 2024L)
    expect_identical(calls, 3L)
    expect_error(compare_snapshots(data_snapshot(sparse), data_snapshot(range)), "scope")
    expect_equal(compare_snapshots(data_snapshot(sparse), data_snapshot(replay))$summary$n_unchanged, 2)
  })
})

test_that("GHO checkpoints and retries restore the exact selection of years", {
  csv <- year_release_csv()
  hash <- digest::digest(charToRaw(csv), algo = "sha256", serialize = FALSE)
  testthat::local_mocked_bindings(.gho_release_pins = c("gtb-2026" = hash), .package = "DSIR")
  path <- tempfile()
  batch <- function(..., resume = FALSE) gho_download("MDG_0000000020", area = "PHL",
    backend = "release", release = "gtb-2026", checkpoint = path, resume = resume,
    progress = FALSE, ...)
  calls <- 0L
  httr2::with_mocked_responses(function(req) {
    calls <<- calls + 1L
    body <- if (calls == 1L) sub("69", "68", csv) else csv
    httr2::response(200L, headers = list("content-type" = "text/csv"), body = charToRaw(body))
  }, {
    expect_warning(failed <- batch(year = c(2021, 2024)), "Some GHO requests failed")
    expect_identical(gho_download(failed, progress = FALSE)$data$year, c(2021L, 2024L))
    resumed <- batch(year = c(2024L, 2021L, 2021L), resume = TRUE)
    expect_identical(resumed$data$year, c(2021L, 2024L))
    expect_identical(batch(year = c(2021, 2024), resume = TRUE)$data, resumed$data)
    expect_error(batch(year_from = 2021, year_to = 2024, resume = TRUE), "original codes")
    expect_error(batch(year = c(2021, 2023, 2024), resume = TRUE), "original codes")
    expect_identical(calls, 3L)
    path <- tempfile()
    one <- batch(year_from = 2024, year_to = 2024)
    expect_identical(batch(year = 2024L, resume = TRUE)$data, one$data)
    path <- tempfile()
    all <- batch(year = 2021:2024)
    expect_identical(batch(year_from = 2021, year_to = 2024, resume = TRUE)$data, all$data)
    expect_identical(calls, 5L)
  })
})

test_that("freshness checks only the selected years and requires all of them", {
  reference <- data.frame(iso3 = "PHL", year = 2021:2024, estimate = 61:64,
    low = 41:44, high = 81:84)
  testthat::local_mocked_bindings(.dsi_gho_reference = function(programme) {
    list(edition = "Example", data = reference)
  }, .package = "DSIR")
  raw <- tibble::tibble(IndicatorCode = "MDG_0000000020", SpatialDim = "PHL",
    SpatialDimType = "COUNTRY", TimeDim = 2021:2024, TimeDimType = "YEAR",
    NumericValue = 61:64, Low = 41:44, High = 81:84)
  query <- list(indicator = "MDG_0000000020", area = "PHL", year = c(2021L, 2024L),
                actual_backend = "legacy")
  check <- function(rows) {
    x <- .dsi_record(raw[rows, ], "gho", "legacy", "example", "observations",
                     query, complete = TRUE)
    dsir_metadata(.dsi_gho_check_freshness(x))$freshness
  }
  expect_message(verified <- check(c(1, 4)), "matches")
  expect_equal(verified$expected_rows, 2)
  expect_warning(check(1:4), "outside the requested scope")
  expect_warning(mismatch <- check(1), "1 missing")
  expect_identical(mismatch$missing$year, 2024L)
  reference <- reference[1:3, ]
  expect_warning(incomplete <- check(c(1, 4)), "all requested years")
  expect_identical(incomplete$status, "unverified")
})
