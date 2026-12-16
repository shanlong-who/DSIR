wuenic_fixture <- function() {
  paste(
    "REF_AREA,INDICATOR,VACCINE,AGE,UNIT_MULTIPLIER,UNIT_MEASURE,TIME_PERIOD,OBS_VALUE,OBS_STATUS,DATA_SOURCE",
    'PHL,IM_MCV2,MCV2,Y02,0,PCNT,2024,34,E,"WHO/UNICEF estimates of national immunization coverage, 2025 revision"',
    'PHL,IM_DTP3,DTP3,M12T23,0,PCNT,2024,56,E,"WHO/UNICEF estimates of national immunization coverage, 2025 revision"',
    'UNICEF_WHOLE,IM_MCV2,MCV2,Y02,0,PCNT,2024,99,E,"WHO/UNICEF estimates of national immunization coverage, 2025 revision"',
    sep = "\n"
  )
}

wuenic_response <- function(csv) {
  httr2::response(status_code = 200L, headers = list("content-type" = "text/csv"),
    body = charToRaw(csv))
}

wuenic_rows <- function(id = "MCV2", value = 34, year = 2024L) {
  raw <- tibble::tibble(IndicatorCode = id, SpatialDim = "PHL", TimeDim = year,
    SpatialDimType = "COUNTRY", TimeDimType = "YEAR", NumericValue = value,
    Low = NA_real_, High = NA_real_, MeasureField = "RATE_PER_100_N")
  .dsi_record(raw, "gho", "xmart", "fixture", "observations",
    list(actual_backend = "xmart", indicator = id, area = "PHL",
         year_from = 2024, year_to = 2024), complete = TRUE)
}

test_that("WUENIC maps GHO dose codes and reuses one reference within a batch", {
  urls <- character()
  mock <- function(req) {
    urls <<- c(urls, req$url)
    wuenic_response(wuenic_fixture())
  }
  check <- function(...) {
    x <- .dsi_gho_check_freshness(wuenic_rows(...))
    dsir_metadata(x)$freshness
  }
  batch <- function() {
    cleanup <- .dsi_gho_batch_references()
    on.exit(cleanup(), add = TRUE)
    expect_message(mcv <- check(), "xmart matches")
    expect_message(dtp <- check("WHS4_100", 56), "xmart matches")
    expect_identical(mcv$status, "verified")
    expect_identical(dtp$status, "verified")
    expect_identical(mcv$reference$series, "IM_MCV2")
    expect_identical(dtp$reference$series, "IM_DTP3")
    expect_identical(mcv$reference$sha256, dtp$reference$sha256)
    expect_identical(mcv$reference$sha256,
      digest::digest(charToRaw(wuenic_fixture()), algo = "sha256", serialize = FALSE))
    expect_warning(diff <- check(value = 22), "1 changed")
    expect_identical(diff$status, "mismatch")
    expect_true(diff$changed$estimate_changed)
    expect_false("low_changed" %in% names(diff$changed))
    expect_length(urls, 1L)
    expect_match(urls[1], "sdmx.data.unicef.org", fixed = TRUE)
  }
  httr2::with_mocked_responses(mock, {
    batch()
    expect_message(check(), "xmart matches")
    expect_length(urls, 2L)
  })
})

test_that("WUENIC rejects non-estimates, different units, doses, ages and mixed editions", {
  csv <- wuenic_fixture()
  for (body in list(
    "REF_AREA,INDICATOR\nPHL,IM_MCV2",
    sub(",E,", ",A,", csv), sub(",PCNT,", ",NUMBER,", csv),
    sub(",0,", ",2,", csv), sub(",MCV2,", ",MCV1,", csv),
    sub("M12T23", "Y10", csv), sub("2025 revision", "2024 revision", csv),
    sub(",34,", ",104,", csv), sub("WHO/UNICEF estimates", "Official reports", csv),
    paste(csv, strsplit(csv, "\n")[[1]][2], sep = "\n")
  )) {
    httr2::with_mocked_responses(list(wuenic_response(body)), {
      expect_warning(x <- .dsi_gho_check_freshness(wuenic_rows()),
        class = "dsir_gho_freshness_warning")
      expect_identical(dsir_metadata(x)$freshness$status, "unverified")
      expect_identical(x$NumericValue, 34)
    })
  }
})

test_that("WUENIC does not treat gaps as zero or accept a non-percentage measure", {
  raw <- wuenic_rows(value = 0)
  attr(raw, "dsir_metadata")$query$year_from <- 2023L
  httr2::with_mocked_responses(list(wuenic_response(wuenic_fixture())), {
    expect_warning(x <- .dsi_gho_check_freshness(raw), "full requested year range")
    expect_identical(dsir_metadata(x)$freshness$status, "unverified")
    expect_equal(x$NumericValue, 0)
  })
  raw <- wuenic_rows()
  raw$MeasureField <- "COUNT_N"
  httr2::with_mocked_responses(list(wuenic_response(wuenic_fixture())), {
    expect_warning(x <- .dsi_gho_check_freshness(raw), "percentage measure")
    expect_identical(dsir_metadata(x)$freshness$status, "unverified")
  })
})
