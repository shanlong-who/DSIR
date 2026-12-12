# Use the same layout and validation rules as dsir_map().
.dsi_map_checkpoint <- function(cache_dir, source) {
  file.path(cache_dir, paste0("who-adm0-", source$item_id, "-layer-check-v1.rds"))
}

.dsi_map_files <- function(cache_dir, source, type, codes = NULL) {
  prefix <- if (type == "point") "who-adm0-centres-" else "who-adm0-"
  folder <- file.path(cache_dir, paste0(prefix, source$item_id, "-v1"))
  if (is.null(codes)) return(folder)
  if (!length(codes)) return(character())
  file.path(folder, paste0(codes, ".rds"))
}

.dsi_map_codes <- function(iso3) {
  if (!is.character(iso3) || !length(iso3) || anyNA(iso3) || !is.null(dim(iso3)) ||
      any(!grepl("^[A-Za-z]{3}$", trimws(iso3)))) {
    cli::cli_abort("Supply one or more three-letter country or area codes in {.arg iso3}.")
  }
  unique(toupper(trimws(iso3)))
}

.dsi_map_check_sf <- function(type) {
  if (type == "polygon" && !requireNamespace("sf", quietly = TRUE)) {
    cli::cli_abort("Install {.pkg sf} to check WHO polygon boundaries.")
  }
}

#' Inspect the Local WHO Map Cache
#'
#' List and validate local map files without contacting WHO or changing files.
#' Polygon checks require the optional package `sf`. A valid record can still
#' be out of date. Use [dsir_map_status()] to check the live service.
#'
#' @param iso3 Optional three-letter country or area codes. If omitted, list
#'   existing records only. With codes, show missing records as well.
#' @param type Inspect `"polygon"`, `"point"` or `"both"` (default) caches.
#' @inheritParams dsir_map
#' @return A tibble with `iso3`, `type`, `status` (valid, invalid or missing),
#'   `valid`, UTC retrieval and layer edit times when known, local file size
#'   in bytes, file path and a diagnostic message. Invalid files stay in place.
#' @seealso [dsir_map()], [dsir_map_update()]
#' @export
#' @examples
#' dsir_map_cache("PHL", cache_dir = tempfile())
dsir_map_cache <- function(iso3 = NULL, type = c("both", "polygon", "point"),
                           cache_dir = NULL) {
  type <- match.arg(type)
  if (!is.null(iso3)) iso3 <- .dsi_map_codes(iso3)
  types <- if (type == "both") c("polygon", "point") else type
  cache_dir <- .dsi_map_cache_dir(cache_dir)
  source <- .dsi_map_source()
  inspect <- function(kind) {
    folder <- .dsi_map_files(cache_dir, source, kind)
    codes <- iso3 %||% sub("[.]rds$", "", list.files(folder, pattern = "^[A-Z]{3}[.]rds$"))
    files <- .dsi_map_files(cache_dir, source, kind, codes)
    present <- file.exists(files)
    if (any(present)) .dsi_map_check_sf(kind)
    out <- tibble::tibble(iso3 = codes, type = kind, status = "missing", valid = FALSE,
      retrieved_at = NA_character_, layer_data_edited_at = NA_character_,
      size_bytes = file.size(files), path = files, message = NA_character_)
    reader <- if (kind == "polygon") .dsi_map_read_cache else .dsi_map_read_centre
    for (i in which(present)) {
      record <- suppressWarnings(reader(files[i], codes[i], source))
      if (is.null(record)) {
        out$status[i] <- "invalid"
        out$message[i] <- "Local record failed validation."
      } else {
        out$status[i] <- "valid"
        out$valid[i] <- TRUE
        out$retrieved_at[i] <- record$retrieved_at
        out$layer_data_edited_at[i] <- .dsi_map_layer_edit_times(list(record))
      }
    }
    out
  }
  do.call(vctrs::vec_rbind, lapply(types, inspect))
}

