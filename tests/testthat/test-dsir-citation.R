citation_gho <- function(code = "EXAMPLE") {
  x <- snapshot_test_data()
  x$IndicatorCode <- code
  x$Unit <- "per 100 000"
  x <- .dsi_record(x, "gho", "legacy", paste0("https://ghoapi.azureedge.net/api/", code),
    kind = "observations", query = list(indicator = code, requested_backend = "auto",
      actual_backend = "legacy", area = "PHL", year_from = 2020, year_to = 2021,
      dimensions = list(SEX = c("SEX_MLE", "SEX_FMLE"))),
    retrieved_at = "2026-10-27T00:00:00Z", complete = TRUE)
  attr(x, "dsir_metadata")$delivery <- list(mode = "fallback", delivered_at = "2026-11-01")
  attr(x, "dsir_metadata")$freshness <- list(status = "mismatch", checked_at = "2026-10-27T02:00:00Z",
    reference = list(edition = "Reference 2026", url = "https://www.who.int/data/fixture"))
  x
}

test_that("source citations use the original acquisition across cleaning and snapshots", {
  raw <- citation_gho()
  tab <- dsir_citation(raw, "table")
  expect_identical(tab$status, "complete")
  expect_identical(tab$indicator, "EXAMPLE")
  expect_identical(tab$unit, "per 100 000")
  expect_identical(tab$backend, "legacy")
  expect_identical(tab$retrieved_at, "2026-10-27T00:00:00Z")
  expect_identical(tab$verification, "mismatch")
  expect_identical(tab$checked_at, "2026-10-27T02:00:00Z")
  expect_match(dsir_citation(raw), "failed refresh")
  expect_identical(tab$reference, "Reference 2026")
  expect_true(is.na(tab$release))
  expect_match(tab$scope, "SEX=SEX_MLE, SEX_FMLE")
  expect_match(dsir_citation(raw), "Original selection area=PHL")
  expect_false(grepl("2026-11-01", dsir_citation(raw)))
  path <- tempfile(fileext = ".rds")
  saved <- data_snapshot(raw, path)
  for (x in list(saved, path, gho_clean(raw), gho_clean(raw, output = "tibble"))) {
    expect_identical(dsir_citation(x), dsir_citation(raw))
  }
  x <- gho_clean(raw)[1L, ]
  expect_match(dsir_citation(x), "subset")
  expect_identical(dsir_citation(x, "table")$scope, tab$scope)
  x$indicator <- "New user label"
  expect_false(grepl("New user label", dsir_citation(x)))
  expect_match(dsir_citation(x), "derived")
})

test_that("private locations and secrets do not leak into citations", {
  x <- citation_gho()
  meta <- attr(x, "dsir_metadata")
  meta$sources$endpoint <- "https://ghoapi.azureedge.net/api/EXAMPLE?token=SECRET"
  meta$query$cache_dir <- "D:/SECRET"
  meta$query$dimensions$api_key <- "SECRET"
  meta$freshness$reference$url <- paste0("https://sdmx.data.unicef.org/ws/public/",
    "UNICEF,IMMUNISATION,1.0/.IM_MCV2+IM_DTP3.?token=SECRET")
  attr(x, "dsir_metadata") <- meta
  expect_match(dsir_citation(x, "table")$reference_url, "IM_MCV2+IM_DTP3", fixed = TRUE)
  meta$freshness$reference$url <- "https://user:SECRET@host.example/data"
  attr(x, "dsir_metadata") <- meta
  expect_false(any(grepl("SECRET", unlist(dsir_citation(x, "table")))))
  meta$sources$endpoint <- "file:///D:/SECRET"
  meta$sources$retrieved_at <- NA_character_
  attr(x, "dsir_metadata") <- meta
  tab <- dsir_citation(x, "table")
  expect_identical(tab$status, "incomplete")
  expect_match(tab$missing_fields, "retrieved_at")
  expect_match(tab$missing_fields, "endpoint")
  expect_false(grepl("SECRET", dsir_citation(x)))
  expect_error(dsir_citation("https://example.org/test.rds"), "local")
})

test_that("batch citations keep separate acquisition records and skip failures", {
  items <- list(A = citation_gho("A"), B = citation_gho("B"))
  batch <- structure(list(items = items, metadata = lapply(items, dsir_metadata),
    status = data.frame(code = c("A", "A", "B", "C"), status = c(rep("success", 3), "failed"))),
    class = "gho_batch")
  expect_warning(out <- dsir_citation(batch, "table"), "Omitting")
  expect_identical(out$indicator, c("A", "B"))
  expect_error(dsir_citation(bind_indicators(gho_clean(items$A), gho_clean(items$B))), "acquisition")
  attr(items$A, "dsir_metadata")$result$status <- "failed"
  expect_error(dsir_citation(items$A), "failed")
  expect_error(dsir_citation(gho_catalog), "acquisition")
})

test_that("SDG releases and GHE measures stay separate from API versions", {
  sdg <- .dsi_record(tibble::tibble(seriesDescription = "Survey", attributes = list(list(Units = "PCT"))),
    "sdg", "unsdg", "https://unstats.un.org/sdgs/UNSDGAPIV5/v1/sdg/Indicator/Data", "observations",
    query = list(indicator = "3.8.2", area = "PHL", series = "TEST"), api_version = "V5",
    source_release = "2026.Q1", retrieved_at = "2026-10-27T00:00:00Z", complete = TRUE)
  tab <- dsir_citation(sdg, "table")
  expect_identical(tab$release, "2026.Q1")
  expect_identical(tab$unit, "PCT")
  expect_match(tab$scope, "series=TEST")
  ghe <- .dsi_record(tibble::tibble(cause_name = "All causes", unit = "persons"),
    "ghe", "xmart", "https://xmart-api-public.who.int/DEX_CMS/GHE_FULL", "observations",
    query = list(cause = 0L, area = "PHL", year = 2023, measure = "deaths"),
    retrieved_at = "2026-10-27T00:00:00Z", complete = TRUE)
  tab <- dsir_citation(ghe, "table")
  expect_identical(tab$indicator, "0")
  expect_match(tab$scope, "measure=deaths")
  expect_identical(tab$status, "complete")
})
