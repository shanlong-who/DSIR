publication_fixture <- function(state = TRUE, env = parent.frame()) {
  testthat::local_mocked_bindings(
    .xmart_gho_route = function(indicator) list(path = 'DATA_/RELAY_STATE',
      code = indicator, id = 'TEST_ID', name = 'Test indicator', unit = 'Percent'),
    .xmart_fields = function(path) c('Sys_PK', 'IND_ID', 'DIM_TIME',
      'DIM_GEO_CODE_M49', 'DIM_GEO_CODE_TYPE', 'PERCENT_N', 'Sys_CommitDateUtc',
      if (state) 'DIM_PUBLISH_STATE_CODE'),
    .xmart_geo = function() tibble::tibble(GEO_CODE_ISO_3 = c('PHL', 'HKG', 'ASM', 'JPN'),
      GEO_CODE_M49 = c('608', '344', '016', '392')),
    .package = 'DSIR', .env = env)
}

publication_response <- function(state = 'PUBLISHED') {
  who_response(paste0('{"@odata.count":1,"value":[{"Sys_PK":1,"IND_ID":"TEST_ID",',
    '"DIM_TIME":"2023","DIM_GEO_CODE_M49":"608","DIM_GEO_CODE_TYPE":"COUNTRY",',
    if (!is.null(state)) paste0('"DIM_PUBLISH_STATE_CODE":"', state, '",'),
    '"PERCENT_N":60,"Sys_CommitDateUtc":"2026-02-01T00:00:00Z"}]}'))
}

test_that('publication state applies to every GHO query on an eligible xMart table', {
  publication_fixture()
  urls <- character()
  httr2::with_mocked_responses(function(req) {
    urls <<- c(urls, utils::URLdecode(req$url))
    publication_response()
  }, {
    out <- gho_data('X', area = 'PHL', year_from = 2023, backend = 'xmart', clean = FALSE)
    expect_equal(out$NumericValue, 60)
    expect_equal(gho_count('X', backend = 'xmart'), 1L)
    expect_true(gho_has_data('X', backend = 'xmart'))
    expect_equal(gho_coverage('X', backend = 'xmart')$location, 'PHL')
    expect_equal(as.character(gho_dimensions('X', backend = 'xmart')), 'COUNTRY')
    expect_identical(gho_last_updated('X', backend = 'xmart')$status, 'ok')
  })
  expect_length(urls, 6L)
  expect_true(all(grepl("DIM_PUBLISH_STATE_CODE eq 'PUBLISHED'", urls, fixed = TRUE)))
  expect_match(urls[1], "DIM_TIME ge '2023'", fixed = TRUE)
  expect_match(urls[1], "DIM_GEO_CODE_M49 eq '608'", fixed = TRUE)
})

test_that('a missing or unexpected state invalidates the response before normalization', {
  publication_fixture()
  for (state in list(NULL, 'DRAFT', '')) {
    httr2::with_mocked_responses(function(req) publication_response(state), {
      expect_warning(out <- gho_data('X', backend = 'xmart', clean = FALSE), 'publication state')
      expect_equal(nrow(out), 0L)
      expect_identical(dsir_metadata(out)$result$status, 'invalid')
      expect_false(dsir_metadata(out)$result$complete)
    })
  }
  httr2::with_mocked_responses(function(req) publication_response('DRAFT'), {
    expect_warning(count <- gho_count('X', backend = 'xmart'), 'publication state')
    expect_warning(found <- gho_has_data('X', backend = 'xmart'), 'publication state')
    expect_true(is.na(count) && is.na(found))
    expect_warning(coverage <- gho_coverage('X', backend = 'xmart'), 'publication state')
    expect_equal(nrow(coverage), 0L)
    expect_false(dsir_metadata(coverage)$result$complete)
    expect_warning(values <- gho_dimensions('X', backend = 'xmart'), 'publication state')
    expect_length(values, 0L)
    expect_warning(stamp <- gho_last_updated('X', backend = 'xmart'), 'publication state')
    expect_false(identical(stamp$status, 'ok'))
  })
})

test_that('a table without a publication field retains its existing query contract', {
  publication_fixture(state = FALSE)
  httr2::with_mocked_responses(function(req) {
    expect_false(grepl('DIM_PUBLISH_STATE_CODE', req$url, fixed = TRUE))
    publication_response(NULL)
  }, expect_equal(nrow(gho_data('X', backend = 'xmart', clean = FALSE)), 1L))
  httr2::with_mocked_responses(function(req) publication_response('DRAFT'), {
    expect_warning(out <- gho_data('X', backend = 'xmart', clean = FALSE), 'publication state')
    expect_equal(nrow(out), 0L)
  })
})

test_that('incomplete country selections name missing areas without changing filters or retrying', {
  publication_fixture()
  urls <- character()
  httr2::with_mocked_responses(function(req) {
    urls <<- c(urls, utils::URLdecode(req$url))
    publication_response()
  }, {
    expect_warning(out <- gho_data('X', area = c('PHL', 'HKG'), backend = 'xmart',
                                   clean = FALSE), 'HKG', class = 'dsir_gho_area_warning')
    expect_identical(out$SpatialDim, 'PHL')
    expect_warning(coverage <- gho_coverage('X', area = c('PHL', '016'), backend = 'xmart'),
                   '016', class = 'dsir_gho_area_warning')
    expect_identical(coverage$location, 'PHL')
    expect_warning(gho_data('X', area = c('PHL', 'JPN'), backend = 'xmart'), 'JPN',
                   class = 'dsir_gho_area_warning')
  })
  expect_length(urls, 3L)
  expect_match(urls[1], "DIM_GEO_CODE_M49 in ('608','344')", fixed = TRUE)
  expect_match(urls[1], "DIM_GEO_CODE_TYPE in ('COUNTRY'", fixed = TRUE)
})

test_that('empty country selections distinguish geography risks from failed requests', {
  publication_fixture()
  httr2::with_mocked_responses(function(req) who_response('{"@odata.count":0,"value":[]}'), {
    expect_warning(gho_data('X', area = 'HKG', backend = 'xmart'), 'may exclude',
                   class = 'dsir_gho_area_warning')
    expect_warning(gho_count('X', area = 'ASM', backend = 'xmart'), 'ASM',
                   class = 'dsir_gho_area_warning')
    expect_warning(gho_has_data('X', area = '344', backend = 'xmart'), '344',
                   class = 'dsir_gho_area_warning')
    expect_no_warning(gho_data('X', area = 'PHL', year_from = 2099, backend = 'xmart'))
  })
  httr2::with_mocked_responses(function(req) who_response('{"value":[]}'), {
    expect_warning(gho_data('X', area = 'HKG', backend = 'xmart', clean = FALSE),
                   'lacks a valid row count')
  })
})
