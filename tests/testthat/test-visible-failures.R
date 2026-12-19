test_that("failed GHO requests and valid empty results print differently", {
  httr2::with_mocked_responses(list(who_response('{}', 500L)), {
    expect_warning(failed <- gho_data("EXAMPLE", backend = "legacy"), "GHO request failed")
  })
  httr2::with_mocked_responses(who_page('{"value":[]}'), {
    expect_message(empty <- gho_data("EXAMPLE", backend = "legacy"), "No GHO observations")
  })
  expect_identical(nrow(failed), nrow(empty))
  expect_output(print(failed), "Retrieval: failed")
  expect_output(print(summary(failed)), "Retrieval: failed")
  expect_output(print(empty), "Retrieval: empty")
  expect_output(print(summary(empty)), "Retrieval: empty")
  expect_identical(summary(failed)$result$status, "failed")
  expect_warning(out <- bind_indicators(NULL, empty, failed), class = "dsir_bind_incomplete")
  states <- attr(out, "dsir_input_status")
  expect_identical(states$argument, c(2L, 3L))
  expect_identical(states$status, c("empty", "failed"))
  expect_identical(states$complete, c(TRUE, FALSE))
  expect_identical(states$rows, c(0L, 0L))
  expect_identical(nrow(out), 0L)
  expect_silent(valid <- bind_indicators(empty))
  expect_null(attr(valid, "dsir_input_status"))
})

test_that("release and retrieval problems remain visible on cleaned data", {
  for (status in c("invalid", "incomplete", "partial", "failed")) {
    input <- .dsi_record(.dsi_empty_clean(), "gho", "release", "fixture",
      query = list(indicator = "EXAMPLE", release_id = "test-2026"),
      status = status, complete = FALSE)
    x <- as_dsir_data(input)
    expect_output(print(x), paste("Retrieval:", status))
    expect_output(print(summary(x)), paste("Retrieval:", status))
    expect_output(print(x), "Release: test-2026")
    expect_output(print(summary(x)), "Release: test-2026")
    expect_output(print(dsir_metadata(x)), "Release  test-2026")
    expect_warning(out <- bind_indicators(input), class = "dsir_bind_incomplete")
    states <- attr(out, "dsir_input_status")
    expect_identical(states$status, status)
    expect_identical(states$release_id, "test-2026")
    expect_null(attr(out, "dsir_metadata"))
  }
})

test_that("binding retains available rows without attributing them to failed inputs", {
  supplied <- gho_clean(data.frame(IndicatorCode = "EXAMPLE", IndicatorName = "Example",
    SpatialDim = "PHL", TimeDim = 2023L, NumericValue = 10), output = "tibble")
  partial <- .dsi_record(supplied, "gho", "legacy", "fixture",
    query = list(indicator = "EXAMPLE"), status = "partial", complete = FALSE)
  failed <- .dsi_record(.dsi_empty_clean(), "gho", "xmart", "fixture",
    query = list(indicator = "OTHER"), status = "failed", complete = FALSE)
  plain <- tibble::as_tibble(as_dsir_data(supplied))
  expect_silent(bind_indicators(plain, supplied))
  expect_warning(out <- bind_indicators(first = partial, NULL, failed, plain),
    class = "dsir_bind_incomplete")
  expect_identical(out$value_num, c(10, 10))
  expect_null(attr(out, "dsir_metadata"))
  expect_null(attr(out, "who_provenance"))
  states <- attr(out, "dsir_input_status")
  expect_identical(states$argument, c(1L, 3L, 4L))
  expect_identical(states$indicator, c("EXAMPLE", "OTHER", NA_character_))
  expect_identical(states$status, c("partial", "failed", NA_character_))
  expect_identical(states$rows, c(1L, 0L, 1L))
})
