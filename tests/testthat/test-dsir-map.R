skip_if_not_installed("sf")

test_that("boundary diagnostics identify engines and preserve source geometry", {
  boundaries <- sf::st_sf(iso3 = c("GOOD", "BAD"), geometry = sf::st_as_sfc(c(
    "POLYGON((0 0,1 0,1 1,0 1,0 0))", "POLYGON((0 0,1 1,0 1,1 0,0 0))"), crs = 4326))
  original <- sf::st_as_binary(sf::st_geometry(boundaries))
  previous <- sf::sf_use_s2()
  on.exit(suppressMessages(sf::sf_use_s2(previous)), add = TRUE)
  for (spherical in c(TRUE, FALSE)) {
    suppressMessages(sf::sf_use_s2(spherical))
    error <- tryCatch(.dsi_map_select_boundaries(boundaries, "iso3", boundaries$iso3),
      dsir_map_boundary_error = identity)
    expect_s3_class(error, "dsir_map_boundary_error")
    expect_identical(error$diagnostics$engine, if (spherical) "S2" else "GEOS")
    expect_identical(error$diagnostics$checks$valid, c(TRUE, FALSE))
    expect_match(conditionMessage(error), "BAD")
    expect_true(nzchar(error$diagnostics$checks$reason[2]))
    expect_identical(sf::sf_use_s2(), spherical)
    expect_identical(sf::st_as_binary(sf::st_geometry(boundaries)), original)
  }
})

test_that("unknown validity and literal external errors remain diagnostic failures", {
  boundaries <- sf::st_sf(code = "A", geometry = sf::st_as_sfc("POLYGON((0 0,1 0,1 1,0 0))", crs = 4326))
  testthat::local_mocked_bindings(st_is_valid = function(...) NA_character_, .package = "sf")
  error <- tryCatch(.dsi_map_select_boundaries(boundaries, "code", "A"), dsir_map_boundary_error = identity)
  expect_match(conditionMessage(error), "Validation returned NA")
  expect_false(error$diagnostics$checks$valid)
  testthat::local_mocked_bindings(st_is_valid = function(...) stop("failure {literal}"), .package = "sf")
  error <- tryCatch(.dsi_map_select_boundaries(boundaries, "code", "A"), dsir_map_boundary_error = identity)
  expect_match(conditionMessage(error), "failure {literal}", fixed = TRUE)
})

test_that("successful maps and structural failures expose validation records", {
  boundaries <- sf::st_sf(iso3 = c("LAO", "VNM"), geometry = sf::st_as_sfc(c(
    "POLYGON((0 0,1 0,1 1,0 0))", "POLYGON((2 0,3 0,3 1,2 0))"), crs = 4326))
  p <- dsir_map(data.frame(iso3 = c("LAO", "VNM"), value_num = c(1, 2)), boundaries = boundaries)
  validation <- dsir_metadata(p)$boundaries$validation[[1]]
  expect_identical(validation$checks$key, c("LAO", "VNM"))
  expect_true(all(validation$checks$valid))
  expect_match(validation$checked_at, "T.*Z$")
  sf::st_geometry(boundaries)[[1]] <- sf::st_polygon()
  error <- tryCatch(.dsi_map_select_boundaries(boundaries, "iso3", c("LAO", "VNM")), dsir_map_boundary_error = identity)
  expect_identical(error$diagnostics$engine, "sf")
  expect_identical(error$diagnostics$checks$key, "LAO")
  expect_match(error$diagnostics$checks$reason, "Empty")
})

map_test_boundaries <- function(keys = c("LAO", "VNM")) {
  geometry <- lapply(seq_along(keys), function(i) sf::st_polygon(list(matrix(
    c(i, 0, i + 1, 0, i + 1, 1, i, 1, i, 0), ncol = 2, byrow = TRUE))))
  sf::st_sf(iso3 = keys, geometry = sf::st_sfc(geometry, crs = 4326))
}

map_test_clean <- function() {
  gho_clean(tibble::tibble(IndicatorCode = "EXAMPLE", IndicatorName = "Illustrative indicator",
    SpatialDim = c("LAO", "VNM"), TimeDim = 2023L, NumericValue = c(10, 20),
    Unit = "percent", Dim1 = "SEX_BTSX", Dim1Type = "SEX"))
}

map_test_response <- function(body, status = 200L) {
  httr2::response(status_code = status, headers = list("content-type" = "application/json"), body = charToRaw(body))
}

map_test_item <- function() map_test_response(paste0(
  '{"id":"39663258d2b44dcaa28af952ed40760b","access":"public",',
  '"modified":1704067200000,"licenseInfo":"Use without modification."}'))

map_test_ids <- function() map_test_response('{"objectIdFieldName":"OBJECTID","objectIds":[1]}')

map_test_feature <- function(code = "LAO", geometry = '{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,1],[0,0]]]}', id = 1) {
  paste0('{"type":"FeatureCollection","features":[{"type":"Feature","properties":',
    '{"OBJECTID":', id, ',"ISO_3_CODE":"', code, '"},"geometry":', geometry, '}]}')
}

map_test_centres <- function(codes = c("CHN", "PHL", "KIR"),
                             longitude = c(103, 123, -50.51), latitude = c(36, 12, 0.43),
                             ids = seq_along(codes)) {
  features <- sprintf(paste0('{"attributes":{"OBJECTID":%d,"ISO_3_CODE":"%s",',
    '"CENTER_LON":%s,"CENTER_LAT":%s}}'), ids, codes, longitude, latitude)
  map_test_response(paste0('{"features":[', paste(features, collapse = ","), ']}'))
}

map_test_layer <- function(revision = "1704067200000") {
  map_test_response(paste0(
    '{"id":0,"serviceItemId":"39663258d2b44dcaa28af952ed40760b",',
    '"editingInfo":{"dataLastEditDate":', revision, '}}'))
}

map_test_streaming <- function(env = parent.frame()) {
  # httr2 mocks bypass the disk writer used by real req_perform(path = ...).
  perform <- httr2::req_perform
  testthat::local_mocked_bindings(req_perform = function(req, path = NULL, ...) {
    response <- perform(req, ...)
    if (!is.null(path)) writeBin(httr2::resp_body_raw(response), path)
    response
  }, .package = "httr2", .env = env)
}

map_test_with_responses <- function(responses, code) {
  index <- 0L
  mock <- function(req) {
    index <<- index + 1L
    response <- if (is.function(responses)) responses(req) else {
      if (index <= length(responses)) responses[[index]] else NULL
    }
    if (is.null(response)) stop("Unexpected request: offline map fixtures exhausted.")
    response
  }
  httr2::with_mocked_responses(mock, code)
}

