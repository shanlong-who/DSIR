# Unit tests for gho_dimensions(). Uses httr2 mocked responses so the
# tests run offline (and on CRAN).

skip_if_not_installed("httptest2")

mock_json <- function(body, status = 200L) {
  list(httr2::response(
    status_code = status,
    headers     = list(`content-type` = "application/json"),
    body        = charToRaw(body)
  ))
}

# ── Input validation (runs without any HTTP call) ────────────────────

test_that("gho_dimensions validates the indicator argument", {
  withr::local_options(DSIR.who_backend = "legacy")
  expect_error(gho_dimensions(123),         "is.character")
  expect_error(gho_dimensions(c("A", "B")), "length")
  expect_error(gho_dimensions(""),          "nzchar")
})

test_that("gho_dimensions validates the dimension argument", {
  withr::local_options(DSIR.who_backend = "legacy")
  expect_error(gho_dimensions("X", dimension = 1L),
               "is.character")
  expect_error(gho_dimensions("X", dimension = c("a", "b")),
               "length")
})

# ── Behaviour under mocked GHO responses ─────────────────────────────

test_that("gho_dimensions returns sorted unique values of the requested column", {
  withr::local_options(DSIR.who_backend = "legacy")
  # Three rows; SpatialDimType has two distinct values plus an NA. The
  # NA must be dropped and the result must be sorted.
  body <- paste0(
    '{"value":[',
    '{"SpatialDimType":"REGION","Dim1":"BTSX"},',
    '{"SpatialDimType":"COUNTRY","Dim1":"MLE"},',
    '{"SpatialDimType":"COUNTRY","Dim1":null},',
    '{"SpatialDimType":null,"Dim1":"FMLE"}',
    ']}'
  )
  httr2::with_mocked_responses(mock_json(body), {
    out <- gho_dimensions("X")  # default dimension = SpatialDimType
    expect_type(out, "character")
    expect_equal(as.character(out), c("COUNTRY", "REGION"))
    expect_equal(dsir_metadata(out)$sources$record_count, 4)
    expect_equal(dsir_metadata(out)$current$length, 2L)
    printed <- capture.output(returned <- withVisible(print(out)))
    expect_identical(printed[1L], "GHO dimension SpatialDimType for X (legacy)")
    expect_match(paste(printed[-1L], collapse = " "), "COUNTRY.*REGION")
    expect_false(any(grepl("dsir_metadata|who_provenance", printed)))
    expect_identical(returned, list(value = out, visible = FALSE))
  })
})

test_that("gho_dimensions picks the requested dimension column", {
  withr::local_options(DSIR.who_backend = "legacy")
  body <- paste0(
    '{"value":[',
    '{"SpatialDimType":"COUNTRY","Dim1":"BTSX"},',
    '{"SpatialDimType":"COUNTRY","Dim1":"MLE"},',
    '{"SpatialDimType":"COUNTRY","Dim1":"FMLE"}',
    ']}'
  )
  httr2::with_mocked_responses(mock_json(body), {
    out <- gho_dimensions("X", dimension = "Dim1")
    expect_equal(as.character(out), c("BTSX", "FMLE", "MLE"))  # sorted
  })
})

test_that("gho_dimensions returns empty character when dimension column is missing", {
  withr::local_options(DSIR.who_backend = "legacy")
  # SpatialDimType absent from the response — function should return
  # character(0), not error.
  body <- '{"value":[{"Dim1":"BTSX"},{"Dim1":"MLE"}]}'
  httr2::with_mocked_responses(mock_json(body), {
    out <- gho_dimensions("X")  # default dimension = SpatialDimType
    expect_type(out, "character")
    expect_length(out, 0L)
    expect_output(print(out), "No dimension values returned", fixed = TRUE)
  })
})

test_that("gho_dimensions requests only the dimension column via $select", {
  withr::local_options(DSIR.who_backend = "legacy")
  # NEWS 0.8.0: gho_dimensions() no longer downloads the full
  # observation table; it sends $select=<dimension> so only one column
  # travels over the wire. Capture the outgoing URL to lock this in.
  captured <- character()
  mock_fn <- function(req) {
    captured[[length(captured) + 1L]] <<- req$url
    httr2::response(
      status_code = 200L,
      headers     = list(`content-type` = "application/json"),
      body        = charToRaw(
        '{"value":[{"Dim1":"SEX_BTSX"},{"Dim1":"SEX_MLE"}]}'
      )
    )
  }
  httr2::with_mocked_responses(mock_fn, {
    out <- gho_dimensions("X", dimension = "Dim1")
    expect_equal(as.character(out), c("SEX_BTSX", "SEX_MLE"))
  })
  expect_length(captured, 1L)
  expect_match(captured[1], "$select=Dim1", fixed = TRUE)
})

test_that("gho_dimensions returns empty character on HTTP failure", {
  withr::local_options(DSIR.who_backend = "legacy")
  httr2::with_mocked_responses(
    mock_json('{"error":"not found"}', status = 404L),
    {
      out <- suppressWarnings(gho_dimensions("MISSING"))
      expect_type(out, "character")
      expect_length(out, 0L)
    }
  )
})
