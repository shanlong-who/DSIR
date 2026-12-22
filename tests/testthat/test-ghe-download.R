local_ghe_download_catalog <- function() {
  fields <- c("Sys_PK", "DIM_COUNTRY_CODE", "DIM_YEAR_CODE", "DIM_SEX_CODE",
    "DIM_AGEGROUP_CODE", "DIM_GHECAUSE_CODE", "DIM_GHECAUSE_TITLE",
    "ATTR_POPULATION_NUMERIC", "FLAG_LEVEL", "DIM_CAUSE_GROUP", "FLAG_RANKABLE",
    "VAL_DTHS_COUNT_NUMERIC", "VAL_DTHS_RATE100K_NUMERIC")
  testthat::local_mocked_bindings(
    ghe_dimensions = function(dimension) {
      if (dimension == "measure") {
        x <- .ghe_measures()
        return(x[x$code %in% c("deaths", "death_rate"), ])
      }
      tibble::tibble(code = switch(dimension, area = "PHL", year = as.character(2021:2023),
        sex = "TOTAL", age = "TOTAL"))
    },
    ghe_causes = function(search = NULL) tibble::tibble(cause_code = c("0", "10", "20", "30")),
    .xmart_fields = function(path) fields, .package = "DSIR", .env = parent.frame())
}

ghe_download_response <- function(code, deaths = 100) {
  who_response(paste0('{"@odata.count":1,"value":[{"Sys_PK":1,',
    '"DIM_COUNTRY_CODE":"PHL","DIM_YEAR_CODE":2023,"DIM_SEX_CODE":"TOTAL",',
    '"DIM_AGEGROUP_CODE":"TOTAL","DIM_GHECAUSE_CODE":', code, ',',
    '"DIM_GHECAUSE_TITLE":"Example ', code, '","ATTR_POPULATION_NUMERIC":100000,',
    '"FLAG_LEVEL":0,"DIM_CAUSE_GROUP":1,"FLAG_RANKABLE":0,',
    '"VAL_DTHS_COUNT_NUMERIC":', deaths, ',"VAL_DTHS_RATE100K_NUMERIC":100}]}'))
}

test_that("GHE downloads retain the cause, measures, dimensions and acquisition", {
  local_ghe_download_catalog()
  url <- NULL
  httr2::with_mocked_responses(function(req) {
    url <<- utils::URLdecode(req$url)
    ghe_download_response(0)
  }, out <- ghe_download(0, area = "PHL", year = 2023, sex = "TOTAL", age = "TOTAL",
    measure = c("deaths", "death_rate"), progress = FALSE))
  expect_s3_class(out, "ghe_batch")
  expect_identical(out$status$code, "0")
  expect_identical(out$status$backend, "xmart")
  expect_identical(out$status$status, "success")
  expect_equal(out$status$rows, 2L)
  expect_named(out$items, "0")
  expect_s3_class(out$items[["0"]], "dsir_data")
  expect_identical(out$metadata[["0"]]$query$cause, "0")
  expect_identical(out$data$id, c("0", "0"))
  expect_setequal(out$data$series, c("deaths", "death_rate"))
  expect_identical(out$data$dim_sex, rep("TOTAL", 2))
  expect_identical(out$data$dim_age, rep("TOTAL", 2))
  expect_equal(out$data$population, rep(100000, 2))
  expect_setequal(out$data$unit, c("deaths", "per 100,000 population"))
  for (filter in c("DIM_GHECAUSE_CODE eq 0", "DIM_YEAR_CODE eq 2023",
                   "DIM_COUNTRY_CODE eq 'PHL'", "DIM_SEX_CODE eq 'TOTAL'",
                   "DIM_AGEGROUP_CODE eq 'TOTAL'")) {
    expect_match(url, filter, fixed = TRUE)
  }
  expect_match(dsir_citation(out), "Global Health Estimates")
})

test_that("GHE downloads accept cause inventories and retain confirmed empty responses", {
  local_ghe_download_catalog()
  for (inventory in list(data.frame(cause_code = factor(c(" 10", "", NA, "10"))), data.frame(cause = 10L),
                         data.frame(code = "10"), "10")) {
    httr2::with_mocked_responses(who_page('{"@odata.count":0,"value":[]}'),
      out <- ghe_download(inventory, year_from = 2021, year_to = 2023, progress = FALSE))
    expect_identical(out$status$code, "10")
    expect_identical(out$status$status, "empty")
    expect_equal(out$status$rows, 0)
    expect_equal(nrow(out$data), 0L)
    expect_identical(dsir_citation(out, "table")$indicator, "10")
  }
})

