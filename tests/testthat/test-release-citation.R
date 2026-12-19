release_citation_data <- function(year = 2025L, value = 75, latest = TRUE, tb = FALSE) {
  programme <- if (tb) "gtb" else "wuenic"
  id <- paste0(programme, "-", year)
  code <- if (tb) "MDG_0000000020" else "MCV2"
  dataset <- if (tb) paste0("TB_burden_estimates_countries_", year, "-08-25.csv") else
    "UNICEF IMMUNISATION 1.0"
  url <- if (tb) {
    paste0("https://raw.githubusercontent.com/GTB-TME/gtbreport", year,
      "/main/gtb_database/estimates/", dataset)
  } else {
    paste0("https://sdmx.data.unicef.org/ws/public/sdmxapi/rest/data/",
      "UNICEF,IMMUNISATION,1.0/.IM_MCV2+IM_DTP3.?format=csv")
  }
  x <- tibble::tibble(IndicatorCode = code, IndicatorName = if (tb) "TB incidence" else "MCV2",
    SpatialDim = "PHL", SpatialDimType = "COUNTRY", TimeDim = 2023L, TimeDimType = "YEAR",
    Provider = "release", NumericValue = value, Value = as.character(value),
    Unit = if (tb) "per 100 000" else "%", Low = NA_real_, High = NA_real_)
  query <- list(indicator = code, actual_backend = "release", area = "PHL", year_from = 2023L,
    release = if (latest) paste0(programme, "-latest") else id, release_id = id)
  x <- .dsi_record(x, "gho", "release", url, "observations", query,
    retrieved_at = "2026-10-27T00:00:00Z", source_release = id, complete = TRUE)
  attr(x, "dsir_metadata")$release <- list(release_id = id, programme = programme,
    series = if (tb) "e_inc_100k" else "IM_MCV2", dataset = dataset,
    edition = if (tb) paste("WHO Global tuberculosis report", year) else
      paste("WHO/UNICEF estimates of national immunization coverage,", year, "revision"),
    url = url, sha256 = if (latest) digest::digest(x, algo = "sha256") else .gho_release_pins[[id]])
  x
}

test_that("release citations retain the acquired edition through cleaning and snapshots", {
  raw <- release_citation_data()
  release <- dsir_metadata(raw)$release
  clean <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  path <- tempfile(fileext = ".rds")
  saved <- data_snapshot(clean, path)
  expect_identical(saved$provenance$acquisition$release, release)
  for (x in list(raw, clean, gho_clean(raw, output = "tibble"), saved, path)) {
    tab <- dsir_citation(x, "table")
    expect_identical(tab$release, "wuenic-2025")
    expect_identical(tab$endpoint, release$url)
    expect_identical(tab$status, "complete")
    expect_match(dsir_citation(x), "2025 revision")
    expect_false(grepl("latest", dsir_citation(x)))
  }
})

test_that("snapshot comparisons keep programme identity while allowing file and edition changes", {
  old <- data_snapshot(release_citation_data(2025L, tb = TRUE))
  new <- data_snapshot(release_citation_data(2026L, value = 74, latest = FALSE, tb = TRUE))
  expect_match(dsir_citation(new), "raw.githubusercontent.com/GTB-TME/gtbreport2026", fixed = TRUE)
  changes <- compare_snapshots(old, new)
  expect_identical(changes$summary$old_release, "gtb-2025")
  expect_identical(changes$summary$new_release, "gtb-2026")
  expect_equal(changes$summary$n_value_modified, 1)
  other <- data_snapshot(release_citation_data())
  expect_error(compare_snapshots(new, other), "Incompatible")
  new$origin$series <- "other"
  expect_error(compare_snapshots(old, new), "release provenance")
})

test_that("declared scope cannot override conflicting release records", {
  x <- release_citation_data()
  attr(x, "dsir_metadata")$query$release <- "wuenic-2024"
  expect_error(dsir_citation(x), "release record")
  expect_error(data_snapshot(x, scope = list(area = "PHL")), "release record")
  x <- release_citation_data(latest = FALSE)
  attr(x, "dsir_metadata")$release$sha256 <- strrep("0", 64)
  expect_error(dsir_citation(x), "release record")
  x <- release_citation_data()
  attr(x, "dsir_metadata")$release$series <- "IM_DTP3"
  expect_error(dsir_citation(x), "release record")
  attr(x, "dsir_metadata") <- NULL
  expect_error(data_snapshot(x, scope = list(area = "PHL")), "release record")
})

test_that("Basic authentication prefilter preserves mixed-case and whitespace matches", {
  labels <- c(rep("Population using basic sanitation", 5), "Coverage")
  expect_false(.dsi_snapshot_basic_auth(labels))
  expect_true(.dsi_snapshot_basic_auth(c(labels, "Header\tbAsIC\tdTpw")))
})
