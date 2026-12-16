checkpoint_fixture <- function(indicator, fallback = FALSE) {
  raw <- data.frame(IndicatorCode = indicator, IndicatorName = "Example",
    SpatialDim = "PHL", TimeDim = 2020L, Unit = "percent",
    Value = if (indicator == "STATUS") "Not applicable" else "0",
    NumericValue = if (indicator == "STATUS") NA_real_ else 0)
  if (indicator == "EMPTY") raw <- raw[0, ]
  raw <- .dsi_record(raw, "gho", "legacy", "fixture", kind = "observations",
    query = list(actual_backend = "legacy", indicator = indicator), complete = TRUE,
    retrieved_at = if (indicator == "A") "2026-01-01T00:00:00Z" else "2026-01-02T00:00:00Z")
  x <- gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)
  attr(x, "dsir_metadata")$delivery <- list(mode = if (fallback) "fallback" else "live")
  attr(x, "dsir_metadata")$refresh <- list(status = if (fallback) "failed" else "success")
  x
}

test_that("resuming checks inventory and restores committed items in order", {
  folder <- withr::local_tempdir()
  calls <- character()
  local_mocked_bindings(gho_data = function(indicator, ...) {
    calls <<- c(calls, indicator)
    if (indicator == "B" && sum(calls == "B") == 1L) stop("offline")
    checkpoint_fixture(indicator)
  })
  codes <- c("A", "EMPTY", "B", "STATUS")
  run <- function(area = c("PHL", "VNM"), resume = TRUE) {
    gho_download(codes, area = area, backend = "legacy", checkpoint = folder, resume = resume)
  }
  expect_warning(first <- run(resume = FALSE), "failed")
  expect_equal(first$status$status, c("success", "empty", "failed", "status_only"))
  expect_error(run(resume = FALSE), "empty checkpoint")
  expect_error(run("PHL"), "original")
  expect_error(gho_download(rev(codes), checkpoint = folder, resume = TRUE), "original")
  expect_error(gho_download(codes, resume = TRUE), "checkpoint")
  expect_identical(calls, codes)
  second <- run(c("VNM", "PHL"))
  expect_identical(calls, c(codes, "B"))
  expect_identical(second$checkpoint$id, first$checkpoint$id)
  expect_identical(second$checkpoint$saved_codes, codes)
  expect_true(second$checkpoint$durable)
  expect_identical(second$items$A, first$items$A)
  expect_identical(second$status$code, codes)
  expect_identical(second$data$id, c("A", "B", "STATUS"))
  expect_identical(second$retrieval_range, c("2026-01-01T00:00:00Z", "2026-01-02T00:00:00Z"))
  expect_identical(run()$items, second$items)
  expect_identical(calls, c(codes, "B"))
  bad <- file.path(folder, "item-000002.rds")
  broken <- readRDS(bad)
  broken$sha256 <- "damaged"
  saveRDS(broken, bad)
  expect_warning(third <- run(), "damaged")
  expect_identical(calls, c(codes, "B", "EMPTY"))
  expect_identical(third$status, second$status)
})

test_that("a second writer cannot start a download and a wrong item is rejected", {
  folder <- withr::local_tempdir()
  calls <- character()
  local_mocked_bindings(gho_data = function(indicator, ...) {
    calls <<- c(calls, indicator)
    checkpoint_fixture(indicator)
  })
  unlock <- .gho_checkpoint_lock(folder, FALSE)
  expect_error(gho_download("A", checkpoint = folder), "writer")
  unlock()
  expect_length(calls, 0)
  run <- function(resume) gho_download(c("A", "B"), checkpoint = folder, resume = resume)
  batch <- run(FALSE)
  file.copy(file.path(folder, "item-000001.rds"), file.path(folder, "item-000002.rds"), overwrite = TRUE)
  expect_warning(after <- run(TRUE), "mismatched")
  expect_identical(calls, c("A", "B", "B"))
  expect_identical(after$items$A, batch$items$A)
  expect_identical(after$items$B$id, "B")
  expect_identical(after$status, batch$status)
  path <- file.path(folder, "manifest.rds")
  saveRDS(list(), path)
  expect_error(run(TRUE), "checksum")
  expect_identical(calls, c("A", "B", "B"))
})

test_that("a completed item survives a crash before its manifest update", {
  folder <- withr::local_tempdir()
  calls <- character()
  write <- .gho_checkpoint_write
  local_mocked_bindings(gho_data = function(indicator, ...) {
    calls <<- c(calls, indicator)
    checkpoint_fixture(indicator)
  }, .gho_checkpoint_write = function(value, path) {
    if (basename(path) == "manifest.rds" && identical(value$state[2], "completed") &&
        identical(calls, c("A", "B")) && !file.exists(file.path(folder, "seen"))) {
      file.create(file.path(folder, "seen"))
      stop("disk full")
    }
    write(value, path)
  })
  run <- function(resume) gho_download(c("A", "B", "C"), checkpoint = folder, resume = resume)
  first <- suppressWarnings(run(FALSE))
  expect_identical(calls, c("A", "B"))
  expect_identical(first$data$id, calls)
  expect_false(first$checkpoint$durable)
  expect_identical(first$checkpoint$saved_codes, "A")
  expect_identical(first$status$progress, c("completed", "completed", "pending"))
  second <- run(TRUE)
  expect_identical(calls, c("A", "B", "C"))
  expect_identical(second$data$id, calls)
  expect_true(second$checkpoint$durable)
})

test_that("fallback and failed refresh remain visible and retryable", {
  folder <- withr::local_tempdir()
  calls <- character()
  local_mocked_bindings(gho_data = function(indicator, cache, on_failure, check_freshness, ...) {
    stopifnot(cache == "refresh", on_failure == "cache", check_freshness)
    calls <<- c(calls, indicator)
    checkpoint_fixture(indicator, fallback = length(calls) == 1L)
  })
  run <- function(resume) gho_download(c("A", "B"), backend = "legacy", cache = "refresh",
    on_failure = "cache", check_freshness = TRUE, checkpoint = folder, resume = resume)
  expect_warning(first <- run(FALSE), "fallback")
  expect_identical(first$status$delivery, c("fallback", "live"))
  expect_identical(first$status$refresh, c("failed", "success"))
  expect_identical(first$status$status, c("success", "success"))
  expect_false(.dsi_snapshot_batch_ready(first))
  retry <- gho_download(first)
  expect_identical(calls, c("A", "B", "A"))
  expect_null(retry$checkpoint)
  second <- run(TRUE)
  expect_identical(calls, c("A", "B", "A", "A"))
  expect_true(.dsi_snapshot_batch_ready(second))
})

test_that("invalid checkpoint settings stop before the first network request", {
  folder <- withr::local_tempdir()
  calls <- 0L
  local_mocked_bindings(gho_data = function(indicator, ...) {
    calls <<- calls + 1L
    stop("unexpected download")
  })
  expect_error(gho_download("A", cache = "only", backend = "auto", checkpoint = folder), "backend")
  expect_error(gho_download("A", checkpoint = folder, resume = TRUE), "manifest")
  expect_error(gho_download("A", cache = "prefer", cache_dir = folder, checkpoint = folder), "separate")
  expect_error(gho_download("A", checkpoint = folder, year_from = 2024, year_to = 2020), "range")
  expect_identical(calls, 0L)
  expect_false(file.exists(file.path(folder, "manifest.rds")))
})