test_that("GHE retries only failed causes and cites each completed acquisition", {
  local_ghe_download_catalog()
  calls <- character()
  httr2::with_mocked_responses(function(req) {
    code <- sub(".*DIM_GHECAUSE_CODE eq ([0-9]+).*", "\\1", utils::URLdecode(req$url))
    calls <<- c(calls, code)
    if (code == "10") return(who_response('{"@odata.count":0,"value":[]}'))
    if (code == "20" && sum(calls == "20") == 1) return(who_response("{}", 503L))
    ghe_download_response(code, if (code == "30") "null" else 0)
  }, {
    expect_warning(out <- ghe_download(c(0, 20, 10, 30, 20), area = "PHL",
      year = c(2021, 2023), measure = "deaths", progress = FALSE), "failed")
    expect_identical(calls, c("0", "20", "10", "30"))
    expect_identical(out$status$code, calls)
    expect_identical(out$status$status, c("success", "failed", "empty", "status_only"))
    expect_equal(out$status$rows, c(1L, NA, 0L, 1L))
    expect_equal(out$status$latest_usable, c(2023L, NA, NA, NA))
    expect_true(nzchar(out$status$message[2]))
    expect_equal(out$data$value_num, c(0, NA_real_))
    expect_warning(cites <- dsir_citation(out, "table"), "Omitting")
    expect_identical(cites$indicator, c("0", "10", "30"))
    expect_true(all(cites$source == "ghe" & cites$backend == "xmart"))
    expect_match(cites$scope, "year=2021, 2023", fixed = TRUE)
    expect_error(ghe_download(out, measure = "death_rate"), "original")
    retry <- ghe_download(out, progress = FALSE)
    expect_identical(retry$items[["0"]], out$items[["0"]])
    expect_identical(retry$status$status, c("success", "success", "empty", "status_only"))
    expect_identical(dsir_citation(retry, "table")$indicator, retry$status$code)
    expect_identical(ghe_download(retry, progress = FALSE), retry)
    expect_identical(calls, c("0", "20", "10", "30", "20"))
    file <- withr::local_tempfile(fileext = ".rds")
    expect_message(snapshot(retry, file), "written")
    expect_warning(snapshot(out, file, refresh = TRUE), "not updated")
    expect_identical(readRDS(file), retry)
  })
})

test_that("GHE downloads reject invalid inputs before requesting observations", {
  local_ghe_download_catalog()
  calls <- 0L
  httr2::with_mocked_responses(function(req) {
    calls <<- calls + 1L
    who_response("{}", 503L)
  }, {
    for (bad in list(NULL, character(), "", NA_character_, data.frame(name = "10"),
                     -1, 1.5, "diabetes")) {
      expect_error(ghe_download(bad), "code")
    }
    expect_error(ghe_download(0, progress = NA), "progress")
    expect_error(ghe_download(0, resume = TRUE), "checkpoint")
    expect_error(ghe_download(0, year = 2023, year_from = 2020), "year")
    expect_error(ghe_download(0, year_from = 2023, year_to = 2021), "year")
    expect_error(ghe_download(0, year = 2022.5), "year")
    expect_error(ghe_download(0, measure = "typo"), "measure")
    expect_warning(unknown <- ghe_download(999, progress = FALSE), "failed")
    expect_identical(unknown$status$status, "failed")
    expect_match(unknown$status$message, "Unknown GHE cause")
    expect_error(dsir_citation(unknown), "no completed")
    expect_identical(calls, 0L)
  })
})

test_that("GHE checkpoints reuse exact selections and resume only failed causes", {
  local_ghe_download_catalog()
  path <- tempfile()
  urls <- character()
  batch <- function(codes = c(0, 20), year = c(2021, 2023), measure = "deaths", resume = TRUE) {
    ghe_download(codes, area = "PHL", year = year, measure = measure, checkpoint = path,
      resume = resume, progress = FALSE)
  }
  httr2::with_mocked_responses(function(req) {
    urls <<- c(urls, utils::URLdecode(req$url))
    if (length(urls) == 2L) return(who_response("{}", 503L))
    ghe_download_response(if (length(urls) == 1L) 0 else 20)
  }, {
    expect_warning(first <- batch(resume = FALSE), "failed")
    expect_true(first$checkpoint$durable)
    expect_error(batch(codes = c(20, 0)), "original")
    expect_error(batch(year = 2021:2023), "original")
    expect_error(batch(measure = "death_rate"), "original")
    resumed <- batch(codes = c("0", "20"), year = c(2023L, 2021L, 2021L))
    expect_identical(resumed$checkpoint$id, first$checkpoint$id)
    expect_identical(resumed$checkpoint$saved_codes, c("0", "20"))
    expect_identical(resumed$items[["0"]], first$items[["0"]])
    expect_identical(resumed$status$status, c("success", "success"))
    expect_identical(batch()$data, resumed$data)
    expect_length(urls, 3L)
    expect_match(urls[3], "DIM_GHECAUSE_CODE eq 20", fixed = TRUE)
    years <- sub(".*DIM_YEAR_CODE in \\(([0-9,]+)\\).*", "\\1", urls)
    for (values in strsplit(years, ",", fixed = TRUE)) {
      expect_setequal(unique(values), c("2021", "2023"))
    }
  })
})
