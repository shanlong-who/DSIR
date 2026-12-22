sdg_batch_row <- function(code = "3.2.1", year = 2024, value = "25",
                          series = "SH_DYN_MORT", sex = "BOTHSEX") {
  sprintf(paste0(
    '{"indicator":["%s"],"series":"%s","geoAreaCode":"608",',
    '"timePeriodStart":%d,"value":"%s","dimensions":{"Sex":"%s"},',
    '"attributes":{"Units":"PER_1000"},"release":"R1"}'
  ), paste(code, collapse = '","'), series, year, value, sex)
}

sdg_batch_page <- function(rows, page = 1, pages = 1, total = length(rows)) {
  who_response(sprintf(paste0(
    '{"data":[%s],"pageNumber":%d,"totalPages":%d,"totalElements":%d}'
  ), paste(rows, collapse = ","), page, pages, total))
}

test_that("an SDG batch applies exact years and strata after checking every page", {
  pages <- list(
    sdg_batch_page(c(sdg_batch_row(year = 2015), sdg_batch_row(year = 2016),
                     sdg_batch_row(series = "OTHER")), 1, 2, 5),
    sdg_batch_page(c(sdg_batch_row(sex = "MALE"), sdg_batch_row(value = "0")), 2, 2, 5)
  )
  urls <- character()
  mock <- function(req) {
    urls <<- c(urls, req$url)
    pages[[length(urls)]]
  }
  batch <- httr2::with_mocked_responses(mock, {
    sdg_download("3.2.1", area = "PHL", page_size = 3L, year = c(2024, 2015),
                 series = "SH_DYN_MORT", dimensions = list(Sex = "BOTHSEX"))
  })
  expect_s3_class(batch, "sdg_batch")
  expect_length(urls, 2L)
  expect_true(all(grepl("areaCode=608", urls, fixed = TRUE)))
  expect_true(all(grepl("pageSize=3", urls, fixed = TRUE)))
  expect_false(any(grepl("2015|2024|BOTHSEX|SH_DYN_MORT", urls)))
  expect_equal(batch$status$status, "success")
  expect_equal(batch$status$rows, 2L)
  expect_identical(batch$status$backend, "unsdg")
  expect_identical(batch$data$year, c(2015L, 2024L))
  expect_equal(batch$data$value_num, c(25, 0))
  expect_identical(batch$data$dim_sex, rep("BOTHSEX", 2))
  expect_identical(batch$data$attr_units, rep("PER_1000", 2))
  expect_s3_class(batch$items[[1]], "dsir_data")
  meta <- batch$metadata[["3.2.1"]]
  expect_identical(meta, dsir_metadata(batch$items[[1]]))
  expect_true(meta$result$complete)
  expect_equal(meta$sources$record_count, 5)
  expect_equal(meta$sources$query[[1]]$pages_received, 2L)
  expect_equal(meta$query$year, c(2015, 2024))
  expect_match(dsir_citation(batch), "year=2015, 2024", fixed = TRUE)
})

test_that("shared SDG series retain all links and each requested indicator", {
  links <- c("1.5.1", "11.5.1", "13.1.1")
  page <- sdg_batch_page(sdg_batch_row(links, series = "VC_DSR_MISS"))
  inventory <- data.frame(code = c(" 11.5.1", "", "13.1.1", NA, "11.5.1"))
  calls <- character()
  mock <- function(req) {
    calls <<- c(calls, sub(".*indicator=([^&]+).*", "\\1", req$url))
    page
  }
  batch <- httr2::with_mocked_responses(mock, sdg_download(inventory))
  expected <- links[2:3]
  expect_identical(calls, expected)
  expect_identical(batch$status$code, expected)
  expect_identical(names(batch$items), expected)
  expect_identical(batch$data$id, expected)
  expect_identical(batch$data$indicator_codes, list(links, links))
  expect_identical(batch$data$series, rep("VC_DSR_MISS", 2))
  citations <- dsir_citation(batch, "table")
  expect_identical(citations$indicator, expected)
  expect_identical(citations$source, rep("sdg", 2))
  expect_identical(citations$backend, rep("unsdg", 2))
  expect_identical(citations$status, rep("complete", 2))
  for (field in c("indicator", "indicator_code", "IndicatorCode")) {
    names(inventory) <- field
    again <- httr2::with_mocked_responses(mock, sdg_download(inventory))
    expect_identical(again$status$code, expected)
  }
})

