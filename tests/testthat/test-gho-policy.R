test_that('dated provider preferences cover six indicators only within their reviewed scope', {
  withr::local_options(DSIR.who_base_url = NULL)
  testthat::local_mocked_bindings(.xmart_gho_route = function(...) stop('unexpected lookup'),
                                  .package = 'DSIR')
  references <- c(MDG_0000000020 = 'tuberculosis report 2026', MCV2 = 'WUENIC 2025',
                  WHS4_100 = 'WUENIC 2025', MDG_0000000001 = 'UN IGME',
                  MDG_0000000007 = 'UN IGME', WHOSIS_000003 = 'UN IGME')
  for (code in names(references)) {
    args <- list(indicator = code, spatial_type = 'COUNTRY')
    expect_message(choice <- .who_auto_select('data', args), 'prefers legacy')
    expect_true(choice$ready)
    expect_identical(choice$backend, 'legacy')
    expect_null(choice$fallback_reason)
    expect_identical(choice$policy_id, .gho_policy_id())
    expect_match(choice$policy_reason, references[[code]], fixed = TRUE)
    expect_identical(.gho_policy_reason(list(indicator = code, area = c('PHL', 'LAO'))),
                     choice$policy_reason)
    expect_null(.gho_policy_reason(list(indicator = code)))
  }
  for (code in c('PCV3', 'SDGHPVRECEIVED', 'X')) {
    expect_null(.gho_policy_reason(list(indicator = code, spatial_type = 'country')))
  }
  for (filter in list(list(spatial_type = 'region'), list(spatial_type = 'global'),
      list(area = c('PHL', '608')), list(area = 'ZZZ'), list(area = 'WPR'),
      list(dim1 = 'SEX_BTSX'), list(dim2 = 'AGE'), list(dim3 = 'LOCATION'),
      list(dimensions = list(DIM_SEX = 'TOTAL')))) {
    args <- utils::modifyList(list(indicator = 'MCV2', spatial_type = 'country'), filter)
    expect_null(.gho_policy_reason(args))
  }
  expect_error(.who_auto_select('data', list(indicator = 'MCV2', area = 'PHL',
    year_from = 2025, year_to = 2024)), 'ordered')
  withr::local_options(DSIR.who_base_url = 'https://example.org')
  expect_null(.gho_policy_reason(list(indicator = 'MCV2', area = 'PHL')))
})

test_that('country queries preserve filters, report the policy and use only one provider', {
  withr::local_options(DSIR.who_base_url = NULL, DSIR.who_backend = NULL)
  urls <- character()
  mock <- function(req) {
    urls <<- c(urls, utils::URLdecode(req$url))
    who_response(paste0('{"@odata.count":1,"value":[{"Id":1,"IndicatorCode":"MCV2",',
      '"IndicatorName":"Second dose","SpatialDim":"PHL","SpatialDimType":"COUNTRY",',
      '"TimeDim":2024,"TimeDimType":"YEAR","NumericValue":70}]}'))
  }
  httr2::with_mocked_responses(mock, {
    for (query in list(gho_data, gho_count, gho_has_data, gho_coverage)) {
      out <- suppressMessages(query('MCV2', 'country', 'PHL', 2023, 2024))
      meta <- dsir_metadata(out)
      expect_identical(meta$query$requested_backend, 'auto')
      expect_identical(meta$query$actual_backend, 'legacy')
      expect_identical(meta$query$policy_id, .gho_policy_id())
      expect_match(meta$query$policy_reason, 'WUENIC')
      expect_null(meta$query$fallback_reason)
      expect_null(meta$freshness)
    }
  })
  expect_length(urls, 4L)
  expect_true(all(startsWith(urls, 'https://ghoapi.azureedge.net/api/MCV2?')))
  expect_true(all(grepl("SpatialDim in ('PHL')", urls, fixed = TRUE)))
  expect_true(all(grepl('TimeDim ge 2023 and TimeDim le 2024', urls, fixed = TRUE)))
})

test_that('a preferred legacy failure never retries xMart and explicit choices bypass policy', {
  withr::local_options(DSIR.who_base_url = NULL, DSIR.who_backend = 'xmart')
  urls <- character()
  httr2::with_mocked_responses(function(req) {
    urls <<- c(urls, req$url)
    who_response('{}', status = 503L)
  }, {
    failed <- suppressMessages(suppressWarnings(gho_count('MCV2', 'country', backend = 'auto')))
    expect_true(is.na(failed))
    expect_identical(dsir_metadata(failed)$result$status, 'failed')
    expect_identical(dsir_metadata(failed)$query$actual_backend, 'legacy')
    expect_null(dsir_metadata(failed)$query$fallback_reason)
  })
  expect_length(urls, 1L)
  expect_true(startsWith(urls, 'https://ghoapi.azureedge.net/'))
  testthat::local_mocked_bindings(.who_auto_select = function(...) stop('unexpected auto'),
    .xmart_gho_count = function(...) 2L, .legacy_gho_count = function(...) 1L, .package = 'DSIR')
  expect_identical(gho_count('MCV2', 'country'), 2L)
  expect_identical(gho_count('MCV2', 'country', backend = 'legacy'), 1L)
  expect_identical(gho_count('MCV2', 'country', backend = 'xmart'), 2L)
})

test_that('automatic availability probes check publication state before authorising fallback', {
  route <- list(path = 'DATA_/RELAY_TEST', id = 'I1')
  testthat::local_mocked_bindings(.xmart_fields = function(path) c('IND_ID', 'DIM_PUBLISH_STATE_CODE'),
                                  .package = 'DSIR')
  url <- NULL
  httr2::with_mocked_responses(function(req) {
    url <<- utils::URLdecode(req$url)
    who_response('{"@odata.count":1,"value":[{"IND_ID":"I1","DIM_PUBLISH_STATE_CODE":"PUBLISHED"}]}')
  }, expect_true(.who_auto_available(route)))
  expect_match(url, "DIM_PUBLISH_STATE_CODE eq 'PUBLISHED'", fixed = TRUE)
  expect_match(url, '$select=IND_ID,DIM_PUBLISH_STATE_CODE', fixed = TRUE)
  for (row in c('{"IND_ID":"I1","DIM_PUBLISH_STATE_CODE":"DRAFT"}', '{"IND_ID":"I1"}')) {
    httr2::with_mocked_responses(who_page(paste0('{"@odata.count":1,"value":[', row, ']}')),
      expect_warning(expect_true(is.na(.who_auto_available(route))), 'no automatic fallback'))
  }
  httr2::with_mocked_responses(who_page('{"@odata.count":0,"value":[]}'),
    expect_false(.who_auto_available(route)))
  testthat::local_mocked_bindings(.xmart_fields = function(path) 'DIM_TIME',
    .who_query = function(...) stop('unexpected probe'), .package = 'DSIR')
  expect_warning(expect_true(is.na(.who_auto_available(route))), 'lacks IND_ID')
})
