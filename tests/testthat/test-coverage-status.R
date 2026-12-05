test_that("all coverage backends distinguish failure, verified emptiness and lost pages", {
  withr::local_options(DSIR.who_page_size = 1L)
  local_mocked_bindings(.ghe_filter = function(...) "filter",
                        .xmart_gho_context = function(...) list(path = "DATA_/TEST", filter = ""),
                        .xmart_geo_code = function(...) "PHL", .package = "DSIR")
  queries <- list(legacy = function() gho_coverage("X", backend = "legacy"),
                  xmart = function() gho_coverage("X", backend = "xmart"),
                  ghe = function() ghe_coverage(area = "PHL"),
                  sdg = function() sdg_coverage("3.8.2", area = "PHL"))
  first <- c(legacy = '{"value":[{"SpatialDim":"PHL","TimeDim":2020}],"@odata.nextLink":"https://ghoapi.azureedge.net/api/X?page=2"}',
             xmart = '{"@odata.count":2,"value":[{"Sys_PK":1,"DIM_GEO_CODE_M49":"608","DIM_TIME":2020}]}',
             ghe = '{"@odata.count":2,"value":[{"Sys_PK":1,"DIM_COUNTRY_CODE":"PHL","DIM_YEAR_CODE":2020}]}',
             sdg = '{"data":[{"geoAreaCode":"608","series":"X","timePeriodStart":2020}],"totalPages":2,"totalElements":2}')
  for (backend in names(queries)) {
    fetch <- queries[[backend]]
    empty <- if (backend == "sdg") '{"data":[],"totalPages":0,"totalElements":0}' else '{"value":[],"@odata.count":0}'
    for (status in c("empty", "failed", "incomplete")) {
      responses <- switch(status, empty = list(who_response(empty)),
        failed = list(who_response("invalid JSON")),
        incomplete = list(who_response(first[[backend]]), who_response("invalid JSON")))
      httr2::with_mocked_responses(responses, {
        if (status == "empty") out <- suppressMessages(fetch()) else expect_warning(out <- fetch())
      })
      result <- dsir_metadata(out)$result
      expect_s3_class(out, "dsir_coverage")
      expect_identical(result$status, status)
      expect_identical(result$complete, status == "empty")
      expect_identical(nrow(out), 0L)
      expect_identical(typeof(out$n_years), "integer")
      expect_match(capture.output(print(out))[1L],
                   switch(status, empty = "No matching", failed = "failed", incomplete = "incomplete"))
      if (status == "incomplete") {
        progress <- dsir_metadata(out)$sources$query[[1L]]
        expect_equal(progress$pages_received, 1L)
        expect_equal(progress$rows_received, 1L)
      }
    }
  }
})

test_that("coverage counts matching rows, distinct years and SDG series separately", {
  page <- '{"data":[{"geoAreaCode":"608","series":"A","timePeriodStart":2020,"value":null},
    {"geoAreaCode":"608","series":"A","timePeriodStart":2020,"value":0},
    {"geoAreaCode":"608","series":"A","timePeriodStart":2023,"value":2},
    {"geoAreaCode":"608","series":"B","timePeriodStart":null,"value":1}],"totalElements":4,"totalPages":1}'
  httr2::with_mocked_responses(list(who_response(page)), {
    out <- sdg_coverage("3.8.2", area = "PHL")
    expect_identical(out$n_obs, c(3L, 1L))
    expect_identical(out$n_years, c(2L, 0L))
    expect_identical(out$year_max, c(2023L, NA_integer_))
    expect_identical(dsir_metadata(out)$result$status, "success")
    expect_true(dsir_metadata(out)$result$complete)
    expect_equal(dsir_metadata(out)$sources$record_count, 4)
    expect_equal(dsir_metadata(out)$result$rows, 2)
  })
  unverified <- sub(',"totalElements":4', '', page, fixed = TRUE)
  httr2::with_mocked_responses(list(who_response(page)), {
    out <- sdg_coverage("3.8.2", year_from = 2024)
    expect_identical(nrow(out), 0L)
    expect_identical(dsir_metadata(out)$result$status, "empty")
    expect_true(dsir_metadata(out)$result$complete)
    expect_equal(dsir_metadata(out)$sources$record_count, 4)
  })
  httr2::with_mocked_responses(list(who_response(unverified)), {
    expect_warning(out <- sdg_coverage("3.8.2"), "completeness")
    expect_equal(nrow(out), 0L)
    expect_identical(dsir_metadata(out)$result$status, "incomplete")
  })
})