test_that("ordinary tables use exact boundary joins and return standard ggplots", {
  values <- data.frame(id = c(2, 1), code = c("B", "A"), rate = c(20, 10), unit = "percent")
  boundaries <- map_test_boundaries(c("A", "B", NA_character_))
  p <- dsir_map(values, value = "rate", country = "code", boundaries = boundaries, boundary_key = "iso3")
  expect_s3_class(p, "ggplot")
  expect_s3_class(p$data, "sf")
  expect_identical(p$data$code, values$code)
  expect_equal(p$data$rate, values$rate)
  expect_identical(sf::st_geometry(p$data), sf::st_geometry(boundaries[c(2, 1), ]))
  expect_no_warning(ggplot2::ggplot_build(p + ggplot2::labs(title = "Custom map")))
  metadata <- dsir_metadata(p)
  expect_identical(metadata$layout, "map")
  expect_identical(metadata$boundaries$origin, "user_supplied")
  expect_output(print(metadata), "Boundary source  user_supplied", fixed = TRUE)
  expect_null(metadata$boundaries$sources)
  expect_identical(metadata$selection$keys, values$code)
  expect_identical(metadata$selection$value_column, "rate")
  expect_match(metadata$created_at, "T.*Z$")
  expect_identical(dsir_metadata(p + ggplot2::labs(title = "Custom map")), metadata)
})

test_that("map value labels are opt-in and use the displayed polygon surface", {
  skip_if_not_installed("sf")
  values <- data.frame(iso3 = c("LAO", "VNM"), value_num = c(12.5, NA_real_))
  borders <- map_test_boundaries()
  p <- dsir_map(values, boundaries = borders)
  plain <- dsir_map(values, boundaries = borders, repel = FALSE)
  expect_length(p$layers, 1L)
  expect_identical(ggplot2::layer_data(plain), ggplot2::layer_data(p))
  expect_error(dsir_map(values, boundaries = borders, repel = NA), "repel")

  skip_if_not_installed("ggrepel")
  # Supply a projected source and choose a different display CRS.
  borders <- sf::st_transform(borders, 3857)
  p <- dsir_map(values, boundaries = borders, crs = 32631, repel = TRUE)
  expect_identical(sf::st_geometry(p$data), sf::st_geometry(borders))
  expect_s3_class(p$layers[[2L]]$geom, "GeomTextRepel")
  built <- ggplot2::ggplot_build(p)$data
  labels <- built[[2L]]
  displayed <- sf::st_transform(borders, 32631)
  expected <- sf::st_coordinates(sf::st_point_on_surface(sf::st_geometry(displayed)))
  expect_equal(cbind(labels$x, labels$y), unname(expected))
  expect_equal(built[[1L]]$geometry, sf::st_geometry(displayed))
  expect_identical(labels$label, c("12.5", ""))
  formatted <- dsir_map(values, boundaries = borders, crs = 32631, repel = TRUE, label_digits = 2)
  expect_identical(formatted$layers[[2L]]$data$label, c("12.50", ""))
  expect_identical(formatted$data, p$data)

  geographic <- dsir_map(values, boundaries = borders, crs = 4326, repel = TRUE)
  expect_no_warning(ggplot2::ggplot_build(geographic))
  grDevices::pdf(NULL, width = 7, height = 5)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_no_warning({
    grid::grid.draw(ggplot2::ggplotGrob(p))
    grid::grid.force()
  })
})

test_that("WHO centre maps preserve reported points and locate Western Pacific outliers", {
  values <- data.frame(iso3 = c("KIR", "CHN", "PHL"), value_num = c(15, 90, 70), year = 2024L)
  urls <- character()
  responses <- list(map_test_item(), map_test_centres())
  cache <- tempfile("centre-cache-")
  device <- grDevices::dev.cur()
  testthat::local_mocked_bindings(.dsi_timestamp = function() "2026-11-27T06:00:00Z",
    .package = "DSIR")
  map_test_with_responses(function(req) {
    urls <<- c(urls, utils::URLdecode(req$url))
    responses[[length(urls)]]
  }, {
    expect_message(p <- dsir_map(values, type = "point", year = 2024, download = "allow", auto_refresh = FALSE, cache_dir = cache),
      "2026-11-27.*Latest WHO GIS release status unverified")
  })
  expect_length(urls, 2L)
  expect_identical(grDevices::dev.cur(), device)
  expect_match(urls[[2L]], "returnGeometry=false", fixed = TRUE)
  expect_match(urls[[2L]], "CENTER_LON,CENTER_LAT", fixed = TRUE)
  expect_identical(p$data$iso3, values$iso3)
  expect_true(all(sf::st_geometry_type(p$data) == "POINT"))
  expect_equal(unname(sf::st_coordinates(p$data)), cbind(c(-50.51, 103, 123), c(.43, 36, 12)))
  record <- dsir_metadata(p)$boundaries
  expect_identical(record$type, "point")
  expect_identical(record$outliers$iso3, "KIR")
  expect_equal(record$outliers$longitude, -50.51)
  expect_identical(record$snapshot_dates, "2026-11-27")
  expect_match(p$labels$caption, "KIR")
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_no_warning(ggplot2::ggplotGrob(p))

  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"),
    .dsi_timestamp = function() "2027-01-01T06:00:00Z", .package = "DSIR")
  expect_message(again <- dsir_map(values, type = "point", download = "never", cache_dir = cache),
    "2026-11-27.*Latest WHO GIS release status unverified")
  expect_true(all(dsir_metadata(again)$boundaries$sources$cache_hit))
  expect_identical(sf::st_geometry(again$data), sf::st_geometry(p$data))
  expect_error(dsir_map(values, download = "never", cache_dir = cache), "not permitted")
  single <- suppressMessages(dsir_map(values[1, ], type = "point", download = "never", cache_dir = cache))
  expect_no_warning(ggplot2::ggplotGrob(single))
  expect_match(single$labels$caption, "KIR")
})

test_that("point value labels follow WHO centres in a projection and in the locator", {
  skip_if_not_installed("sf")
  skip_if_not_installed("ggrepel")
  values <- data.frame(iso3 = c("KIR", "CHN", "PHL"), value_num = c(15, 90, NA_real_))
  cache <- tempfile("centre-cache-")
  responses <- list(map_test_item(), map_test_centres())
  map_test_with_responses(responses, {
    projected <- suppressMessages(dsir_map(values, type = "point", download = "allow", auto_refresh = FALSE,
      cache_dir = cache, crs = 3857, repel = TRUE))
  })
  label.layer <- ggplot2::layer_data(projected, 2L)
  expect_s3_class(projected$layers[[2L]]$geom, "GeomTextRepel")
  expect_setequal(label.layer$label, c("KIR\n15", "CHN\n90", "PHL"))
  formatted <- suppressMessages(dsir_map(values, type = "point", download = "never",
    cache_dir = cache, crs = 3857, repel = TRUE, label_digits = 1))
  expect_setequal(ggplot2::layer_data(formatted, 2L)$label, c("KIR\n15.0", "CHN\n90.0", "PHL"))
  label.layer <- label.layer[match(values$iso3, sub("\n.*", "", label.layer$label)), ]
  displayed <- sf::st_coordinates(sf::st_transform(projected$data, 3857))
  expect_equal(cbind(label.layer$x, label.layer$y), unname(displayed))

  maps <- lapply(c(FALSE, TRUE), function(repel) {
    suppressMessages(dsir_map(values, type = "point", download = "never",
      cache_dir = cache, repel = repel))
  })
  expect_setequal(ggplot2::layer_data(maps[[1L]], 2L)$label, c("CHN", "PHL"))
  expect_setequal(ggplot2::layer_data(maps[[2L]], 2L)$label, c("CHN\n90", "PHL"))
  expect_identical(sf::st_geometry(maps[[2L]]$data), sf::st_geometry(maps[[1L]]$data))
  locator <- maps[[2L]]$layers[[3L]]$geom_params$grob
  panel <- locator$grobs[[which(locator$layout$name == "panel")]]
  inset.label <- panel$children[[grep("^geom_text_repel", names(panel$children))]]
  expect_identical(inset.label$data$label, "KIR\n15")

  grDevices::pdf(NULL, width = 9, height = 6)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_no_warning({
    grid::grid.draw(ggplot2::ggplotGrob(maps[[2L]]))
    grid::grid.force()
  })
})

