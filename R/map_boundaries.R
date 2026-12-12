# WHO boundaries stay outside the package and are cached only after validation.
.dsi_map_source <- function() {
  id <- "39663258d2b44dcaa28af952ed40760b"
  list(item_id = id, layer_id = 0L,
    item_url = paste0("https://www.arcgis.com/sharing/rest/content/items/", id),
    endpoint = paste0("https://services.arcgis.com/5T5nSi527N4F7luB/ArcGIS/rest/services/",
                       "Detailed_Boundary_ADM0/FeatureServer/0"))
}

.dsi_map_interactive <- function() interactive()
.dsi_map_confirm <- function(message) utils::askYesNo(message, default = FALSE)

.dsi_map_permission <- function(download, codes, type = "polygon") {
  if (download == "allow") return(invisible(TRUE))
  subject <- if (type == "point") "centre coordinates" else "boundaries"
  if (download == "ask" && .dsi_map_interactive()) {
    shown <- paste(utils::head(codes, 6L), collapse = ", ")
    message <- paste0("Download unmodified WHO ADM0 ", subject, " for ", length(codes),
      " area(s) (", shown, if (length(codes) > 6L) ", ..." else "", ") and cache them?\n",
      "Source: WHO GIS, Detailed_Boundary_ADM0.\n",
      if (type == "polygon") "Detailed polygons can be large.\n",
      "Terms: https://data.who.int/about/data/terms-and-conditions")
    if (isTRUE(.dsi_map_confirm(message))) return(invisible(TRUE))
  }
  if (type == "point") {
    cli::cli_abort(c("WHO centre coordinate download was not permitted; no network request was made.",
      "i" = 'Use {.code download = "allow"} explicitly in scripts/Quarto, or use a complete centre coordinate cache.'))
  }
  cli::cli_abort(c("WHO boundary download was not permitted; no network request was made.",
    "i" = 'Use {.code download = "allow"} explicitly in scripts/Quarto, or supply {.arg boundaries} or a complete cache.'))
}

.dsi_map_cache_dir <- function(cache_dir) {
  if (is.null(cache_dir)) cache_dir <- file.path(tools::R_user_dir("DSIR", "cache"), "maps")
  if (!is.character(cache_dir) || length(cache_dir) != 1L || is.na(cache_dir) || !nzchar(cache_dir)) {
    cli::cli_abort("{.arg cache_dir} must be a single directory path.")
  }
  cache_dir
}

.dsi_map_json <- function(request) {
  tryCatch({
    response <- httr2::req_perform(request)
    body <- httr2::resp_body_json(response, simplifyVector = FALSE)
    if (!is.list(body)) stop("Unexpected JSON structure.")
    if (!is.null(body$error)) {
      msg <- paste("ArcGIS", body$error$code, body$error$message)
      stop(msg, call. = FALSE)
    }
    body
  }, error = function(e) {
    msg <- conditionMessage(e)
    cli::cli_warn(c("WHO boundary request failed.", "x" = "{msg}"))
    NULL
  })
}

