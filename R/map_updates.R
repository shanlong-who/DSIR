.dsi_map_check_time <- function() {
  as.numeric(as.POSIXct(.dsi_timestamp(), format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
}

.dsi_map_valid_revision <- function(x) {
  is.numeric(x) && length(x) == 1L && is.finite(x) && x > 0 && x == trunc(x)
}

.dsi_map_layer_revision <- function(source) {
  layer <- .dsi_map_json(.dsi_request(source$endpoint) %>% httr2::req_url_query(f = "json"))
  if (is.null(layer) || !identical(layer$serviceItemId, source$item_id) ||
      !isTRUE(layer$id == source$layer_id)) {
    cli::cli_abort("Could not verify the expected WHO ADM0 layer for the update check.")
  }
  revision <- if (is.list(layer$editingInfo)) layer$editingInfo$dataLastEditDate
  if (!.dsi_map_valid_revision(revision)) {
    cli::cli_abort("The WHO ADM0 layer did not return a valid data edit timestamp.")
  }
  as.double(revision)
}

.dsi_map_record_revisions <- function(records) {
  vapply(records, function(record) {
    revision <- record$layer_data_edit
    if (.dsi_map_valid_revision(revision)) as.double(revision) else NA_real_
  }, numeric(1))
}

.dsi_map_layer_edit_times <- function(records) {
  seconds <- .dsi_map_record_revisions(records) / 1000
  format(as.POSIXct(seconds, origin = "1970-01-01", tz = "UTC"),
    "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
}

.dsi_map_auto_update <- function(records, files, codes, source, cache_dir, interval,
                                 fetch, validate = invisible) {
  checkpoint <- .dsi_map_checkpoint(cache_dir, source)
  read.check <- if (file.exists(checkpoint)) {
    tryCatch(suppressWarnings(readRDS(checkpoint)), error = function(e) NULL)
  }
  now <- .dsi_map_check_time()
  revisions <- .dsi_map_record_revisions(records)
  if (is.list(read.check) && .dsi_map_valid_revision(read.check$revision) &&
      .dsi_map_valid_revision(read.check$checked_at) &&
      now >= read.check$checked_at && (now - read.check$checked_at) / 86400 < interval &&
      isTRUE(all(revisions == read.check$revision))) {
    return(records)
  }

  update <- tryCatch({
    revision <- .dsi_map_layer_revision(source)
    stale <- which(is.na(revisions) | revisions != revision)
    updated <- records
    if (length(stale)) {
      item <- .dsi_map_item(source)
      fresh <- fetch(codes[stale], source, item)
      updated[stale] <- lapply(fresh, function(record) {
        record$layer_data_edit <- revision
        record
      })
      validate(updated)
      if (.dsi_map_layer_revision(source) != revision) {
        cli::cli_abort("The WHO ADM0 layer changed during the download. Retry the update.")
      }
    }
    list(revision = revision, indices = stale, records = updated)
  }, error = function(e) {
    missing <- vapply(records, is.null, logical(1))
    if (any(missing)) {
      cli::cli_abort(c("WHO ADM0 automatic update failed and the cache is incomplete.",
        "x" = "No valid cached records for {.val {codes[missing]}}."), parent = e,
        class = c("dsir_map_update_error",
          if (inherits(e, "dsir_map_boundary_error")) "dsir_map_boundary_error"),
        diagnostics = e$diagnostics)
    }
    detail <- conditionMessage(e)
    cli::cli_warn(c("WHO ADM0 automatic update failed; using the previous validated cache.",
      "x" = "{detail}"), class = "dsir_map_update_warning", diagnostics = e$diagnostics)
    NULL
  })
  if (is.null(update)) return(records)
  for (i in update$indices) .dsi_map_write_cache(update$records[[i]], files[[i]])
  .dsi_map_write_cache(list(revision = update$revision, checked_at = .dsi_map_check_time()), checkpoint,
    notice = "Could not save the time of the WHO ADM0 update check.")
  update$records
}
