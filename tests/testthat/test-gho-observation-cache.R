cache_page <- function() {
  who_response(paste0('{"@odata.count":1,"value":[{"Id":1,"IndicatorCode":"MCV2",',
    '"SpatialDim":"PHL","SpatialDimType":"COUNTRY","TimeDim":2024,',
    '"TimeDimType":"YEAR","Value":"0","NumericValue":0}]}'))
}

cache_query <- function(path, mode = "prefer", area = c("PHL", "LAO"), backend = "legacy", ...) {
  gho_data("MCV2", spatial_type = "country", area = area, backend = backend,
           cache = mode, cache_dir = path, ...)
}

test_that("a raw acquisition supports offline cleaning and distinct scope checks", {
  path <- withr::local_tempdir()
  requests <- 0L
  mock <- function(req) {
    requests <<- requests + 1L
    cache_page()
  }
  httr2::with_mocked_responses(mock, {
    raw <- cache_query(path, clean = FALSE)
    meta <- dsir_metadata(raw)
    expect_true(meta$delivery$persisted)
    expect_true(meta$validation$count_verified)
    expect_identical(meta$refresh$status, "success")
    expect_false(meta$sources$cache_hit)
    hit <- cache_query(path, area = c("LAO", "PHL", "LAO"))
    expect_identical(dsir_metadata(hit)$delivery$mode, "cache")
    expect_equal(ncol(hit), 15)
    full <- cache_query(path, "only", keep_dimensions = TRUE, keep_metadata = TRUE)
    expect_true(ncol(full) > 15)
    expect_false(is.na(full$indicator))
    expect_equal(full$value_num, 0)
    expect_identical(dsir_metadata(full)$delivery$mode, "offline")
    expect_true(dsir_metadata(full)$sources$cache_hit)
    expect_identical(dsir_metadata(full)$sources$retrieved_at, meta$sources$retrieved_at)
    expect_identical(dsir_citation(full, "table")$retrieved_at, meta$sources$retrieved_at)
    expect_identical(dsir_metadata(gho_clean(full, output = "tibble"))$delivery$mode, "offline")
    expect_warning(unverified <- cache_query(path, "only", check_freshness = TRUE), "Offline mode")
    expect_identical(dsir_metadata(unverified)$freshness$status, "unverified")
    for (args in list(list(area = "PHL"), list(year_from = 2020), list(dim1 = "TEST"),
                      list(dim2 = "TEST"), list(backend = "xmart"))) {
      expect_warning(x <- do.call(cache_query, c(list(path, "only"), args)), "offline")
      expect_identical(dsir_metadata(x)$result$status, "failed")
      expect_equal(nrow(x), 0L)
    }
    expect_equal(requests, 1L)
  })
})

test_that("only transient service errors permit explicit recovery", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), x <- cache_query(path))
  for (status in c(429L, 500L, 502L, 503L, 504L, 400L, 401L, 403L)) {
    httr2::with_mocked_responses(list(who_response("{}", status)), {
      y <- suppressWarnings(cache_query(path, "refresh", on_failure = "cache"))
    })
    m <- dsir_metadata(y)
    expect_equal(m$refresh$status, "failed")
    expect_identical(m$refresh$reason, paste0("http_", status))
    transient <- status == 429L || status >= 500L
    expect_equal(nrow(y), as.integer(transient))
    expect_identical(m$delivery$mode, if (transient) "fallback" else "miss")
  }
  for (body in c("bad JSON", '{"@odata.count":2,"value":[]}',
                 '{"value":[{"IndicatorCode":"OTHER","Id":1}]}')) {
    httr2::with_mocked_responses(who_page(body), {
      y <- suppressWarnings(cache_query(path, "refresh", on_failure = "cache"))
    })
    expect_false(dsir_metadata(y)$result$complete)
  }
  httr2::with_mocked_responses(list(who_response("{}", 503L)),
    expect_warning(y <- cache_query(path, "refresh"), "failed"))
  expect_identical(dsir_metadata(y)$delivery$mode, "miss")
  expect_identical(cache_query(path, "only")$value_num, x$value_num)
})

test_that("a verified empty selection supersedes older nonempty data", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), cache_query(path))
  httr2::with_mocked_responses(who_page('{"@odata.count":0,"value":[]}'),
    empty <- cache_query(path, "refresh", on_failure = "cache"))
  expect_identical(dsir_metadata(empty)$result$status, "empty")
  expect_true(dsir_metadata(empty)$delivery$persisted)
  expect_equal(nrow(cache_query(path, "only")), 0L)
  expect_length(list.files(path, pattern = "previous$", recursive = TRUE), 1L)
  httr2::with_mocked_responses(list(who_response("{}", 503L)),
    again <- suppressWarnings(cache_query(path, "refresh", on_failure = "cache")))
  expect_equal(nrow(again), 0L)
  expect_equal(dsir_metadata(again)$refresh$status, "failed")
})

test_that("expiry uses the acquisition date, and damage cannot be bypassed", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), first <- cache_query(path))
  file <- file.path(path, "legacy", dsir_metadata(first)$delivery$cache_key)
  envelope <- readRDS(file)
  record <- unserialize(envelope$payload)
  key <- record$key
  date <- format(Sys.time() - 10 * 86400, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  attr(record$data, "dsir_metadata")$sources$retrieved_at <- date
  expect_true(.gho_cache_write(file, record))
  expect_warning(expired <- cache_query(path, "only"), "expired")
  expect_false(dsir_metadata(expired)$result$complete)
  expect_warning(stale <- cache_query(path, "only", on_failure = "cache"), "days old")
  expect_true(dsir_metadata(stale)$delivery$expired)
  expect_identical(dsir_metadata(stale)$sources$retrieved_at, date)
  expect_warning(cache_query(path, "only", on_failure = "cache", max_stale = 8), "expired")
  record$started <- record$started - 60
  expect_warning(expect_false(.gho_cache_write(file, record)), "newer request")
  expect_equal(.gho_cache_read(file, key)$started, record$started + 60)
  envelope$sha256 <- "invalid"
  saveRDS(envelope, file)
  expect_warning(expect_null(.gho_cache_read(file, key)), "Ignoring")
  expect_false(dsir_metadata(suppressWarnings(cache_query(path, "only")))$result$complete)
})