.dsi_map_item <- function(source) {
  request <- .dsi_request(source$item_url) %>% httr2::req_url_query(f = "json")
  item <- .dsi_map_json(request)
  if (is.null(item)) cli::cli_abort("No WHO boundary item metadata was returned.")
  if (!identical(item$id, source$item_id) || !identical(item$access, "public")) {
    cli::cli_abort("The expected WHO boundary item is not publicly available.")
  }
  modified <- item$modified
  modified.at <- if (is.numeric(modified) && length(modified) == 1L && is.finite(modified)) {
    format(as.POSIXct(modified / 1000, origin = "1970-01-01", tz = "UTC"), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  } else NA_character_
  list(item_modified_at = modified.at, license = item$licenseInfo %||% NA_character_)
}

.dsi_map_read_geojson <- function(file) {
  # GDAL's default 200 MiB limit can reject a complete detailed ADM0
  # feature. Allow larger parser allocations while retaining a finite cap.
  if (is.na(Sys.getenv("OGR_GEOJSON_MAX_OBJ_SIZE", unset = NA_character_))) {
    Sys.setenv(OGR_GEOJSON_MAX_OBJ_SIZE = "512")
    on.exit(Sys.unsetenv("OGR_GEOJSON_MAX_OBJ_SIZE"), add = TRUE)
  }
  sf::st_read(file, quiet = TRUE, stringsAsFactors = FALSE)
}

.dsi_map_fetch_country <- function(code, source, item, spatial = FALSE) {
  cli::cli_inform("Downloading WHO ADM0 boundary for {.val {code}}.")
  query.url <- paste0(source$endpoint, "/query")
  where <- paste0("ISO_3_CODE = '", code, "'")
  ids <- .dsi_map_json(.dsi_request(query.url) %>%
    httr2::req_url_query(where = where, returnIdsOnly = "true", f = "json"))
  if (is.null(ids)) cli::cli_abort("Could not verify WHO boundary identifiers for {.val {code}}.")
  object.ids <- unlist(ids$objectIds, use.names = FALSE)
  context <- list(origin = "who_gis", stage = "download", endpoint = source$endpoint,
    item_id = source$item_id, object_id = object.ids)
  if (identical(ids$objectIds, list()) && is.character(ids$objectIdFieldName) &&
      length(ids$objectIdFieldName) == 1L && !is.na(ids$objectIdFieldName) && nzchar(ids$objectIdFieldName)) {
    .dsi_map_structure_abort(
      "WHO ADM0 returned no matching boundary feature. Supply complete sf boundaries for the requested areas.",
      code, "The identifier query returned zero features.", context, "missing_feature", "ArcGIS")
  }
  if (length(object.ids) != 1L || !is.numeric(object.ids) || !is.finite(object.ids) ||
      object.ids < 0 || object.ids != trunc(object.ids) || !is.character(ids$objectIdFieldName) ||
      length(ids$objectIdFieldName) != 1L || is.na(ids$objectIdFieldName) || !nzchar(ids$objectIdFieldName)) {
    cli::cli_abort("Expected exactly one WHO ADM0 feature for {.val {code}}; the identifier response was missing or ambiguous.")
  }
  file <- tempfile("dsir-boundary-", fileext = ".geojson")
  on.exit(unlink(file), add = TRUE)
  request <- .dsi_request(query.url) %>%
    httr2::req_url_query(where = where, objectIds = format(object.ids, scientific = FALSE),
      outFields = "*", returnGeometry = "true", outSR = 4326, f = "geojson") %>%
    httr2::req_timeout(120) %>%
    httr2::req_error(is_error = function(response) FALSE)
  # Stream large coordinates to disk instead of expanding them into R lists.
  context$query_url <- request$url
  response <- tryCatch(httr2::req_perform(request, path = file), error = identity)
  if (inherits(response, "error")) {
    .dsi_map_structure_abort("WHO ADM0 boundary download failed. Retry the request or supply complete sf boundaries.",
      code, conditionMessage(response), context, "transport_error", "HTTP")
  }
  context$http_status <- httr2::resp_status(response)
  context$content_type <- httr2::resp_content_type(response)
  context$download_bytes <- file.size(file)
  context$download_md5 <- unname(tools::md5sum(file))
  if (context$http_status != 200L) {
    .dsi_map_structure_abort("WHO ADM0 boundary download failed. Retry the request or supply complete sf boundaries.",
      code, paste("HTTP status", context$http_status), context, "http_error", "HTTP")
  }
  # ArcGIS can report a service error with HTTP 200. Only inspect small bodies
  # so detailed country geometries are still read directly from disk by GDAL.
  if (isTRUE(context$download_bytes <= 65536)) {
    body <- tryCatch(httr2::resp_body_json(response), error = function(e) NULL)
    if (is.list(body) && is.list(body$error)) {
      context$arcgis_code <- body$error$code
      message <- if (isTRUE(body$error$code == 429L)) {
        "WHO ADM0 boundary request was rate limited. Wait for the service's retry interval and try again."
      } else "WHO ADM0 service rejected the boundary request. Retry the request or supply complete sf boundaries."
      .dsi_map_structure_abort(message, code,
        paste(c(body$error$message, unlist(body$error$details, use.names = FALSE)), collapse = " "),
        context, "arcgis_error", "ArcGIS")
    }
  }
  reader.details <- character()
  data <- tryCatch(withCallingHandlers(.dsi_map_read_geojson(file), warning = function(w) {
    reader.details <<- c(reader.details, conditionMessage(w))
  }), error = identity)
  if (inherits(data, "error")) {
    .dsi_map_structure_abort("Could not read the WHO ADM0 boundary response as GeoJSON. Retry the request or supply complete sf boundaries.",
      code, paste(c(reader.details, conditionMessage(data)), collapse = "\n"), context, "read_error", "GDAL")
  }
  if (!inherits(data, "sf")) {
    .dsi_map_structure_abort("WHO ADM0 boundary response has no readable geometry column. Supply complete sf boundaries.",
      code, "GeoJSON did not yield an sf geometry column.", context, "missing_geometry", "GDAL")
  }
  if (nrow(data) != 1L || !ids$objectIdFieldName %in% names(data) ||
      !isTRUE(as.character(data[[ids$objectIdFieldName]]) == as.character(object.ids))) {
    .dsi_map_structure_abort("WHO boundary feature identifiers changed or the response was incomplete.",
      code, "Expected the one previously verified feature identifier.", context, "feature_mismatch")
  }
  # Preserve the raw extent for diagnostics even when topology fails.
  if (spatial && isTRUE(data$ISO_3_CODE == code) &&
      isTRUE(sf::st_crs(data) == sf::st_crs(4326))) {
    context$extent <- .dsi_map_extent(data)
  }
  data <- .dsi_map_select_boundaries(data, "ISO_3_CODE", code, source = context)
  if (!isTRUE(sf::st_crs(data) == sf::st_crs(4326))) {
    .dsi_map_structure_abort("Unexpected coordinate system in the WHO boundary response.",
      code, "Expected EPSG:4326.", context, "unexpected_crs")
  }
  list(schema_version = 1L, item_id = source$item_id, endpoint = source$endpoint,
    layer_id = source$layer_id, code = code, id_field = ids$objectIdFieldName,
    object_id = object.ids, data = data, retrieved_at = .dsi_timestamp(),
    validation = attr(data, "dsir_boundary_validation", exact = TRUE),
    item_modified_at = item$item_modified_at, license = item$license,
    download_md5 = context$download_md5, query = list(where = where,
      object_ids = object.ids, out_sr = 4326L), cache_hit = FALSE)
}

.dsi_map_read_cache <- function(file, code, source) {
  if (!file.exists(file)) return(NULL)
  tryCatch({
    record <- readRDS(file)
    required <- c("schema_version", "item_id", "endpoint", "layer_id", "code", "id_field",
      "object_id", "data", "retrieved_at", "item_modified_at", "license", "download_md5", "query", "cache_hit")
    if (!is.list(record) || !all(required %in% names(record)) || !identical(record$schema_version, 1L) ||
        !identical(record$item_id, source$item_id) || !identical(record$endpoint, source$endpoint) ||
        !identical(record$code, code) || !identical(record$layer_id, source$layer_id) ||
        !is.character(record$retrieved_at) || length(record$retrieved_at) != 1L ||
        is.na(record$retrieved_at) || !nzchar(record$retrieved_at) ||
        !is.character(record$download_md5) || length(record$download_md5) != 1L ||
        is.na(record$download_md5) || !grepl("^[a-f0-9]{32}$", record$download_md5) ||
        !is.list(record$query) || !is.character(record$license) || length(record$license) != 1L ||
        !is.character(record$item_modified_at) || length(record$item_modified_at) != 1L ||
        !inherits(record$data, "sf") || nrow(record$data) != 1L ||
        !is.character(record$id_field) || length(record$id_field) != 1L ||
        !record$id_field %in% names(record$data) ||
        !isTRUE(as.character(record$data[[record$id_field]]) == as.character(record$object_id))) {
      stop("Unrecognized or incomplete cache record.")
    }
    checked <- .dsi_map_select_boundaries(record$data, "ISO_3_CODE", code,
      source = list(origin = "who_gis", stage = "cache", endpoint = record$endpoint,
        item_id = record$item_id, object_id = record$object_id, download_md5 = record$download_md5))
    record$validation <- attr(checked, "dsir_boundary_validation", exact = TRUE)
    if (!isTRUE(sf::st_crs(record$data) == sf::st_crs(4326))) stop("Unexpected cache coordinate system.")
    record$cache_hit <- TRUE
    record
  }, error = function(e) {
    msg <- conditionMessage(e)
    cli::cli_warn(c("Ignoring an invalid WHO boundary cache for {.val {code}}.", "x" = "{msg}"),
      class = "dsir_map_cache_warning", diagnostics = e$diagnostics)
    NULL
  })
}

.dsi_map_write_cache <- function(record, file,
                                notice = "Map boundaries were downloaded but could not be cached.") {
  ok <- tryCatch({
    dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
    temporary <- tempfile("dsir-cache-", tmpdir = dirname(file), fileext = ".rds")
    on.exit(unlink(temporary), add = TRUE)
    saveRDS(record, temporary)
    if (!file.rename(temporary, file)) stop("Could not replace the cache file; the previous cache was retained.")
    TRUE
  }, error = function(e) {
    msg <- conditionMessage(e)
    cli::cli_warn(c("{notice}", "x" = "{msg}"))
    FALSE
  })
  invisible(ok)
}

.dsi_map_who_boundaries <- function(codes, download, cache_dir, refresh, update_interval) {
  cache_dir <- .dsi_map_cache_dir(cache_dir)
  source <- .dsi_map_source()
  files <- .dsi_map_files(cache_dir, source, "polygon", codes)
  records <- lapply(seq_along(codes), function(i) {
    if (refresh) NULL else .dsi_map_read_cache(files[[i]], codes[[i]], source)
  })
  if (is.null(update_interval)) {
    missing <- which(vapply(records, is.null, logical(1)))
    if (length(missing)) {
      .dsi_map_permission(download, codes[missing])
      item <- .dsi_map_item(source)
      for (i in missing) {
        records[[i]] <- .dsi_map_fetch_country(codes[[i]], source, item)
        .dsi_map_write_cache(records[[i]], files[[i]])
      }
    }
  } else {
    fetch <- function(codes, source, item) lapply(codes, .dsi_map_fetch_country, source = source, item = item)
    records <- .dsi_map_auto_update(records, files, codes, source, cache_dir, update_interval, fetch)
  }
  data <- do.call(rbind, lapply(records, `[[`, "data"))
  sources <- do.call(vctrs::vec_rbind, lapply(records, function(record) {
    tibble::tibble(iso3 = record$code, item_id = record$item_id, layer_id = record$layer_id,
      endpoint = record$endpoint, retrieved_at = record$retrieved_at,
      item_modified_at = record$item_modified_at, download_md5 = record$download_md5,
      cache_hit = record$cache_hit, license = record$license, query = list(record$query))
  }))
  if (!is.null(update_interval)) sources$layer_data_edited_at <- .dsi_map_layer_edit_times(records)
  list(data = data, metadata = list(origin = "who_gis", key = "ISO_3_CODE",
    countries = codes, crs = sf::st_crs(data)$wkt, sources = sources,
    validation = lapply(records, `[[`, "validation")))
}