test_that("centre maps require complete responses and preserve caches on failed refresh", {
  values <- data.frame(iso3 = c("CHN", "PHL", "KIR"), value_num = 1:3)
  cache <- tempfile("centre-cache-")
  borders <- map_test_boundaries(values$iso3)
  expect_error(dsir_map(values, type = "point", boundaries = borders), "without geometry")
  expect_error(dsir_map(values, type = "point", download = "never", cache_dir = cache), "not permitted")
  map_test_with_responses(list(map_test_item(), map_test_centres(c("CHN", "PHL"), c(103, 123), c(36, 12))),
    expect_error(dsir_map(values, type = "point", download = "allow", auto_refresh = FALSE, cache_dir = cache), "missing.*KIR"))
  expect_length(list.files(cache, recursive = TRUE), 0L)
  map_test_with_responses(list(map_test_item(), map_test_centres()),
    old <- suppressMessages(dsir_map(values, type = "point", download = "allow", auto_refresh = FALSE, cache_dir = cache)))
  map_test_with_responses(list(map_test_item(), map_test_centres(longitude = c(103, 201, -50))),
    expect_error(dsir_map(values, type = "point", download = "allow", auto_refresh = FALSE, cache_dir = cache, refresh = TRUE),
      "invalid.*PHL"))
  new <- suppressMessages(dsir_map(values, type = "point", download = "never", cache_dir = cache))
  expect_identical(sf::st_geometry(new$data), sf::st_geometry(old$data))
})

test_that("sf tables supply their own polygons without a download", {
  data <- map_test_boundaries()
  data$value_num <- c(10, NA_real_)
  data$year <- 2023L
  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"), .package = "DSIR")
  p <- dsir_map(data, download = "never")
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(dsir_metadata(p)$selection$missing_values, 1L)
  expect_match(p$labels$caption, "Grey: missing")
  expect_identical(sf::st_geometry(p$data), sf::st_geometry(data))
  expect_error(dsir_map(data, boundaries = data), "Supply geometry")
})

test_that("DSIR maps retain source semantics and block stale or unresolved fields", {
  x <- map_test_clean()
  boundaries <- map_test_boundaries()
  p <- dsir_map(x, boundaries = boundaries)
  expect_equal(p$scales$get_scales("fill")$name, "percent")
  expect_identical(dsir_metadata(p)$data$cleaning, dsir_metadata(x)$cleaning)
  expect_equal(dsir_metadata(p)$selection$year, 2023L)
  expect_match(p$labels$subtitle, "SEX_BTSX")
  x$value_num <- x$value_num / 100
  expect_s3_class(x, "dsir_data")
  expect_error(dsir_map(x, boundaries = boundaries), "needs review")
  x <- map_test_clean()
  x$rate <- x$value_num / 100
  expect_error(dsir_map(x, value = "rate", boundaries = boundaries), "derived measures")
  raw <- tibble::tibble(indicator = "EXAMPLE", series = "S", geoAreaCode = c("418", "704"),
    timePeriodStart = 2023L, value = c("10", "20"), dimensions = data.frame(Sex = c("FEMALE", "MALE")))
  expect_error(dsir_map(sdg_clean(raw), boundaries = boundaries), "omitted")
  expect_error(dsir_map(sdg_clean(raw, keep_dimensions = TRUE), boundaries = boundaries), "Unresolved")
})

test_that("map selection checks year units keys and numeric values before downloading", {
  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"), .package = "DSIR")
  data <- data.frame(iso3 = c("LAO", "VNM"), value_num = c(10, 20), year = c(2022L, 2023L), unit = "percent")
  boundaries <- map_test_boundaries()
  expect_error(dsir_map(data), "one common")
  p <- dsir_map(data, year = 2023, boundaries = boundaries)
  expect_identical(p$data$iso3, "VNM")
  expect_error(dsir_map(data, year = 1900), "No observations")
  expect_error(dsir_map(data, year = c(2022, 2023)), "single")
  data$year <- 2023L
  data$unit <- c("percent", "number")
  expect_error(dsir_map(data), "unit")
  data$unit <- "percent"
  data$iso3 <- "LAO"
  expect_error(dsir_map(data), "Duplicate analysis")
  data$iso3 <- c("LAO", NA)
  expect_error(dsir_map(data), "keys")
  data$iso3 <- c("LAO", "VNM")
  data$value_num <- c(10, Inf)
  expect_error(dsir_map(data), "Infinite")
  data$value_num <- c("10", "20")
  expect_error(dsir_map(data), "numeric")
  expect_error(dsir_map(data[FALSE, ]), "No observations")
})

test_that("incomplete or invalid supplied boundaries fail without repair", {
  data <- data.frame(iso3 = c("LAO", "VNM"), value_num = c(10, 20))
  boundaries <- map_test_boundaries()
  expect_error(dsir_map(data, boundaries = boundaries[1, ]), "missing.*VNM")
  expect_error(dsir_map(data, boundaries = rbind(boundaries, boundaries[1, ])), "Duplicate boundary")
  empty <- boundaries
  sf::st_geometry(empty)[[2]] <- sf::st_polygon()
  expect_error(dsir_map(data, boundaries = empty), "Empty.*VNM")
  invalid <- boundaries
  sf::st_geometry(invalid)[[2]] <- sf::st_polygon(list(matrix(
    c(0, 0, 1, 1, 0, 1, 1, 0, 0, 0), ncol = 2, byrow = TRUE)))
  expect_error(dsir_map(data, boundaries = invalid), "Invalid.*VNM")
  unknown <- sf::st_set_crs(boundaries, NA)
  expect_error(dsir_map(data, boundaries = unknown), "coordinate reference")
  points <- sf::st_sf(iso3 = data$iso3, geometry = sf::st_sfc(sf::st_point(c(0, 0)), sf::st_point(c(1, 1)), crs = 4326))
  expect_error(dsir_map(data, boundaries = points), "polygons")
})

test_that("no requests occur without explicit permission in noninteractive sessions", {
  testthat::local_mocked_bindings(.dsi_map_interactive = function() FALSE,
    .dsi_request = function(...) stop("Unexpected network"), .package = "DSIR")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  cache <- tempfile("map-cache-")
  expect_error(dsir_map(data, cache_dir = cache), "not permitted")
  expect_error(dsir_map(data, cache_dir = cache, download = "never"), "not permitted")
  expect_false(dir.exists(cache))
  expect_error(dsir_map(data, cache_dir = NA), "directory path")
  data$iso3 <- "LAO' OR 1=1"
  expect_error(dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache), "ISO3")
})