#' Check Live WHO Map Data Without Changing the Cache
#'
#' Request and validate the current WHO ADM0 response for each code.
#' Calling this function explicitly requests network access. Detailed
#' polygons can be large and require `sf`. Local files and automatic check
#' times are untouched. Supply exactly one of `iso3` and `region`.
#'
#' @param iso3 One or more three-letter country or area codes. Case and
#'   surrounding spaces are normalized and duplicate codes are checked once.
#' @param type Request `"polygon"` boundaries (default), `"point"` centres
#'   or `"both"` for two rows per area, polygon first.
#' @param region A WHO region code (AFR, AMR, EMR, EUR, SEAR or WPR).
#'   Includes all countries and areas assigned to that region in [who_areas].
#' @param spatial For points, also download the detailed boundary and check
#'   the centre against its latitude and longitude ranges (default `TRUE`).
#'   Use `FALSE` with `type = "point"` for a light check without `sf`.
#' @details The check accounts for the date line. A centre between islands
#'   can be offshore. Passing this screen does not prove land containment.
#'   Even when topology fails, readable vertices can provide an extent.
#'   A missing or ambiguous extent leaves the position unverified.
#'   Use `type = "both"` to see the separate geometry diagnosis.
#' @return A tibble with code, type, status, UTC check time, issue and message.
#'   Status is `available`, `failed` or `review` (centre outside the extent).
#'   Point results include original longitude and latitude. `spatial_check`
#'   is `within_extent`, `outside_extent`, `unverified` or `not_checked`.
#'   A readable but unverified point retains status `available` with an issue.
#' @seealso [dsir_map_cache()], [dsir_map_update()], [dsir_map()]
#' @export
#' @examples
#' \dontrun{
#' dsir_map_status("PHL")
#' dsir_map_status(c("PHL", "LAO"), type = "point", spatial = FALSE)
#' audit <- dsir_map_status(region = "WPR", type = "both")
#' audit[!is.na(audit$issue), ]
#' }
dsir_map_status <- function(iso3 = NULL, type = c("polygon", "point", "both"),
                            region = NULL, spatial = TRUE) {
  type <- match.arg(type)
  .dsi_check_flag(spatial, "spatial")
  codes <- .dsi_map_scope(iso3, region)
  if (type == "polygon") return(.dsi_map_live(codes, type))
  if (type == "both" || spatial) {
    polygons <- .dsi_map_live(codes, "polygon", spatial = spatial)
  }
  points <- .dsi_map_live(codes, "point", spatial = TRUE)
  if (spatial) {
    points <- .dsi_map_screen(points, polygons)
    polygons$extent <- NULL
  }
  points$object_id <- NULL
  if (type == "point") return(points)
  rows <- vctrs::vec_rbind(polygons, points)
  rows[order(match(rows$iso3, codes), rows$type == "point"), ]
}

#' Refresh Selected WHO Map Files Without Plotting
#'
#' Explicitly download the selected WHO ADM0 records even if they are cached.
#' Use the same `cache_dir` as in [dsir_map()]. The default is the DSIR user
#' cache. Polygon downloads require `sf`. Use [dsir_map_status()] for a
#' live check without saving files.
#'
#' @inheritParams dsir_map_status iso3
#' @param type Update `"polygon"` boundaries (default) or `"point"` centres.
#' @inheritParams dsir_map
#' @details Valid replacements are saved separately by country after checking
#'   that the layer edit timestamp remained stable. A failed country keeps
#'   its previous file. A layer change during download prevents all writes.
#'   Inspect the returned status for each country before drawing an offline map.
#' @return A tibble with one row per code, type, status (`updated` or
#'   `failed`), check time in UTC, issue code and message. A failed update
#'   does not imply that the local copy is unusable. Check [dsir_map_cache()].
#' @export
#' @examples
#' \dontrun{
#' dsir_map_update("PHL")
#' dsir_map_update(c("PHL", "LAO"), type = "point")
#' }
dsir_map_update <- function(iso3, type = c("polygon", "point"), cache_dir = NULL) {
  .dsi_map_live(.dsi_map_codes(iso3), match.arg(type), .dsi_map_cache_dir(cache_dir))
}