test_that("status-only SDG observations remain distinct from invalid year responses", {
  code <- "3.2.1"
  status <- sdg_batch_row(value = "Not applicable")
  undated <- sub('"timePeriodStart":2024,', "", sdg_batch_row(), fixed = TRUE)
  pages <- list(sdg_batch_page(status), sdg_batch_page(undated))
  httr2::with_mocked_responses(pages, {
    item <- sdg_download(code, year_from = 2023, year_to = 2024)
    expect_identical(item$status$status, "status_only")
    expect_identical(item$status$latest_year, 2024L)
    expect_true(is.na(item$status$latest_usable))
    expect_identical(item$data$value, "Not applicable")
    expect_warning(invalid <- sdg_download(code, year = 2024), "failed")
    expect_identical(invalid$status$status, "failed")
    expect_match(invalid$status$message, "timePeriodStart")
    expect_equal(nrow(invalid$data), 0L)
    expect_error(dsir_citation(invalid), "no completed")
  })
})

test_that("an incomplete SDG item is isolated, cannot replace a snapshot and can be retried", {
  codes <- c("3.2.1", "3.2.2", "3.1.1")
  neo <- sdg_batch_row(codes[2], series = "SH_DYN_NMR")
  replies <- list(sdg_batch_page(sdg_batch_row()),
                  sdg_batch_page(neo, 1, 2, 2), sdg_batch_page(character(), 2, 2, 2),
                  sdg_batch_page(character(), pages = 0), sdg_batch_page(neo))
  calls <- character()
  mock <- function(req) {
    calls <<- c(calls, sub(".*indicator=([^&]+).*", "\\1", req$url))
    replies[[length(calls)]]
  }
  httr2::with_mocked_responses(mock, {
    expect_warning(first <- sdg_download(codes, area = "PHL", year = 2024), "failed")
    expect_identical(first$status$status, c("success", "failed", "empty"))
    expect_identical(first$data$id, "3.2.1")
    expect_false(first$metadata[["3.2.2"]]$result$complete)
    expect_warning(tab <- dsir_citation(first, "table"), "Omitting")
    expect_identical(tab$indicator, codes[c(1, 3)])
    expect_error(sdg_download(first, year = 2023))
    retry <- sdg_download(first)
    expect_identical(calls, codes[c(1, 2, 2, 3, 2)])
    expect_identical(retry$selection, first$selection)
    expect_identical(retry$items[[1]], first$items[[1]])
    expect_identical(retry$status$status, c("success", "success", "empty"))
    expect_identical(retry$data$id, codes[1:2])
    expect_identical(sdg_download(retry), retry)
    expect_length(calls, 5L)
  })
  path <- withr::local_tempfile(fileext = ".rds")
  expect_identical(snapshot(retry, path), retry)
  expect_warning(attempt <- snapshot(first, path, refresh = TRUE), "not updated")
  expect_identical(attempt, first)
  expect_identical(snapshot(stop("unexpected refresh"), path), retry)
})

test_that("an SDG checkpoint keeps completed indicators and enforces the query scope", {
  folder <- withr::local_tempdir()
  codes <- c("3.2.1", "3.2.2")
  replies <- list(sdg_batch_page(sdg_batch_row()), who_response("{}", 404L),
                  sdg_batch_page(sdg_batch_row(codes[2], series = "SH_DYN_NMR")))
  calls <- character()
  mock <- function(req) {
    calls <<- c(calls, sub(".*indicator=([^&]+).*", "\\1", req$url))
    replies[[length(calls)]]
  }
  run <- function(year = c(2015, 2024), resume = TRUE, indicators = codes) {
    sdg_download(indicators, area = "PHL", year = year, checkpoint = folder, resume = resume)
  }
  httr2::with_mocked_responses(mock, {
    expect_warning(first <- run(resume = FALSE), "failed")
    expect_identical(first$status$status, c("success", "failed"))
    expect_error(run(year = 2015:2024))
    expect_error(run(indicators = rev(codes)))
    expect_identical(calls, codes)
    resumed <- run(year = c(2024, 2015, 2015))
    expect_identical(resumed$checkpoint$id, first$checkpoint$id)
    expect_true(resumed$checkpoint$durable)
    expect_identical(resumed$checkpoint$saved_codes, codes)
    expect_identical(resumed$items[[1]], first$items[[1]])
    expect_identical(resumed$data$id, codes)
    expect_identical(run()$items, resumed$items)
    expect_identical(calls, codes[c(1, 2, 2)])
  })
})

test_that("invalid SDG inventories and year selections fail before requests", {
  calls <- 0L
  httr2::with_mocked_responses(function(req) {
    calls <<- calls + 1L
    who_response("{}", 404L)
  }, {
    expect_error(sdg_download(c(NA_character_, "")))
    expect_error(sdg_download(data.frame(series = "SH_DYN_MORT")))
    expect_error(sdg_download("3.2.1", year = "latest"))
    expect_error(sdg_download("3.2.1", year = 2024, year_from = 2015))
    expect_error(sdg_download("3.2.1", year_from = 2024, year_to = 2015))
    expect_error(sdg_download("3.2.1", page_size = 0))
    expect_error(sdg_download("3.2.1", page_size = 3.5))
    expect_error(sdg_download("3.2.1", resume = TRUE))
    expect_identical(calls, 0L)
  })
})