test_that("per-country downloads are validated then reused offline with original dates", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  requested <- character()
  responses <- list(map_test_item(), map_test_ids(), map_test_response(map_test_feature()))
  map_test_with_responses(function(req) {
    requested <<- c(requested, utils::URLdecode(req$url))
    responses[[length(requested)]]
  }, p <- dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache))
  expect_length(requested, 3L)
  expect_match(requested[[2]], "returnIdsOnly=true", fixed = TRUE)
  expect_match(requested[[3]], "ISO_3_CODE = 'LAO'", fixed = TRUE)
  expect_match(requested[[3]], "objectIds=1", fixed = TRUE)
  expect_false(grepl("token=", requested[[3]], fixed = TRUE))
  first <- dsir_metadata(p)$boundaries$sources
  expect_false(first$cache_hit)
  expect_match(first$retrieved_at, "T.*Z$")
  expect_identical(first$item_modified_at, "2024-01-01T00:00:00Z")
  expect_match(first$download_md5, "^[a-f0-9]{32}$")
  expect_identical(dsir_metadata(p)$boundaries$validation[[1]]$source$stage, "download")
  # Existing version-1 caches need not contain validation metadata.
  file <- list.files(cache, full.names = TRUE, recursive = TRUE)
  record <- readRDS(file)
  record$validation <- NULL
  attr(record$data, "dsir_boundary_validation") <- NULL
  saveRDS(record, file)
  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"), .package = "DSIR")
  cached <- dsir_map(data, download = "never", cache_dir = cache)
  second <- dsir_metadata(cached)$boundaries$sources
  expect_true(second$cache_hit)
  expect_identical(dsir_metadata(cached)$boundaries$validation[[1]]$source$stage, "cache")
  expect_identical(first$retrieved_at, second$retrieved_at)
  expect_identical(sf::st_geometry(p$data), sf::st_geometry(cached$data))
  expect_no_warning(ggplot2::ggplot_build(cached))
})

test_that("invalid downloads and cache warnings retain source diagnostics without repairs", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  bad <- '{"type":"Polygon","coordinates":[[[0,0],[1,1],[0,1],[1,0],[0,0]]]}'
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature(geometry = bad))), {
    error <- tryCatch(dsir_map(data.frame(iso3 = "LAO", value_num = 1), download = "allow", auto_refresh = FALSE, cache_dir = cache),
      dsir_map_boundary_error = identity)
    expect_s3_class(error, "dsir_map_boundary_error")
    expect_identical(error$diagnostics$source$stage, "download")
    expect_equal(error$diagnostics$source$object_id, 1)
    expect_match(error$diagnostics$source$download_md5, "^[a-f0-9]{32}$")
  })
  expect_length(list.files(cache, recursive = TRUE), 0)
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature())),
    dsir_map(data.frame(iso3 = "LAO", value_num = 1), download = "allow", auto_refresh = FALSE, cache_dir = cache))
  file <- list.files(cache, recursive = TRUE, full.names = TRUE)
  record <- readRDS(file)
  sf::st_geometry(record$data) <- sf::st_as_sfc("POLYGON((0 0,1 1,0 1,1 0,0 0))", crs = 4326)
  saveRDS(record, file)
  before <- tools::md5sum(file)
  warning <- NULL
  result <- withCallingHandlers(.dsi_map_read_cache(file, "LAO", .dsi_map_source()),
    dsir_map_cache_warning = function(w) { warning <<- w; invokeRestart("muffleWarning") })
  expect_null(result)
  expect_identical(warning$diagnostics$source$stage, "cache")
  expect_identical(warning$diagnostics$checks$key, "LAO")
  expect_identical(tools::md5sum(file), before)
})

test_that("interactive approval is requested once and refusal never starts a request", {
  map_test_streaming()
  calls <- 0L
  testthat::local_mocked_bindings(.dsi_map_interactive = function() TRUE,
    .dsi_map_confirm = function(message) { calls <<- calls + 1L; FALSE }, .package = "DSIR")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  cache <- tempfile("map-cache-")
  expect_error(dsir_map(data, cache_dir = cache), "not permitted")
  expect_equal(calls, 1L)
  testthat::local_mocked_bindings(.dsi_map_confirm = function(message) { calls <<- calls + 1L; TRUE }, .package = "DSIR")
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature())), {
    dsir_map(data, cache_dir = cache)
    dsir_map(data, cache_dir = cache)
  })
  expect_equal(calls, 2L)
})

test_that("the Philippine empty-geometry regression cannot create a successful cache", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  # Reproduce the provider's one identified feature with a null geometry.
  file <- test_path("fixtures", "who-adm0-null-geometry.geojson")
  response <- map_test_response(paste(readLines(file), collapse = "\n"))
  ids <- map_test_response('{"objectIdFieldName":"OBJECTID","objectIds":[158]}')
  map_test_with_responses(list(map_test_item(), ids, response), {
    error <- tryCatch(dsir_map(data.frame(iso3 = "PHL", value_num = 10), download = "allow", auto_refresh = FALSE, cache_dir = cache),
      dsir_map_boundary_error = identity)
    expect_s3_class(error, "dsir_map_boundary_error")
    expect_match(conditionMessage(error), "[Ee]mpty.*PHL")
    expect_match(conditionMessage(error), "corrected WHO boundary")
    expect_identical(error$diagnostics$engine, "sf")
    expect_identical(error$diagnostics$issue, "empty_geometry")
    expect_identical(error$diagnostics$checks$key, "PHL")
    expect_equal(error$diagnostics$source$object_id, 158L)
    expect_identical(error$diagnostics$source$http_status, 200L)
    expect_gt(error$diagnostics$source$download_bytes, 0)
  })
  expect_length(list.files(cache, recursive = TRUE), 0L)
})

test_that("mixed empty and nonempty rows cannot bypass boundary identity checks", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  values <- data.frame(iso3 = "PHL", value_num = 10)
  boundaries <- sf::st_sf(iso3 = c("PHL", "PHL"), geometry = sf::st_as_sfc(c(
    "MULTIPOLYGON (((0 0, 1 0, 1 1, 0 0)))", "MULTIPOLYGON EMPTY"), crs = 4326))
  expect_error(dsir_map(values, boundaries = boundaries), "Duplicate boundary")

  # An empty record in the response does not prove that all identified
  # polygon parts were returned. Reject both an extra ID and a repeated ID.
  valid <- map_test_feature("PHL")
  for (id in 1:2) {
    empty <- map_test_feature("PHL", "null", id = id)
    features <- paste0(sub("]}$", "", valid), ",",
      sub('^\\{"type":"FeatureCollection","features":\\[', "", empty))
    map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(features)), {
      error <- tryCatch(dsir_map(values, download = "allow", auto_refresh = FALSE, cache_dir = cache),
        dsir_map_boundary_error = identity)
      expect_identical(error$diagnostics$issue, "feature_mismatch")
    })
  }
  expect_length(list.files(cache, recursive = TRUE), 0L)
})

