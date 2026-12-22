test_that("year precedes year_from and invalid requests stop before retrieval", {
  calls <- list(gho_data, gho_info, gho_has_data, gho_count, gho_coverage, gho_download,
                sdg_data, sdg_coverage)
  for (fun in calls) {
    keys <- names(formals(fun))
    expect_identical(match("year", keys) + 1L, match("year_from", keys))
    expect_null(formals(fun)$year)
    expect_error(fun("X", year = 2024, year_from = 2024), "either")
    expect_error(fun("X", year = 2024, year_to = 2024), "either")
    for (bad in list("latest", "2024", TRUE, NA_integer_, numeric(), 2020.25,
                     c(2000, NA), Inf, NaN, matrix(2000), list(2020))) {
      expect_error(fun("X", year = bad), "integer years")
    }
  }
})

test_that("equivalent year sets share bounds and gaps remain explicit", {
  args <- list(indicator = "EXAMPLE", year_from = NULL, year_to = NULL)
  expect_identical(.gho_year_args(args, NULL), args)
  one <- .gho_year_args(args, c(2024, 2024))
  expect_identical(one, list(indicator = "EXAMPLE", year_from = 2024L, year_to = 2024L))
  span <- .gho_year_args(args, c(2024, 2022, 2023, 2022))
  expect_identical(span, .gho_year_args(args, 2022:2024))
  expect_identical(span, list(indicator = "EXAMPLE", year_from = 2022L, year_to = 2024L))
  sparse <- .gho_year_args(args, c(last = 2024, first = 2022, other = 2024))
  expect_identical(sparse, c(args, list(year = c(2022L, 2024L))))
  expect_false(identical(sparse, span))
})

test_that("directory coverage and generated downloads reuse the same exact years", {
  seen <- list()
  local_mocked_bindings(gho_indicators = function(search, backend) {
    table <- tibble::tibble(IndicatorCode = "X", IndicatorName = "Test", backend = "legacy")
    .dsi_record(table, "gho", c("xmart", "legacy"), "fixture", complete = TRUE)
  }, gho_coverage = function(...) {
    seen <<- list(...)
    .dsi_record(tibble::tibble(location = "PHL", year_min = 2015L, year_max = 2024L),
                "gho", "legacy", "fixture", complete = TRUE)
  })
  out <- gho_info("X", year = c(2024, 2015))
  expect_identical(seen[["year"]], c(2015L, 2024L))
  expect_identical(dsir_metadata(out)$query[["year"]], seen[["year"]])
  call <- str2lang(out$download[2L])
  expect_identical(call[[1L]], as.name("gho_data"))
  expect_identical(eval(call[["year"]]), seen[["year"]])
  expect_identical(out$latest_year[2L], 2024L)
  gho_info("X", year = 2023)
  expect_identical(seen$year_from, 2023L)
  expect_identical(seen$year_to, 2023L)
  expect_null(seen[["year"]])
})

test_that("positional bounds are unchanged and exact years use the same query", {
  local_mocked_bindings(.who_gho = function(operation, ..., backend = NULL) list(...))
  for (fun in list(gho_count, gho_has_data, gho_coverage)) {
    old <- fun("X", "country", "PHL", 2019L, 2021L, "SEX_BTSX")
    new <- fun("X", "country", "PHL", dim1 = "SEX_BTSX", year = 2019:2021)
    expect_identical(old, new)
    expect_identical(fun("X", year = c(2019, 2021))[["year"]], c(2019L, 2021L))
  }
  old <- gho_data("X", "country", "PHL", 2024L, 2024L, clean = FALSE)
  expect_identical(old, gho_data("X", "country", "PHL", year = 2024, clean = FALSE))
  forward <- function(...) gho_count(...)
  since <- forward("X", "country", "PHL", 2020L)
  expect_null(since$year_to)
  expect_identical(since$year_from, 2020L)
  expect_identical(forward("X", year = 2020L)$year_to, 2020L)
  expect_identical(do.call(gho_count, list("X", "country", "PHL", 2020L)), since)
  expected <- gho_count("X", area = "PHL", year_from = 2020L)
  expect_identical(gho_count("X", , "PHL", 2020L), expected)
  expect_identical(forward("X", , "PHL", 2020L), expected)
  expect_identical(gho_count("X", , "PHL", , 2020L),
                   gho_count("X", area = "PHL", year_to = 2020L))
  expect_identical(gho_data("X", , "PHL", 2020L, clean = FALSE),
                   gho_data("X", area = "PHL", year_from = 2020L, clean = FALSE))
  expect_error(gho_count("X", years = 2020), "Unused")
})
