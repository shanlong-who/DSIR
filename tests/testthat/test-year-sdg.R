sdg_year_page <- function(page, years, total = 3L, pages = 2L) {
  rows <- sprintf(paste0(
    '{"indicator":["3.2.1"],"geoAreaCode":"608","series":"S",',
    '"timePeriodStart":%s,"dimensions":{"Sex":"BOTHSEX"},',
    '"attributes":{"Units":"PER_1000"},"value":"25"}'
  ), years)
  who_response(paste0(
    '{"data":[', paste(rows, collapse = ","), '],"pageNumber":', page,
    ',"totalPages":', pages, ',"totalElements":', total, '}'
  ))
}

test_that("sparse SDG years filter after page checks and preserve the original scope", {
  pages <- list(sdg_year_page(1, c(2015, 2016)), sdg_year_page(2, 2024))
  urls <- character()
  mock <- function(req) {
    urls <<- c(urls, req$url)
    pages[[length(urls)]]
  }
  raw <- httr2::with_mocked_responses(mock, {
    sdg_data("3.2.1", area = "PHL", year = c(2024, 2015, 2015),
             series = "S", dimensions = list(Sex = "BOTHSEX"), clean = FALSE)
  })
  expect_length(urls, 2)
  expect_false(any(grepl("timePeriod|2015|2024", urls)))
  expect_equal(raw$timePeriodStart, c(2015, 2024))
  meta <- dsir_metadata(raw)
  expect_identical(meta$query$year, c(2015L, 2024L))
  expect_equal(meta$sources$record_count, 3)
  expect_equal(meta$result$rows, 2)
  expect_true(meta$result$complete)
  expect_match(dsir_citation(raw), "year=2015, 2024", fixed = TRUE)
  expect_equal(data_snapshot(raw)$scope$query$year, c(2015, 2024))
  httr2::with_mocked_responses(pages, {
    x <- sdg_coverage("3.2.1", area = "PHL", year = c(2015, 2024))
    expect_equal(x$n_obs, 2L)
    expect_equal(x$n_years, 2L)
    expect_identical(dsir_metadata(x)$query$year, c(2015L, 2024L))
  })
})

test_that("exact SDG years and equivalent inclusive bounds agree", {
  page <- sdg_year_page(1, 2020:2022, pages = 1)
  httr2::with_mocked_responses(function(req) page, {
    one <- sdg_data("3.2.1", year = 2021)
    expect_identical(one$year, 2021L)
    classic <- sdg_data("3.2.1", NULL, 2021, 2021, 1000L, NULL, NULL, FALSE)
    expect_equal(dsir_metadata(one)$query, dsir_metadata(classic)$query)
    exact <- sdg_data("3.2.1", year = 2022:2021, clean = FALSE)
    old <- sdg_data("3.2.1", year_from = 2021, year_to = 2022, clean = FALSE)
    expect_equal(exact$timePeriodStart, 2021:2022)
    expect_identical(data_snapshot(exact)$scope, data_snapshot(old)$scope)
    expect_equal(sdg_coverage("3.2.1", year = 2021)$n_years, 1L)
    empty <- sdg_data("3.2.1", year = c(2015, 2024))
    expect_equal(nrow(empty), 0L)
    expect_identical(dsir_metadata(empty)$result$status, "empty")
    expect_true(dsir_metadata(empty)$result$complete)
    expect_equal(nrow(sdg_coverage("3.2.1", year = 2019)), 0L)
  })
})

test_that("an SDG year selection cannot hide invalid or incomplete responses", {
  httr2::with_mocked_responses(list(sdg_year_page(1, c(2015, 2016)),
                                    sdg_year_page(2, 2024, total = 4)), {
    expect_warning(out <- sdg_data("3.2.1", year = 2015), class = "dsir_incomplete_data")
    expect_equal(nrow(out), 0L)
    expect_identical(dsir_metadata(out)$result$status, "incomplete")
  })
  httr2::with_mocked_responses(who_page('{"data":[{"value":"1"}],"totalPages":1}'), {
    expect_warning(out <- sdg_data("3.2.1", year = 2020), "timePeriodStart")
    expect_equal(nrow(out), 0L)
    expect_identical(dsir_metadata(out)$result$status, "invalid")
  })
  httr2::with_mocked_responses(list(sdg_year_page(1, c(2020.5, 2020, 2022), pages = 1)), {
    expect_identical(sdg_data("3.2.1", year = 2020)$year, 2020L)
  })
  for (fn in list(sdg_data, sdg_coverage)) {
    expect_error(fn("3.2.1", year = "latest"), "year")
    expect_error(fn("3.2.1", year = 2020, year_from = 2019), "year")
  }
})
