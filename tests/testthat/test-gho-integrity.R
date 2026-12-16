integrity_xmart <- function(env = parent.frame()) {
  testthat::local_mocked_bindings(
    .xmart_gho_route = function(indicator) list(code = indicator, id = "I1",
      name = "Test", unit = "percent", path = "DATA_/RELAY_TEST"),
    .xmart_fields = function(path) c("IND_ID", "Sys_PK", "DIM_GEO_CODE_M49",
      "DIM_GEO_CODE_TYPE", "DIM_TIME", "DIM_SEX", "PERCENT_N"),
    .xmart_geo = function() data.frame(GEO_CODE_M49 = "608", GEO_CODE_ISO_3 = "PHL"),
    .package = "DSIR", .env = env)
}

integrity_row <- function() {
  data.frame(Sys_PK = -1L, IND_ID = "I1", DIM_GEO_CODE_M49 = "608",
    DIM_GEO_CODE_TYPE = "COUNTRY", DIM_TIME = "2024", DIM_SEX = "TOTAL", PERCENT_N = 0)
}

test_that("xMart facts must match the internal ID, page key and original filters", {
  integrity_xmart()
  row <- integrity_row()
  testthat::local_mocked_bindings(
    .who_query = function(...) list("@odata.count" = nrow(row), value = row), .package = "DSIR")
  fetch <- function() gho_data("X", area = "PHL", backend = "xmart", clean = FALSE,
    year_from = 2023, year_to = 2024, dimensions = list(DIM_SEX = "TOTAL"))
  expect_equal(fetch()$NumericValue, 0)
  for (bad in list(transform(row, IND_ID = "I2"), transform(row, Sys_PK = NA_integer_),
    transform(row, Sys_PK = NULL), transform(row, Sys_PK = " "), transform(row, DIM_TIME = "2018"),
    transform(row, DIM_GEO_CODE_M49 = "704"), transform(row, DIM_GEO_CODE_TYPE = "REGION"),
    transform(row, DIM_SEX = "MALE"), transform(row, DIM_SEX = NULL))) {
    row <- bad
    expect_warning(x <- fetch(), "WHO")
    expect_equal(nrow(x), 0L)
    expect_false(dsir_metadata(x)$result$complete)
  }
})

test_that("xMart positional dimensions are checked before normalization", {
  integrity_xmart()
  row <- integrity_row()
  testthat::local_mocked_bindings(
    .who_query = function(...) list("@odata.count" = 1L, value = row), .package = "DSIR")
  fetch <- function() gho_data("X", backend = "xmart", clean = FALSE, dim1 = "SEX_BTSX")
  expect_equal(fetch()$NumericValue, 0)
  row$DIM_SEX <- "MALE"
  expect_warning(x <- fetch(), "WHO")
  expect_false(dsir_metadata(x)$result$complete)
})

test_that("a failed geography lookup cannot create a successful batch item", {
  integrity_xmart()
  testthat::local_mocked_bindings(
    .xmart_geo = function() NULL,
    .who_query = function(...) list("@odata.count" = 1L, value = integrity_row()),
    .package = "DSIR")
  expect_warning(batch <- gho_download("X", backend = "xmart"), "failed")
  expect_equal(batch$status$status, "failed")
  expect_equal(nrow(batch$data), 0L)
  expect_equal(batch$metadata$X$sources$query[[1L]]$unresolved_m49, "608")
})

test_that("legacy validates declared totals on observation downloads, even across pages", {
  row <- paste0('{"Id":1,"IndicatorCode":"X","TimeDim":2023,',
                '"SpatialDim":"PHL","SpatialDimType":"COUNTRY","Value":"Yes"}')
  next_link <- ',"@odata.nextLink":"https://ghoapi.azureedge.net/api/X?$skip=1"'
  page <- function(n, item = row, link = "") {
    who_response(paste0('{"@odata.count":', n, ',"value":[', item, ']', link, '}'))
  }
  fetch <- function() gho_data("X", area = "PHL", backend = "legacy", clean = FALSE)
  second <- sub('"Id":1', '"Id":2', row, fixed = TRUE)
  httr2::with_mocked_responses(list(page(2, link = next_link), page(2, second)), {
    x <- fetch()
    expect_equal(x$Value, c("Yes", "Yes"))
    expect_true(dsir_metadata(x)$result$complete)
    expect_match(attr(x, "who_provenance")$query_url, "$count=true", fixed = TRUE)
  })
  for (pages in list(list(page(2)), list(page(2, link = next_link), page(1, second)),
                     list(page(2, link = next_link), page(2)))) {
    httr2::with_mocked_responses(pages, {
      expect_warning(x <- fetch(), "legacy")
      expect_equal(nrow(x), 0L)
      expect_false(dsir_metadata(x)$result$complete)
    })
  }
})

test_that("legacy checks the identity, area, period and requested breakdown", {
  row <- paste0('{"Id":1,"IndicatorCode":"X","TimeDim":2023,"Dim1":"SEX_BTSX",',
                '"SpatialDim":"PHL","SpatialDimType":"COUNTRY","Value":"Yes"}')
  fetch <- function() gho_data("X", "country", "PHL", 2023, 2023, dim1 = "SEX_BTSX",
                               backend = "legacy", clean = FALSE)
  httr2::with_mocked_responses(who_page(paste0('{"value":[', row, ']}')), {
    x <- fetch()
    expect_equal(x$Value, "Yes")
    expect_identical(dsir_metadata(x)$sources$query[[1L]]$count_verified, FALSE)
  })
  for (term in c('"X"', '"PHL"', '"COUNTRY"', '2023', '"SEX_BTSX"')) {
    bad <- sub(term, if (term == "2023") "2022" else '"Y"', row, fixed = TRUE)
    httr2::with_mocked_responses(who_page(paste0('{"value":[', bad, ']}')), {
      expect_warning(x <- fetch(), "legacy")
      expect_equal(nrow(x), 0L)
      expect_false(dsir_metadata(x)$result$complete)
    })
  }
})
