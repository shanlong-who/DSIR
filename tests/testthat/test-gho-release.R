release_csv_response <- function(csv) {
  httr2::response(status_code = 200L, headers = list("content-type" = "text/csv"),
    body = charToRaw(csv))
}

release_vaccines <- function() {
  paste("REF_AREA,INDICATOR,VACCINE,AGE,UNIT_MULTIPLIER,UNIT_MEASURE,TIME_PERIOD,OBS_VALUE,OBS_STATUS,DATA_SOURCE",
    'PHL,IM_MCV2,MCV2,Y05,0,PCNT,2024,0,E,"WHO/UNICEF estimates of national immunization coverage, 2025 revision"',
    'PHL,IM_DTP3,DTP3,M12T23,0,PCNT,2024,87,E,"WHO/UNICEF estimates of national immunization coverage, 2025 revision"',
    sep = "\n")
}

test_that("release requests reject unsupported filters and edition combinations before HTTP", {
  f <- function(...) gho_data("MCV2", backend = "release", ...)
  expect_error(f(), "release")
  expect_error(f(release = "gtb-2026"), "wuenic")
  expect_error(f(release = "wuenic-latest", dim1 = "SEX_MLE"), "unstratified")
  expect_error(f(release = "wuenic-2025", spatial_type = "global"), "country")
  expect_error(f(release = "wuenic-2025", area = "608"), "ISO3")
  expect_error(f(release = "wuenic-2025", check_freshness = TRUE), "independently")
  expect_error(gho_data("MCV2", backend = "legacy", release = "wuenic-latest"), "release")
  expect_error(gho_data("WHOSIS_000003", backend = "release", release = "wuenic-2025"),
    "No programme")
  expect_error(gho_download("MCV2", backend = "release", release = "wuenic-latest",
    checkpoint = tempfile()), "fixed release")
})

test_that("fixed GTB uses its own file, verifies bytes and preserves missing values", {
  csv <- paste("iso3,year,e_inc_100k,e_inc_100k_lo,e_inc_100k_hi",
    "PHL,2024,63,40,90", "IND,2024,,,", sep = "\n")
  hash <- digest::digest(charToRaw(csv), algo = "sha256", serialize = FALSE)
  testthat::local_mocked_bindings(.gho_release_pins = c("gtb-2026" = hash), .package = "DSIR")
  f <- function(...) gho_data("MDG_0000000020", backend = "release", release = "gtb-2026", ...)
  httr2::with_mocked_responses(function(req) {
    expect_match(req$url, "gtbreport2026/main/gtb_database/estimates/", fixed = TRUE)
    release_csv_response(csv)
  }, {
    raw <- f(clean = FALSE)
    expect_identical(raw$Provider, rep("release", 2))
    expect_identical(raw$Low, c(40, NA_real_))
    expect_identical(raw$High, c(90, NA_real_))
    expect_identical(dsir_metadata(raw)$release$sha256, hash)
    expect_match(dsir_citation(data_snapshot(raw)), "gtb-2026")
    raw$ReleaseId[1] <- "gtb-2025"
    expect_error(data_snapshot(raw), "inconsistent programme release")
    expect_error(dsir_citation(raw), "inconsistent programme release")
    clean <- f(area = "IND")
    expect_equal(ncol(clean), 15L)
    expect_true(is.na(clean$value_num))
    expect_message(empty <- f(year_from = 2025), "No GHO observations")
    expect_identical(dsir_metadata(empty)$result$status, "empty")
  })
  httr2::with_mocked_responses(function(req) release_csv_response(sub("63", "64", csv)), {
    expect_warning(bad <- f(), "SHA-256", class = "dsir_release_warning")
    expect_identical(dsir_metadata(bad)$result$status, "failed")
    expect_false(dsir_metadata(bad)$result$complete)
  })
})

test_that("WUENIC batch uses one source file and isolates moving and fixed cache keys", {
  csv <- release_vaccines()
  hash <- digest::digest(charToRaw(csv), algo = "sha256", serialize = FALSE)
  testthat::local_mocked_bindings(.gho_release_pins = c("wuenic-2025" = hash), .package = "DSIR")
  cache <- tempfile()
  cp <- tempfile()
  requests <- 0L
  batch <- function(resume = FALSE) gho_download(c("MCV2", "WHS4_100"), area = "PHL",
    backend = "release", release = "wuenic-2025", cache = "prefer", cache_dir = cache,
    checkpoint = cp, resume = resume, progress = FALSE)
  httr2::with_mocked_responses(function(req) {
    requests <<- requests + 1L
    release_csv_response(csv)
  }, {
    b <- batch()
    expect_identical(b$status$status, rep("success", 2))
    expect_identical(b$status$release, rep("wuenic-2025", 2))
    expect_identical(b$data$value_num, c(0, 87))
    expect_identical(b$data$measure_field, c("IM_MCV2", "IM_DTP3"))
    expect_identical(b$data$release_id, rep("wuenic-2025", 2))
    expect_true(is.na(b$metadata$MCV2$validation$count_verified))
    expect_equal(b$metadata$MCV2$sources$record_count, 2)
    mixed <- b$records
    mixed$MCV2$metadata$release$sha256 <- strrep("a", 64)
    expect_warning(.gho_batch_result(mixed, b$selection, NULL), "Different source files")
    expect_identical(batch(TRUE)$data, b$data)
    fetch <- function(id, mode) gho_data("MCV2", area = "PHL", backend = "release",
      release = id, cache = mode, cache_dir = cache)
    hit <- fetch("wuenic-2025", "only")
    expect_identical(dsir_metadata(hit)$delivery$mode, "offline")
    expect_warning(miss <- fetch("wuenic-latest", "only"), "No usable offline")
    expect_false(dsir_metadata(miss)$result$complete)
    expect_identical(requests, 1L)
    latest <- fetch("wuenic-latest", "prefer")
    expect_identical(dsir_metadata(latest)$query$release_id, "wuenic-2025")
    expect_identical(dsir_metadata(latest)$query$release, "wuenic-latest")
    expect_identical(requests, 2L)
  })
})

test_that("duplicate keys, invalid estimates and changed editions cannot enter the cache", {
  csv <- release_vaccines()
  duplicate <- paste(csv, strsplit(csv, "\n")[[1]][2], sep = "\n")
  cache <- tempfile()
  for (bad in list(duplicate, sub(",0,E,", ",101,E,", csv))) {
    httr2::with_mocked_responses(function(req) release_csv_response(bad), {
      expect_warning(x <- gho_data("MCV2", backend = "release", release = "wuenic-latest",
        cache = "prefer", cache_dir = cache), class = "dsir_release_warning")
      expect_false(dsir_metadata(x)$result$complete)
    })
  }
  httr2::with_mocked_responses(function(req) release_csv_response(gsub("2025", "2026", csv)), {
    expect_warning(x <- gho_data("MCV2", backend = "release", release = "wuenic-2025",
      cache = "refresh", cache_dir = cache), "edition")
    expect_false(dsir_metadata(x)$result$complete)
  })
  expect_false(dir.exists(cache))
})