test_that("WHO multipart island boundaries retain every coordinate across refresh and cache", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  values <- data.frame(iso3 = "FJI", value_num = 10)
  archipelago <- paste0('{"type":"MultiPolygon","coordinates":[',
    '[[[178,-18],[179,-18],[179,-17],[178,-18]]],',
    '[[[-179,-17],[-178,-17],[-178,-16],[-179,-17]]]]}')
  bytes <- map_test_feature("FJI", archipelago)
  reference <- sf::st_read(bytes, quiet = TRUE)
  download <- function(refresh) {
    map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(bytes)),
      dsir_map(values, download = "allow", auto_refresh = FALSE, cache_dir = cache, refresh = refresh))
  }
  first <- download(FALSE)
  refreshed <- download(TRUE)
  cached <- dsir_map(values, download = "never", cache_dir = cache)
  for (map in list(first, refreshed, cached)) {
    expect_length(sf::st_geometry(map$data)[[1]], 2L)
    expect_identical(sf::st_as_binary(sf::st_geometry(map$data)),
      sf::st_as_binary(sf::st_geometry(reference)))
    expect_no_warning(ggplot2::ggplot_build(map))
  }
  expect_true(dsir_metadata(cached)$boundaries$sources$cache_hit)
})

test_that("empty geometry and unsupported nonempty geometry collections are distinct", {
  values <- data.frame(iso3 = "A", value_num = 10)
  collection <- sf::st_sf(iso3 = "A", geometry = sf::st_as_sfc(
    "GEOMETRYCOLLECTION (POLYGON ((0 0, 1 0, 1 1, 0 0)), POINT (2 2))", crs = 4326))
  expect_false(sf::st_is_empty(collection))
  expect_error(dsir_map(values, boundaries = collection), "Unsupported geometry type")
})

test_that("WHO geometry download failures identify transport, service and parse errors", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  values <- data.frame(iso3 = "LAO", value_num = 10)
  geometry_error <- function(response) {
    map_test_with_responses(list(map_test_item(), map_test_ids(), response),
      tryCatch(dsir_map(values, download = "allow", auto_refresh = FALSE, cache_dir = cache),
        dsir_map_boundary_error = identity))
  }
  http <- geometry_error(map_test_response("Unavailable", 503L))
  expect_identical(http$diagnostics$issue, "http_error")
  expect_identical(http$diagnostics$source$http_status, 503L)
  expect_match(conditionMessage(http), "HTTP status 503")

  body <- '{"error":{"code":429,"message":"Too many requests","details":["Retry after 60 sec. {quota}"]}}'
  service <- geometry_error(map_test_response(body))
  expect_identical(service$diagnostics$issue, "arcgis_error")
  expect_identical(service$diagnostics$engine, "ArcGIS")
  expect_identical(service$diagnostics$source$http_status, 200L)
  expect_identical(service$diagnostics$source$arcgis_code, 429L)
  expect_equal(service$diagnostics$source$download_bytes, nchar(body, type = "bytes"))
  expect_match(conditionMessage(service), "Retry after 60 sec. {quota}", fixed = TRUE)

  unreadable <- suppressWarnings(geometry_error(map_test_response('{"type":"FeatureCollection"')))
  expect_identical(unreadable$diagnostics$issue, "read_error")
  expect_identical(unreadable$diagnostics$engine, "GDAL")
  expect_match(conditionMessage(unreadable), "as GeoJSON")

  count <- 0L
  transport <- map_test_with_responses(function(req) {
    count <<- count + 1L
    if (count == 1L) return(map_test_item())
    if (count == 2L) return(map_test_ids())
    stop("Connection reset {network}")
  }, tryCatch(dsir_map(values, download = "allow", auto_refresh = FALSE, cache_dir = cache),
    dsir_map_boundary_error = identity))
  expect_identical(transport$diagnostics$issue, "transport_error")
  expect_match(conditionMessage(transport), "Connection reset {network}", fixed = TRUE)
  expect_length(list.files(cache, recursive = TRUE), 0L)
})

test_that("the WHO reader raises the default GDAL budget only during the read", {
  withr::local_envvar(OGR_GEOJSON_MAX_OBJ_SIZE = NA_character_)
  captured <- character()
  fail <- FALSE
  testthat::local_mocked_bindings(st_read = function(...) {
    captured <<- c(captured, Sys.getenv("OGR_GEOJSON_MAX_OBJ_SIZE", unset = NA_character_))
    if (fail) stop("GDAL read failed.")
    "unchanged geometry"
  }, .package = "sf")
  expect_identical(.dsi_map_read_geojson("ignored"), "unchanged geometry")
  expect_identical(captured, "512")
  expect_identical(Sys.getenv("OGR_GEOJSON_MAX_OBJ_SIZE", unset = NA_character_), NA_character_)
  fail <- TRUE
  expect_error(.dsi_map_read_geojson("ignored"), "GDAL read failed")
  expect_identical(Sys.getenv("OGR_GEOJSON_MAX_OBJ_SIZE", unset = NA_character_), NA_character_)
  Sys.setenv(OGR_GEOJSON_MAX_OBJ_SIZE = "300")
  expect_error(.dsi_map_read_geojson("ignored"), "GDAL read failed")
  expect_identical(captured, c("512", "512", "300"))
  expect_identical(Sys.getenv("OGR_GEOJSON_MAX_OBJ_SIZE"), "300")
})

test_that("failed refreshes keep valid caches and corrupted caches cannot be used silently", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature())),
    dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache))
  file <- list.files(cache, full.names = TRUE, recursive = TRUE)
  original <- tools::md5sum(file)
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature(geometry = "null"))), {
    expect_error(dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache, refresh = TRUE), "[Ee]mpty.*LAO")
  })
  expect_identical(tools::md5sum(file), original)
  expect_true(dsir_metadata(dsir_map(data, download = "never", cache_dir = cache))$boundaries$sources$cache_hit)
  saveRDS(list(bad = TRUE), file)
  expect_warning(expect_error(dsir_map(data, download = "never", cache_dir = cache), "not permitted"), "invalid WHO boundary cache")
})

test_that("ArcGIS failures and changed IDs cannot certify a complete download", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  map_test_with_responses(list(map_test_response('{"error":{"code":403,"message":"denied {request}"}}')), {
    expect_warning(expect_error(dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache), "metadata"), "denied \\{request\\}")
  })
  map_test_with_responses(list(map_test_item(), map_test_response('{"objectIdFieldName":"OBJECTID","objectIds":[1,2]}')), {
    expect_error(dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache), "exactly one")
  })
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature(id = 2))), {
    expect_error(dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache), "identifiers changed")
  })
  expect_length(list.files(cache, recursive = TRUE), 0L)
})

test_that("successful refresh replaces a cache only after checking the new geometry", {
  map_test_streaming()
  cache <- tempfile("map-cache-")
  data <- data.frame(iso3 = "LAO", value_num = 10)
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature())),
    first <- dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache))
  revised <- '{"type":"Polygon","coordinates":[[[0,0],[2,0],[2,1],[0,1],[0,0]]]}'
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature(geometry = revised))),
    second <- dsir_map(data, download = "allow", auto_refresh = FALSE, cache_dir = cache, refresh = TRUE))
  expect_false(identical(dsir_metadata(first)$boundaries$sources$download_md5,
    dsir_metadata(second)$boundaries$sources$download_md5))
  expect_false(dsir_metadata(second)$boundaries$sources$cache_hit)
  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"), .package = "DSIR")
  cached <- dsir_map(data, download = "never", cache_dir = cache)
  expect_identical(sf::st_geometry(cached$data), sf::st_geometry(second$data))
  expect_true(dsir_metadata(cached)$boundaries$sources$cache_hit)
})