.dsi_map_live <- function(codes, type, cache_dir = NULL, spatial = FALSE) {
  .dsi_map_check_sf(type)
  source <- .dsi_map_source()
  save <- !is.null(cache_dir)
  out <- tibble::tibble(iso3 = codes, type = type, status = "failed",
    checked_at = .dsi_timestamp(), issue = NA_character_, message = NA_character_)
  if (spatial && type == "polygon") out$extent <- vector("list", length(codes))
  if (spatial && type == "point") {
    out$longitude <- out$latitude <- out$object_id <- NA_real_
    out$spatial_check <- "not_checked"
  }
  setup <- tryCatch({
    if (save) revision <- .dsi_map_layer_revision(source)
    .dsi_map_item(source)
  }, error = identity)
  if (inherits(setup, "error")) {
    out$issue <- "metadata_error"
    out$message <- conditionMessage(setup)
    return(out)
  }
  records <- vector("list", length(codes))
  ids <- rep(NA_real_, length(codes))
  for (i in seq_along(codes)) {
    record <- tryCatch({
      if (type == "polygon") .dsi_map_fetch_country(codes[i], source, setup, spatial)
      else .dsi_map_fetch_centres(codes[i], source, setup)[[1L]]
    }, error = identity)
    if (inherits(record, "error")) {
      if (spatial && type == "polygon" && identical(record$diagnostics$issue, "invalid_geometry")) {
        out$extent[i] <- list(record$diagnostics$source$extent)
      }
      out$issue[i] <- record$diagnostics$issue %||%
        if (inherits(record, "dsir_map_boundary_error")) "invalid_boundary" else "request_failed"
      out$message[i] <- conditionMessage(record)
      next
    }
    ids[i] <- if (type == "point") record$row$OBJECTID else record$object_id
    if (spatial && type == "polygon") out$extent[i] <- list(record$validation$source$extent)
    if (spatial && type == "point") {
      out$object_id[i] <- ids[i]
      out$longitude[i] <- record$row$CENTER_LON
      out$latitude[i] <- record$row$CENTER_LAT
    }
    out$status[i] <- "available"
    if (save) {
      record$layer_data_edit <- revision
      records[[i]] <- record
    }
  }
  duplicates <- !is.na(ids) & (duplicated(ids) | duplicated(ids, fromLast = TRUE))
  out$status[duplicates] <- "failed"
  out$issue[duplicates] <- "duplicate_id"
  out$message[duplicates] <- "WHO returned the same feature identifier for different areas."
  ready <- which(out$status == "available")
  if (!save || !length(ready)) return(out)
  after <- tryCatch(.dsi_map_layer_revision(source), error = identity)
  if (!identical(revision, after)) {
    out$status[ready] <- "failed"
    out$issue[ready] <- "unconfirmed_revision"
    out$message[ready] <- if (inherits(after, "error")) conditionMessage(after) else
      "The WHO ADM0 layer changed during download. Retry the update."
    return(out)
  }
  files <- .dsi_map_files(cache_dir, source, type, codes)
  for (i in ready) {
    if (.dsi_map_write_cache(records[[i]], files[i])) {
      out$status[i] <- "updated"
    } else {
      out$status[i] <- "failed"
      out$issue[i] <- "write_failed"
      out$message[i] <- "The validated record could not be saved."
    }
  }
  if (any(out$status == "updated")) {
    .dsi_map_write_cache(list(revision = revision, checked_at = .dsi_map_check_time()),
      .dsi_map_checkpoint(cache_dir, source), "Could not save the time of the WHO ADM0 update check.")
  }
  out
}
