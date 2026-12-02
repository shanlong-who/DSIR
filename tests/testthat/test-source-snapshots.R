snapshot_source_sdg <- function() {
  tibble::tibble(indicator = rep(list("3.6.1"), 3L), series = "SH_STA_TRAF",
    geoAreaCode = "608", timePeriodStart = c(2020, 2020, 2021),
    value = c("0", "5", "11"), lowerBound = c(NA_real_, 4, 10),
    dimensions = data.frame(Sex = c("FEMALE", "MALE", "FEMALE"), Age = "ALLAGE"),
    attributes = data.frame(Units = "PER_100000_POP"))
}

snapshot_source_ghe <- function() {
  tibble::tibble(iso3 = "PHL", year = c(2020L, 2020L, 2021L),
    sex = c("FEMALE", "MALE", "FEMALE"), age = "TOTAL", cause_code = "0",
    measure = "deaths", unit = "deaths", value = c(10, 20, 11), low = c(8, 17, 9))
}

snapshot_source_record <- function(x, source, backend, query, ...) {
  .dsi_record(x, source, backend, "https://example.org/data", kind = "observations",
    query = query, retrieved_at = "2026-12-02T10:00:00Z", complete = TRUE, ...)
}

test_that("SDG snapshots preserve packed data and compare values by named stratum", {
  query <- list(indicator = "3.6.1", area = "PHL", area_codes = "608", page_size = 10L,
    local_filters = c("year", "series", "dimensions"))
  old_data <- snapshot_source_sdg()
  old <- data_snapshot(snapshot_source_record(old_data, "sdg", "unsdg", query))
  expect_identical(old$layout, "sdg_raw")
  expect_identical(old$data$dimensions, old_data$dimensions)
  expect_identical(old$retrieved_at, "2026-12-02T10:00:00Z")
  expect_true(all(c("series", "dim_age", "dim_sex", "attr_units") %in% old$key))
  new_data <- old_data[c(3L, 1L, 3L), ]
  new_data$timePeriodStart[3L] <- 2022
  new_data$value[2L] <- "0.125"
  new_data$dimensions <- new_data$dimensions[c("Age", "Sex")]
  query$page_size <- 100L
  new <- data_snapshot(snapshot_source_record(new_data, "sdg", "unsdg", query))
  result <- compare_snapshots(old, new)
  expect_equal(result$summary$n_added, 1L)
  expect_equal(result$summary$n_removed, 1L)
  expect_equal(result$summary$n_modified, 1L)
  expect_equal(result$modified$absolute_change, 0.125)
  expect_equal(result$modified$changed_fields[[1L]], c("value", "value_num"))
  expect_identical(result$removed$dimensions$Sex, "MALE")
  expect_identical(result$modified$new$dimensions$Sex, "FEMALE")
  expect_equal(nrow(result$unchanged), 1L)
  new_data$attributes$Units <- "COUNT"
  other_unit <- data_snapshot(snapshot_source_record(new_data, "sdg", "unsdg", query))
  expect_error(compare_snapshots(old, other_unit), "context changed")
})

test_that("GHE snapshots retain cause, measure and population coordinates", {
  query <- list(area = "PHL", age = "TOTAL", cause = 0, measure = "deaths")
  frame <- snapshot_source_ghe()
  old <- data_snapshot(snapshot_source_record(frame, "ghe", "xmart", query))
  frame <- frame[c(1L, 3L, 3L), ]
  frame$year[3L] <- 2022
  frame$value[1L] <- 11
  raw <- snapshot_source_record(frame, "ghe", "xmart", query)
  path <- withr::local_tempfile(fileext = ".rds")
  data_snapshot(raw, file = path)
  result <- compare_snapshots(old, path)
  expect_identical(result$summary$indicator, "0")
  expect_equal(result$summary$n_added, 1L)
  expect_equal(result$summary$n_removed, 1L)
  expect_equal(result$summary$n_modified, 1L)
  expect_equal(result$modified$new_value, 11)
  expect_error(data_snapshot(raw[1L, ]), "scope cannot be verified")
  attr(raw, "dsir_metadata")$result$complete <- FALSE
  expect_error(data_snapshot(raw, scope = query), "incomplete")
  duplicate <- frame[c(1L, 1L), ]
  expect_error(data_snapshot(duplicate, scope = query), "Duplicate observation key")
  sdg <- data_snapshot(snapshot_source_sdg(), scope = list(indicator = "3.6.1"))
  expect_error(compare_snapshots(old, sdg), "source.*differs")
})