test_that("automatic updates require explicit download permission", {
  skip_if_not_installed("sf")
  testthat::local_mocked_bindings(.dsi_request = function(...) stop("Unexpected network"),
    .package = "DSIR")
  values <- data.frame(iso3 = "LAO", value_num = 10)
  expect_error(dsir_map(values, auto_refresh = NA), "auto_refresh")
  expect_error(dsir_map(values, auto_refresh = TRUE), "download.*allow")
  expect_error(dsir_map(values, auto_refresh = TRUE, download = "never"), "download.*allow")
  expect_error(dsir_map(values, auto_refresh = TRUE, refresh = TRUE), "Choose either")
  expect_error(dsir_map(values, auto_refresh = TRUE, update_interval = 0), "positive number of days")
  expect_error(dsir_map(values, auto_refresh = TRUE, boundaries = map_test_boundaries("LAO")),
    "only to downloaded WHO boundaries")
})

test_that("point auto-refresh checks periodically and updates only requested stale countries", {
  skip_if_not_installed("sf")
  cache <- tempfile("auto-centre-cache-")
  values <- data.frame(iso3 = c("CHN", "PHL", "LAO"), value_num = c(90, 70, 42))
  now <- "2024-02-01T00:00:00Z"
  testthat::local_mocked_bindings(.dsi_timestamp = function() now, .package = "DSIR")
  draw <- function(data = values, auto = TRUE, ...) {
    suppressMessages(dsir_map(data, type = "point", download = "allow",
      cache_dir = cache, auto_refresh = auto, crs = 3857, ...))
  }
  first <- map_test_layer()
  responses <- list(first, map_test_item(),
    map_test_centres(values$iso3, c(103, 123, 102), c(36, 12, 17)), first)
  map_test_with_responses(responses, old <- draw())
  original <- dsir_metadata(old)$boundaries$sources
  expect_true(all(original$layer_data_edited_at == "2024-01-01T00:00:00Z"))
  expect_false(any(original$cache_hit))

  now <- "2024-02-07T23:59:59Z"
  map_test_with_responses(list(), early <- draw())
  expect_true(all(dsir_metadata(early)$boundaries$sources$cache_hit))
  now <- "2024-02-08T00:00:00Z"
  map_test_with_responses(list(), fortnightly <- draw(update_interval = 14))
  expect_true(all(dsir_metadata(fortnightly)$boundaries$sources$cache_hit))
  map_test_with_responses(list(first), unchanged <- draw())
  expect_identical(dsir_metadata(unchanged)$boundaries$sources$retrieved_at, original$retrieved_at)

  now <- "2024-02-15T00:00:00Z"
  revised <- map_test_layer("1706745600000")
  calls <- character()
  responses <- list(revised, map_test_item(),
    map_test_centres(c("CHN", "PHL"), c(104, 124), c(36, 12)), revised)
  map_test_with_responses(function(req) {
    calls <<- c(calls, utils::URLdecode(req$url))
    responses[[length(calls)]]
  }, updated <- draw(values[1:2, ]))
  expect_length(calls, 4L)
  expect_match(calls[[3L]], "ISO_3_CODE IN ('CHN','PHL')", fixed = TRUE)
  expect_equal(unname(sf::st_coordinates(updated$data)[, "X"]), c(104, 124))
  expect_false(any(dsir_metadata(updated)$boundaries$sources$cache_hit))

  map_test_with_responses(list(), offline <- draw(auto = FALSE))
  expect_equal(unname(sf::st_coordinates(offline$data)[, "X"]), c(104, 124, 102))
  expect_false("layer_data_edited_at" %in% names(dsir_metadata(offline)$boundaries$sources))
  map_test_with_responses(list(revised, map_test_item(),
    map_test_centres("LAO", 103, 17, ids = 1L)), {
    expect_warning(duplicate <- draw(), "duplicate centre coordinate feature identifiers",
      class = "dsir_map_update_warning")
  })
  expect_equal(unname(sf::st_coordinates(duplicate$data)[, "X"]), c(104, 124, 102))
  map_test_with_responses(list(revised, map_test_item(),
    map_test_centres("LAO", 103, 17, ids = 3L), revised), together <- draw())
  sources <- dsir_metadata(together)$boundaries$sources
  expect_true(all(sources$layer_data_edited_at == "2024-02-01T00:00:00Z"))
  expect_identical(sources$cache_hit, c(TRUE, TRUE, FALSE))
})

test_that("polygon auto-refresh preserves all previous records on failed validation or a moving layer", {
  skip_if_not_installed("sf")
  map_test_streaming()
  cache <- tempfile("auto-polygon-cache-")
  values <- data.frame(iso3 = c("PHL", "CHN"), value_num = c(70, 90))
  draw <- function(auto_refresh) {
    dsir_map(values, download = "allow", cache_dir = cache, auto_refresh = auto_refresh)
  }
  country <- function(code, geometry) map_test_response(map_test_feature(code, geometry))
  original <- '{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,1],[0,0]]]}'
  shifted <- '{"type":"Polygon","coordinates":[[[1,1],[2,1],[2,2],[1,2],[1,1]]]}'
  map_test_with_responses(list(map_test_item(), map_test_ids(), country("PHL", original),
    map_test_ids(), country("CHN", original)), old <- draw(FALSE))
  files <- list.files(cache, pattern = "^(PHL|CHN)[.]rds$", full.names = TRUE, recursive = TRUE)
  checksums <- tools::md5sum(files)
  first <- map_test_layer()
  revised <- map_test_layer("1706745600000")
  refresh <- list(first, map_test_item(), map_test_ids(), country("PHL", shifted), map_test_ids())
  map_test_with_responses(c(refresh, list(country("CHN", "null"))), {
    expect_warning(fallback <- draw(TRUE), "Empty boundary geometry",
      class = "dsir_map_update_warning")
  })
  expect_identical(tools::md5sum(files), checksums)
  expect_identical(sf::st_geometry(fallback$data), sf::st_geometry(old$data))
  expect_true(all(dsir_metadata(fallback)$boundaries$sources$cache_hit))

  refresh <- c(refresh, list(country("CHN", shifted)))
  map_test_with_responses(c(refresh, list(revised)), {
    expect_warning(draw(TRUE), "changed during the download", class = "dsir_map_update_warning")
  })
  expect_identical(tools::md5sum(files), checksums)
  map_test_with_responses(c(refresh, list(first)), updated <- draw(TRUE))
  expect_false(identical(tools::md5sum(files), checksums))
  expect_equal(as.numeric(sf::st_bbox(updated$data)), as.numeric(sf::st_bbox(old$data)) + 1)
  expect_true(all(dsir_metadata(updated)$boundaries$sources$layer_data_edited_at ==
    "2024-01-01T00:00:00Z"))
})

