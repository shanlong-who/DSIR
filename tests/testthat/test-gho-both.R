test_that("dual discovery matches codes and either name and retains provider rows", {
  snapshot <- DSIR::gho_catalog
  directory <- function(backend, search) {
    catalog <- snapshot[snapshot$backend == backend &
      snapshot$IndicatorCode %in% c("SDGSUICIDE", "MH_6"), 1:3]
    catalog <- .who_search(.dsi_data_plain(catalog), "IndicatorName", search)
    .dsi_record(catalog, "gho", backend, "fixture", complete = TRUE)
  }
  local_mocked_bindings(
    .xmart_gho_indicators = function(search) directory("xmart", search),
    .legacy_gho_indicators = function(search) directory("legacy", search))
  withr::local_options(DSIR.who_backend = "legacy")
  both <- gho_indicators("SDGSUICIDE", backend = "both")
  expect_named(both, c("IndicatorCode", "IndicatorName", "Language", "backend"))
  expect_identical(both$backend, c("xmart", "legacy"))
  expect_identical(both$IndicatorCode, rep("SDGSUICIDE", 2))
  expect_match(both$IndicatorName[1], "Suicide mortality")
  expect_match(both$IndicatorName[2], "Crude suicide")
  for (query in list("crude suicide", c("suicide", "mortality rate"))) {
    expect_identical(gho_indicators(query, "both")$IndicatorName, both$IndicatorName)
  }
  expect_equal(gho_indicators("MH_6", "both")$backend, "legacy")
  expect_equal(gho_indicators(NULL, "both")$IndicatorCode, c("MH_6", rep("SDGSUICIDE", 2)))
  for (query in list(".*", "MH_", c("crude", "mortality"))) {
    empty <- gho_indicators(query, "both")
    expect_identical(names(empty), names(both))
    expect_identical(dsir_metadata(empty)$result$status, "empty")
  }
  expect_identical(dsir_metadata(both)$sources$backend, both$backend)
  expect_identical(getOption("DSIR.who_backend"), "legacy")
  for (backend in list(NULL, "auto", "xmart", "legacy")) {
    legacy <- is.null(backend) || backend == "legacy"
    old <- gho_indicators("suicide", backend)
    expect_named(old, c("IndicatorCode", "IndicatorName", "Language"))
    expect_identical(old$IndicatorName, both$IndicatorName[if (legacy) 2 else 1])
    expect_equal(nrow(gho_indicators("SDGSUICIDE", backend)), 0L)
  }
  expect_error(gho_data("MH_6", backend = "both"), "backend")
  withr::local_options(DSIR.who_backend = "both")
  expect_error(gho_indicators(), "DSIR.who_backend", fixed = TRUE)
})

test_that("a directory outage keeps partial results and the legacy snapshot date", {
  local_mocked_bindings(.xmart_catalog = function() NULL, .gho_get = function(...) NULL)
  warnings <- character()
  result <- withCallingHandlers(gho_indicators("MH_6", "both"), warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  expect_true(any(grepl("Could not search the xmart", warnings, fixed = TRUE)))
  expect_true(any(grepl("bundled legacy GHO.*[0-9]{4}-[0-9]{2}-[0-9]{2}", warnings)))
  expect_identical(result$backend, "legacy")
  meta <- dsir_metadata(result)
  expect_identical(meta$result$status, "partial")
  expect_false(meta$result$complete)
  expect_identical(meta$sources$retrieval_status, c("not_retrieved", "bundled_snapshot"))
  expect_false(is.na(meta$sources$retrieved_at[2]))
  empty <- suppressWarnings(gho_indicators("unknown-test-code", "both"))
  expect_equal(nrow(empty), 0L)
  expect_identical(dsir_metadata(empty)$result$status, "partial")
})
