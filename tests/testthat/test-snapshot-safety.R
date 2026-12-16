test_that("incomplete GHO batches cannot replace an accepted batch", {
  path <- withr::local_tempfile(fileext = ".rds")
  accepted <- structure(list(
    status = tibble::tibble(code = c("A", "B"), status = c("success", "empty"),
      progress = "completed", delivery = "live", refresh = "success"),
    checkpoint = list(durable = TRUE),
    items = list(A = data.frame(value = 0), B = data.frame(value = numeric())),
    data = data.frame(value = 0)
  ), class = "gho_batch")
  snapshot(accepted, path)
  original <- tools::md5sum(path)
  for (fault in c("partial", "failed", "pending", "fallback", "refresh",
                  "checkpoint", "missing")) {
    batch <- accepted
    if (fault == "partial") batch$status$status[2] <- "failed"
    if (fault == "failed") batch$status$status[] <- "failed"
    if (fault == "pending") batch$status$progress[1] <- "pending"
    if (fault == "fallback") batch$status$delivery[1] <- "fallback"
    if (fault == "refresh") batch$status$refresh[1] <- "failed"
    if (fault == "checkpoint") batch$checkpoint$durable <- FALSE
    if (fault == "missing") batch$status <- batch$status[1, ]
    expect_warning(result <- snapshot(batch, path, refresh = TRUE), "not updated")
    expect_identical(result, batch)
    expect_identical(tools::md5sum(path), original)
  }
  other <- withr::local_tempfile(fileext = ".rds")
  expect_warning(snapshot(batch, other), "not updated")
  expect_false(file.exists(other))
})

test_that("a confirmed empty response supersedes earlier rows but failed refreshes do not", {
  path <- withr::local_tempfile(fileext = ".rds")
  full <- snapshot_test_data()
  snapshot(full, path)
  old <- .dsi_record(full, "gho", "legacy", "fixture", kind = "observations",
    query = list(indicator = "EXAMPLE"), complete = TRUE)
  attr(old, "dsir_metadata")$delivery <- list(mode = "fallback")
  attr(old, "dsir_metadata")$refresh <- list(status = "failed")
  expect_warning(snapshot(old, path, refresh = TRUE), "not updated")
  expect_error(data_snapshot(old, path, overwrite = TRUE), "failed refresh")
  expect_identical(readRDS(path), full)
  failed <- .dsi_record(full[0, ], "gho", "legacy", "fixture",
    kind = "observations", status = "failed", complete = FALSE)
  expect_warning(out <- snapshot(failed, path, refresh = TRUE), "not updated")
  expect_identical(out, failed)
  expect_identical(readRDS(path), full)
  empty <- .dsi_record(full[0, ], "gho", "legacy", "fixture",
    kind = "observations", status = "empty", complete = TRUE)
  expect_identical(snapshot(empty, path, refresh = TRUE), empty)
  expect_identical(snapshot(stop("offline"), path), empty)
})

test_that("requesting a legacy row count preserves the scope of historical snapshots", {
  frame <- snapshot_test_data()
  old <- data_snapshot(frame)
  attr(frame, "who_provenance")$query_url <- paste0(
    attr(frame, "who_provenance")$query_url, "&$count=true"
  )
  current <- data_snapshot(frame)
  expect_match(current$provenance$query_url, "$count=true", fixed = TRUE)
  expect_equal(compare_snapshots(old, current)$summary$n_unchanged, 4L)
})

test_that("GHO snapshots cross-check the recorded indicator on creation and readback", {
  frame <- .dsi_record(snapshot_test_data(), "gho", "legacy", "fixture",
    kind = "observations", query = list(indicator = "EXAMPLE"), complete = TRUE)
  valid <- data_snapshot(frame)
  attr(frame, "dsir_metadata")$query$indicator <- "OTHER"
  expect_error(data_snapshot(frame), "recorded query")
  expect_error(data_snapshot(frame, scope = snapshot_test_scope()), "recorded query")
  altered <- valid
  altered$data <- frame
  expect_error(compare_snapshots(valid, altered), "recorded query")
  frame <- snapshot_test_data()
  frame$IndicatorCode <- "OTHER"
  expect_error(data_snapshot(frame), "indicator")
})

test_that("cleaned snapshots carry delivery, validation and dated release checks", {
  frame <- .dsi_record(snapshot_test_data(), "gho", "legacy", "fixture",
    kind = "observations", query = list(indicator = "EXAMPLE"), complete = TRUE)
  x <- gho_clean(frame, keep_dimensions = TRUE, keep_metadata = TRUE)
  evidence <- list(freshness = list(status = "verified", checked_at = "2026-10-27T02:00:00Z"),
    delivery = list(mode = "cache"), refresh = list(status = "not_attempted"),
    validation = list(expected_rows = 4L))
  attr(x, "dsir_metadata")[names(evidence)] <- evidence
  path <- withr::local_tempfile(fileext = ".rds")
  data_snapshot(x, path)
  actual <- readRDS(path)
  expect_identical(dsir_metadata(actual$data)[names(evidence)], evidence)
  expect_equal(compare_snapshots(actual, path)$summary$n_unchanged, 4L)
})