test_that("an unavailable edit timestamp warns with a full cache and errors with an incomplete cache", {
  skip_if_not_installed("sf")
  cache <- tempfile("auto-centre-cache-")
  values <- data.frame(iso3 = c("LAO", "VNM"), value_num = c(10, 20))
  draw <- function(data, auto_refresh = TRUE) {
    suppressMessages(dsir_map(data, type = "point", download = "allow",
      cache_dir = cache, auto_refresh = auto_refresh, crs = 3857))
  }
  map_test_with_responses(list(map_test_item(), map_test_centres("LAO", 102, 17)), {
    old <- draw(values[1L, ], FALSE)
  })
  responses <- list(map_test_layer("null"))
  map_test_with_responses(responses, {
    expect_warning(fallback <- draw(values[1L, ]), "valid data edit timestamp",
      class = "dsir_map_update_warning")
  })
  expect_identical(sf::st_geometry(fallback$data), sf::st_geometry(old$data))
  map_test_with_responses(responses, {
    expect_error(draw(values), "cache is incomplete.*VNM", class = "dsir_map_update_error")
  })
  warnings <- character()
  map_test_with_responses(list(map_test_response("Unavailable", 503L)), {
    fallback <- withCallingHandlers(draw(values[1L, ]), warning = function(cnd) {
      warnings <<- c(warnings, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    })
  })
  expect_match(warnings[1L], "503")
  expect_match(warnings[2L], "using the previous validated cache")
  expect_identical(sf::st_geometry(fallback$data), sf::st_geometry(old$data))
})

test_that("allow checks the layer by default only when due for WHO downloads", {
  skip_if_not_installed("sf")
  map_test_streaming()
  cache <- tempfile("allow-default-")
  data <- data.frame(iso3 = "PHL", value_num = 1)
  now <- "2026-01-01T00:00:00Z"
  local_mocked_bindings(.dsi_timestamp = function() now, .package = "DSIR")
  draw <- function(...) dsir_map(data, cache_dir = cache, download = "allow", ...)
  layer <- map_test_layer()
  country <- map_test_response(map_test_feature("PHL"))
  fresh <- list(layer, map_test_item(), map_test_ids(), country, layer)
  broken <- map_test_response(map_test_feature("PHL", "null"))
  map_test_with_responses(list(layer, map_test_item(), map_test_ids(), broken),
    failure <- tryCatch(draw(), dsir_map_boundary_error = identity))
  expect_s3_class(failure, "dsir_map_update_error")
  expect_identical(failure$diagnostics$issue, "empty_geometry")
  expect_equal(nrow(dsir_map_cache(cache_dir = cache)), 0L)
  map_test_with_responses(fresh, first <- draw())
  expect_false(dsir_metadata(first)$boundaries$sources$cache_hit)
  now <- "2026-01-07T23:59:59Z"
  map_test_with_responses(list(), expect_silent(draw()))
  now <- "2026-01-08T00:00:00Z"
  map_test_with_responses(list(), {
    expect_silent(draw(auto_refresh = FALSE))
    expect_silent(draw(boundaries = map_test_boundaries("PHL")))
    expect_silent(dsir_map(data, cache_dir = cache))
    expect_silent(dsir_map(data, cache_dir = cache, download = "never"))
  })
  requests <- 0L
  map_test_with_responses(function(req) {
    requests <<- requests + 1L
    layer
  }, cached <- draw())
  expect_equal(requests, 1L)
  expect_true(dsir_metadata(cached)$boundaries$sources$cache_hit)
  map_test_with_responses(fresh[2:4], forced <- draw(refresh = TRUE))
  expect_false(dsir_metadata(forced)$boundaries$sources$cache_hit)
  map_test_with_responses(fresh, migrated <- draw())
  expect_false(dsir_metadata(migrated)$boundaries$sources$cache_hit)
  now <- "2026-01-15T00:00:00Z"
  fresh[[1]] <- fresh[[5]] <- map_test_layer("1710000000000")
  map_test_with_responses(fresh, revised <- draw())
  expect_false(dsir_metadata(revised)$boundaries$sources$cache_hit)
})

test_that("offline inventory checks corrupt records without writing", {
  cache <- tempfile("offline-map-cache-")
  local_mocked_bindings(.dsi_request = function(...) stop("Unexpected request"), .package = "DSIR")
  expect_equal(nrow(dsir_map_cache(cache_dir = cache)), 0L)
  x <- dsir_map_cache(c(" phl ", "PHL"), cache_dir = cache)
  expect_identical(x$status, c("missing", "missing"))
  expect_identical(x$type, c("polygon", "point"))
  expect_false(dir.exists(cache))
  dir.create(dirname(x$path[2]), recursive = TRUE)
  saveRDS(list(bad = TRUE), x$path[2])
  bad <- dsir_map_cache(cache_dir = cache)
  expect_identical(bad$status, "invalid")
  expect_false(bad$valid)
  expect_equal(bad$size_bytes, file.size(x$path[2]))
  expect_identical(readRDS(x$path[2]), list(bad = TRUE))
  for (bad.code in list("", NA_character_, "../", "PHL.rds", 123, character())) {
    expect_error(dsir_map_cache(bad.code), "iso3")
    expect_error(dsir_map_status(bad.code), "iso3")
    expect_error(dsir_map_update(bad.code), "iso3")
  }
})

test_that("status checks live data and updates isolate bad country responses", {
  skip_if_not_installed("sf")
  map_test_streaming()
  cache <- tempfile("manual-map-cache-")
  layer <- map_test_layer()
  phl <- map_test_response(map_test_feature("PHL"))
  empty <- map_test_response(map_test_feature("PHL", "null"))
  lao <- map_test_response(map_test_feature("LAO"))
  map_test_with_responses(list(map_test_item(), map_test_ids(), empty, map_test_ids(), lao),
    online <- dsir_map_status(c("phl", "PHL", "LAO")))
  expect_identical(online$status, c("failed", "available"))
  expect_identical(online$issue[1], "empty_geometry")
  map_test_with_responses(list(layer, map_test_item(), map_test_ids(), phl, layer),
    first <- dsir_map_update("PHL", cache_dir = cache))
  expect_identical(first$status, "updated")
  original <- dsir_map_cache(cache_dir = cache)
  expect_identical(original$status, "valid")
  expect_identical(original$layer_data_edited_at, "2024-01-01T00:00:00Z")
  hash <- tools::md5sum(original$path)
  map_test_with_responses(list(layer, map_test_item(), map_test_ids(), empty, map_test_ids(), lao, layer),
    result <- dsir_map_update(c("PHL", "LAO"), cache_dir = cache))
  expect_identical(result$status, c("failed", "updated"))
  expect_identical(result$issue[1], "empty_geometry")
  expect_identical(tools::md5sum(original$path), hash)
  expect_true(all(dsir_map_cache(cache_dir = cache)$valid))
  map_test_with_responses(list(layer, map_test_item(), map_test_ids(), phl, map_test_layer("1706745600000")),
    moved <- dsir_map_update("PHL", cache_dir = cache))
  expect_identical(moved$issue, "unconfirmed_revision")
  map_test_with_responses(list(map_test_layer("null")), {
    result <- dsir_map_update("PHL", cache_dir = cache)
    expect_identical(result$issue, "metadata_error")
  })
  expect_identical(tools::md5sum(original$path), hash)
})

test_that("manual point updates share the map checkpoint and keep polygons separate", {
  cache <- tempfile("manual-point-")
  layer <- map_test_layer()
  centre <- map_test_centres("PHL", 122, 12)
  writes <- 0L
  writer <- .dsi_map_write_cache
  local_mocked_bindings(.dsi_map_write_cache = function(...) {
    writes <<- writes + 1L
    writer(...)
  }, .package = "DSIR")
  map_test_with_responses(list(map_test_item(), centre), status <- dsir_map_status("PHL", "point", spatial = FALSE))
  expect_equal(writes, 0L)
  expect_identical(status$status, "available")
  map_test_with_responses(list(layer, map_test_item(), centre, layer),
    saved <- dsir_map_update("PHL", "point", cache))
  expect_identical(saved$status, "updated")
  expect_identical(dsir_map_cache("PHL", cache_dir = cache)$status, c("missing", "valid"))
  other <- map_test_centres("LAO", 102, 17)
  map_test_with_responses(list(layer, map_test_item(), centre, other),
    invalid <- dsir_map_update(c("PHL", "LAO"), "point", cache))
  expect_true(all(invalid$issue == "duplicate_id"))
  expect_equal(nrow(dsir_map_cache(cache_dir = cache)), 1L)
  skip_if_not_installed("sf")
  data <- data.frame(iso3 = "PHL", value_num = 42)
  map_test_with_responses(list(), {
    expect_no_warning(p <- suppressMessages(dsir_map(data, type = "point", download = "allow",
                                                     cache_dir = cache, crs = 3857)))
  })
  expect_true(dsir_metadata(p)$boundaries$sources$cache_hit)
})

test_that("write failures cannot be reported as updates", {
  local_mocked_bindings(.dsi_map_write_cache = function(...) FALSE, .package = "DSIR")
  layer <- map_test_layer()
  map_test_with_responses(list(layer, map_test_item(), map_test_centres("PHL", 122, 12), layer),
    out <- dsir_map_update("PHL", "point", tempfile()))
  expect_equal(out$status, "failed")
  expect_equal(out$issue, "write_failed")
})

test_that("regional requests use the full roster and validate before any request", {
  codes <- .dsi_map_scope(NULL, " wpr ")
  expect_length(codes, 38)
  expect_true(all(c("HKG", "MAC", "PCN", "PHL") %in% codes))
  expect_setequal(codes, DSIR::who_areas$iso3[DSIR::who_areas$who_region %in% "WPR"])
  expect_error(dsir_map_status("PHL", region = "WPR"), "exactly one")
  expect_error(dsir_map_status(), "exactly one")
  for (bad in list("", NA_character_, c("EUR","AFR"), "ABC", 3))
    expect_error(dsir_map_status(region = bad), "region")
  expect_error(dsir_map_status("FJI", spatial = NA), "spatial")
})

test_that("date line and Greenwich screens handle both signs and latitude", {
  box <- function(west, east) {
    ring <- cbind(c(west, east, east, west, west), c(-1, -1, 1, 1, -1))
    .dsi_map_extent(sf::st_sf(OBJECTID = 1, geometry = sf::st_sfc(sf::st_polygon(list(ring)), crs = 4326)))
  }
  crosses <- box(175, -175)
  greenwich <- box(-5, 5)
  expect_equal(crosses$width, 10)
  expect_null(box(-90, 90))
  codes <- LETTERS[1:9]
  poly <- tibble::tibble(iso3 = codes, issue = NA_character_,
    extent = list(crosses, crosses, crosses, crosses, greenwich, greenwich, greenwich, NULL, crosses))
  pts <- tibble::tibble(iso3 = codes, object_id = c(rep(1, 8), 2), status = "available",
    issue = NA_character_, message = NA_character_, longitude = c(179, -179, 160, 180, -5, 5, 177, 170, 179),
    latitude = c(0, 0, 0, 2, 1, -1, 0, 0, 0))
  answer <- .dsi_map_screen(pts, poly)
  expect_identical(which(answer$status == "review"), c(3L, 4L, 7L))
  expect_identical(which(answer$spatial_check == "unverified"), 8:9)
  expect_identical(answer$longitude, pts$longitude)
})

test_that("live pairs keep raw topology errors separate from spatial checks", {
  map_test_streaming()
  bad <- '{"type":"Polygon","coordinates":[[[0,0],[1,1],[0,1],[1,0],[0,0]]]}'
  map_test_with_responses(list(map_test_item(), map_test_ids(),
    map_test_response(map_test_feature("FJI", bad)), map_test_item(), map_test_centres("FJI", 160, -17)),
    x <- dsir_map_status("FJI", "both"))
  expect_identical(x$type, c("polygon", "point"))
  expect_identical(x$status, c("failed", "review"))
  expect_identical(x$issue, c("invalid_geometry", "outside_extent"))
  expect_equal(x$longitude[2], 160)
  map_test_with_responses(list(map_test_item(), map_test_ids(),
    map_test_response(map_test_feature("PHL", "null")), map_test_item(), map_test_centres("PHL", 122, 12)),
    x <- dsir_map_status("PHL", "point"))
  expect_identical(x$status, "available")
  expect_identical(x$spatial_check, "unverified")
  expect_match(x$message, "empty_geometry")
  map_test_with_responses(list(map_test_item(), map_test_ids(), map_test_response(map_test_feature()),
    map_test_item(), map_test_centres("LAO", 0.5, 0.5)), x <- dsir_map_status("LAO", "point"))
  expect_identical(x$spatial_check, "within_extent")
  expect_true(is.na(x$issue))
})

test_that("repairs are opt-in, revalidated and traceable for supplied polygons only", {
  areas <- sf::st_sf(iso3 = c("A", "B"), value_num = 1:2, geometry = sf::st_as_sfc(c(
    "POLYGON((0 0,2 2,0 2,2 0,0 0))", "POLYGON((4 0,5 0,5 1,4 1,4 0))"), crs = 3857))
  raw <- sf::st_as_binary(sf::st_geometry(areas))
  expect_error(dsir_map(areas), class = "dsir_map_boundary_error")
  p <- dsir_map(areas, repair = TRUE)
  log <- dsir_metadata(p)$boundaries$repair
  expect_identical(log$keys, "A")
  expect_equal(log$before$checks$valid, c(FALSE, TRUE))
  expect_true(all(log$after$checks$valid))
  expect_identical(sf::st_as_binary(log$original)[[1]], raw[[1]])
  expect_identical(sf::st_as_binary(sf::st_geometry(areas)), raw)
  expect_identical(sf::st_as_binary(sf::st_geometry(p$data))[[2]], raw[[2]])
  expect_match(p$labels$caption, "Locally repaired")
  expect_no_warning(ggplot2::ggplot_build(p))
  geographic <- sf::st_set_crs(sf::st_set_crs(areas, NA), 4326)
  p2 <- dsir_map(sf::st_drop_geometry(geographic), boundaries = geographic, repair = TRUE)
  expect_true(all(sf::st_is_valid(p2$data)))
  expect_identical(dsir_metadata(p2)$boundaries$repair$split_crossing_edges, sf::sf_use_s2())
  d <- data.frame(iso3 = "PHL", value_num = 1)
  expect_error(dsir_map(d, download = "allow", repair = TRUE), "unmodified")
  expect_error(dsir_map(d, type = "point", repair = TRUE), "repair")
  expect_error(dsir_map(d, repair = 1), "repair")
  expect_error(dsir_map(d, boundaries = areas, repair = TRUE), "missing")
  sf::st_geometry(areas)[[1]] <- sf::st_polygon()
  expect_error(dsir_map(areas, repair = TRUE), "Empty")
})
