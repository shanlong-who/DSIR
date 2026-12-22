# Exercise routing and pagination with a gap between the requested years.
year_xmart_fixture <- function(env = parent.frame()) {
  testthat::local_mocked_bindings(
    .xmart_gho_route = function(indicator) list(code = indicator, id = "I1",
      name = "Example", unit = "percent", path = "DATA_/RELAY_TEST"),
    .xmart_fields = function(path) c("Sys_PK", "IND_ID", "DIM_TIME",
      "DIM_GEO_CODE_TYPE", "DIM_GEO_CODE_M49", "DIM_SEX", "PERCENT_N"),
    .xmart_geo_code = function(code, inverse = FALSE) {
      if (inverse) rep("PHL", length(code)) else rep("608", length(code))
    }, .package = "DSIR", .env = env)
}

year_request <- function(operation, backend) {
  request <- switch(operation, data = gho_data, count = gho_count,
                    has_data = gho_has_data, coverage = gho_coverage)
  args <- list(indicator = "X", spatial_type = "country", area = "PHL",
               year = c(2024, 2020, 2024), backend = backend)
  if (operation == "data") args$clean <- FALSE
  do.call(request, args)
}

test_that("xMart applies the requested years after automatic provider selection", {
  year_xmart_fixture()
  row <- data.frame(Sys_PK = 1:2, IND_ID = "I1", DIM_GEO_CODE_TYPE = "COUNTRY",
    DIM_GEO_CODE_M49 = "608", DIM_TIME = c("2020", "2024"), PERCENT_N = c(33, 55))
  testthat::local_mocked_bindings(.who_query = function(path, params) {
    if (identical(params[["$select"]], "IND_ID")) {
      # The availability probe selects the backend for the whole indicator.
      expect_false(grepl("DIM_TIME", params[["$filter"]], fixed = TRUE))
      return(list("@odata.count" = 1, value = data.frame(IND_ID = "I1")))
    }
    expect_match(params[["$filter"]], "DIM_TIME in ('2020','2024')", fixed = TRUE)
    list("@odata.count" = 2, value = utils::head(row, params[["$top"]]))
  }, .package = "DSIR")
  d <- year_request("data", "auto")
  expect_equal(d$TimeDim, c(2020L, 2024L))
  expect_equal(dsir_metadata(d)$query[["year"]], c(2020L, 2024L))
  expect_equal(as.integer(year_request("count", "auto")), 2L)
  expect_true(as.logical(year_request("has_data", "auto")))
  expect_equal(year_request("coverage", "auto")$n_years, 2L)

  row$DIM_TIME[2] <- "2021"
  for (op in c("data", "coverage")) {
    expect_warning(bad <- year_request(op, "xmart"), "discarded")
    expect_equal(nrow(bad), 0L)
    expect_false(dsir_metadata(bad)$result$complete)
  }
})

test_that("automatic legacy fallback retains the selected years", {
  year_xmart_fixture()
  testthat::local_mocked_bindings(.who_auto_available = function(route) FALSE, .package = "DSIR")
  httr2::with_mocked_responses(function(req) {
    expect_match(utils::URLdecode(req$url), "TimeDim in (2020,2024)", fixed = TRUE)
    who_response('{"@odata.count":0,"value":[]}')
  }, {
    expect_warning(d <- year_request("data", "auto"), "trying legacy")
    expect_identical(attr(d, "who_provenance")$backend, "legacy")
    expect_equal(dsir_metadata(d)$query[["year"]], c(2020L, 2024L))
    expect_true(dsir_metadata(d)$result$complete)
  })
})

test_that("legacy keeps exact numeric years and checks even the last page", {
  page <- function(id, time, link = "") who_response(paste0(
    '{"@odata.count":2,"value":[{"Id":', id, ',"IndicatorCode":"X",',
    '"SpatialDim":"PHL","SpatialDimType":"COUNTRY","TimeDim":', time,
    ',"NumericValue":22}]', link, '}'))
  last <- 2024L
  httr2::with_mocked_responses(function(req) {
    url <- utils::URLdecode(req$url)
    if (endsWith(url, "$skip=1")) return(page(2, last))
    expect_match(url, "TimeDim in (2020,2024)", fixed = TRUE)
    if (grepl("$top=0", url, fixed = TRUE)) {
      return(who_response('{"@odata.count":2,"value":[]}'))
    }
    if (grepl("$top=1", url, fixed = TRUE)) return(page(1, 2020))
    page(1, 2020, ',"@odata.nextLink":"https://ghoapi.azureedge.net/api/X?$skip=1"')
  }, {
    expect_true(year_request("has_data", "legacy"))
    expect_equal(year_request("count", "legacy"), 2L)
    expect_equal(year_request("data", "legacy")$TimeDim, c(2020L, 2024L))
    expect_equal(year_request("coverage", "legacy")$n_years, 2L)
    last <- 2021L
    for (op in c("data", "coverage")) {
      expect_warning(bad <- year_request(op, "legacy"), "discarded")
      expect_equal(nrow(bad), 0L)
      expect_false(dsir_metadata(bad)$result$complete)
    }
  })
})