test_that("bad cache options and inaccessible storage do not produce false hits", {
  expect_error(cache_query("foo", "only", backend = "auto"), "fixed")
  expect_error(cache_query("foo", "off", on_failure = "cache"), "Enable")
  expect_error(cache_query("foo", "bad"), "cache")
  expect_error(cache_query("foo", max_age = -1), "days")
  expect_error(cache_query("foo", on_failure = "cache", max_stale = 1), "max_stale")
  path <- withr::local_tempfile()
  writeLines("unavailable", path)
  httr2::with_mocked_responses(list(cache_page()),
    expect_warning(fresh <- cache_query(path), "not updated"))
  expect_false(dsir_metadata(fresh)$delivery$persisted)
  expect_equal(nrow(fresh), 1)
  expect_identical(readLines(path), "unavailable")
})

test_that("cache keys distinguish providers, native codes, filters and origins", {
  args <- list(indicator = "X", area = "608", dimensions = list(DIM_SEX = c("M","F"), DIM_AGE = "Y"))
  key <- .gho_cache_identity(args, "xmart")
  expect_false(identical(key, .gho_cache_identity(args, "legacy")))
  args$dimensions <- list(DIM_AGE = "Y", DIM_SEX = c("F", "M"))
  expect_identical(key, .gho_cache_identity(args, "xmart"))
  args$area <- "PHL"
  expect_false(identical(key, .gho_cache_identity(args, "xmart")))
  args$area <- "608"
  withr::local_options(list(DSIR.who_base_url = "https://example.org"))
  expect_false(identical(key, .gho_cache_identity(args, "xmart")))
})

test_that("automatic selection failures cannot guess a cached backend", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), cache_query(path))
  testthat::local_mocked_bindings(.who_auto_select = function(...) {
    list(backend = "xmart", ready = FALSE)
  }, .package = "DSIR")
  x <- cache_query(path, backend = "auto", on_failure = "cache")
  expect_equal(nrow(x), 0L)
  expect_identical(dsir_metadata(x)$refresh$reason, "selection_failed")
})

test_that("a failed refresh cannot revive a result superseded during retries", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), first <- cache_query(path))
  file <- file.path(path, "legacy", dsir_metadata(first)$delivery$cache_key)
  replace_during_request <- function(req) {
    record <- unserialize(readRDS(file)$payload)
    record$started <- record$started + 1
    stopifnot(.gho_cache_write(file, record))
    who_response("{}", 503L)
  }
  httr2::with_mocked_responses(replace_during_request,
    out <- suppressWarnings(cache_query(path, "refresh", on_failure = "cache")))
  expect_equal(nrow(out), 0L)
  expect_identical(dsir_metadata(out)$delivery$mode, "miss")
  expect_equal(nrow(cache_query(path, "only")), 1L)
})

test_that("verification of a cache hit is historical on offline replay", {
  path <- withr::local_tempdir()
  httr2::with_mocked_responses(list(cache_page()), first <- cache_query(path))
  testthat::local_mocked_bindings(.dsi_gho_check_freshness = function(x) {
    attr(x, "dsir_metadata")$freshness <- list(status = "verified")
    x
  }, .package = "DSIR")
  checked <- cache_query(path, check_freshness = TRUE)
  expect_true(dsir_metadata(checked)$delivery$check_saved)
  meta <- dsir_metadata(cache_query(path, "only"))
  expect_identical(meta$freshness$status, "verified")
  expect_true(meta$freshness$historical)
  expect_identical(meta$sources$retrieved_at, dsir_metadata(first)$sources$retrieved_at)
  expect_length(list.files(path, pattern = "previous$", recursive = TRUE), 0L)
})

test_that("the default cache budget protects both generations and unrelated files", {
  path <- withr::local_tempdir()
  testthat::local_mocked_bindings(.gho_cache_root = function() path, .package = "DSIR")
  httr2::with_mocked_responses(list(cache_page()), first <- cache_query(NULL))
  file <- file.path(path, "legacy", dsir_metadata(first)$delivery$cache_key)
  expect_true(file.exists(file))
  previous <- paste0(file, ".previous")
  expect_true(file.copy(file, previous))
  other <- file.path(dirname(file), "report.rds")
  saveRDS("keep", other)
  size <- file.size(file)
  expect_equal(.gho_cache_budget(file, file, TRUE), 2 * size)
  expect_equal(.gho_cache_budget(file, file, FALSE), 2 * size)
  expect_error(.gho_cache_budget(file, file, TRUE, size), "limit")
  testthat::local_mocked_bindings(.gho_cache_budget = function(...) stop("limit"), .package = "DSIR")
  httr2::with_mocked_responses(list(cache_page()),
    expect_warning(live <- cache_query(NULL, "refresh"), "limit"))
  expect_equal(nrow(live), 1L)
  expect_false(dsir_metadata(live)$delivery$persisted)
  expect_equal(nrow(cache_query(NULL, "only")), 1L)
  expect_identical(readRDS(other), "keep")
})
