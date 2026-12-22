# Disk recovery is permitted only for known, transient transport errors.
.dsi_gho_transient <- function(reason = "temporary_html", retryable = TRUE) {
  signalCondition(structure(list(reason = reason, retryable = retryable),
                            class = c("dsir_gho_transport", "condition")))
  invisible(NULL)
}
.dsi_gho_http_error <- function(e) {
  if (!is.null(e$resp)) {
    code <- httr2::resp_status(e$resp)
    return(.dsi_gho_transient(paste0("http_", code),
      code %in% c(429, 500, 502, 503, 504)))
  }
  transient <- c("curl_error_operation_timedout", "curl_error_couldnt_resolve_host",
    "curl_error_couldnt_connect", "curl_error_recv_error", "curl_error_send_error",
    "curl_error_got_nothing", "curl_error_couldnt_resolve_proxy")
  while (inherits(e, "condition")) {
    if (inherits(e, transient)) return(.dsi_gho_transient(class(e)[1L]))
    e <- e$parent
  }
  .dsi_gho_transient("request_failed", FALSE)
}

.gho_cache_root <- function() file.path(tools::R_user_dir("DSIR", "cache"), "gho", "v1")

.gho_cache_config <- function(cache, cache_dir, max_age, on_failure, max_stale, backend) {
  if (!rlang::is_string(cache) || !cache %in% c("off", "prefer", "refresh", "only"))
    cli::cli_abort("Choose {.arg cache} from off, prefer, refresh or only.")
  if (!rlang::is_string(on_failure) || !on_failure %in% c("fail", "cache"))
    cli::cli_abort("Choose {.arg on_failure} from fail or cache.")
  if (cache == "off" && on_failure != "fail")
    cli::cli_abort("Enable {.arg cache} before requesting fallback.")
  valid <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 0
  if (!valid(max_age) || !valid(max_stale) || (on_failure == "cache" && max_stale < max_age))
    cli::cli_abort("Use nonnegative finite days. For recovery {.arg max_stale} must cover {.arg max_age}.")
  if (!identical(backend, "release")) backend <- .who_config(backend)$backend
  if (cache == "only" && backend == "auto")
    cli::cli_abort("Offline queries require a fixed {.arg backend} (xmart, legacy or release).")
  if (!is.null(cache_dir) && (!rlang::is_string(cache_dir) || !nzchar(trimws(cache_dir))))
    cli::cli_abort("Provide one non-empty {.arg cache_dir}.")
  if (cache != "off" && is.null(cache_dir))
    cache_dir <- .gho_cache_root()
  list(cache = cache, cache_dir = cache_dir, max_age = max_age,
       on_failure = on_failure, max_stale = max_stale, backend = backend)
}

.gho_cache_identity <- function(args, backend) {
  codes <- function(x) if (!is.null(x)) sort(unique(enc2utf8(unname(x))), method = "radix")
  dims <- args$dimensions
  if (length(dims)) dims <- lapply(dims[order(names(dims), method = "radix")], codes)
  type <- args$spatial_type
  if (is.null(type) && !is.null(args$area)) type <- "country"
  key <- list(version = if (backend == "xmart") 2L else 1L, source = "gho", backend = backend,
    origin = switch(backend, legacy = "https://ghoapi.azureedge.net",
      release = args$release, .who_config(backend)$base),
    indicator = enc2utf8(unname(args$indicator)), spatial_type = tolower(type),
    area = codes(args$area), year_from = as.integer(args$year_from),
    year_to = as.integer(args$year_to), dim1 = codes(args$dim1),
    dim2 = codes(args$dim2), dim3 = codes(args$dim3), dimensions = dims)
  # Keep existing range keys intact. Only non-contiguous sets need another field.
  if (!is.null(args[["year"]])) key$year <- sort(unique(as.integer(args[["year"]])))
  if (backend == "release" && args$release %in% names(.gho_release_pins))
    key$sha256 <- .gho_release_pins[[args$release]]
  key
}

.gho_cache_valid <- function(x, key) {
  meta <- attr(x, "dsir_metadata", exact = TRUE)
  is.data.frame(x) && identical(meta$kind, "observations") &&
    identical(meta$source, "gho") && isTRUE(meta$result$complete) &&
    identical(meta$result$status, if (nrow(x)) "success" else "empty") &&
    isTRUE(meta$result$rows == nrow(x)) &&
    identical(meta$query$actual_backend, key$backend) &&
    (key$backend != "release" || tryCatch({
      .dsi_check_release_record(meta, x)
      TRUE
    }, error = function(e) FALSE)) &&
    identical(.gho_cache_identity(meta$query, key$backend), key) &&
    identical(meta$sources$backend, key$backend) &&
    isTRUE(length(meta$sources$retrieved_at) == 1L && !is.na(meta$sources$retrieved_at)) &&
    (!nrow(x) || (all(c("Provider", "IndicatorCode") %in% names(x)) &&
       all(x$Provider %in% key$backend & x$IndicatorCode %in% key$indicator)))
}

.gho_cache_read <- function(path, key, warn = TRUE) {
  if (!file.exists(path)) return(NULL)
  tryCatch({
    file <- readRDS(path)
    if (!is.raw(file$payload) || !identical(file$sha256,
        digest::digest(file$payload, algo = "sha256", serialize = FALSE))) stop("checksum")
    record <- unserialize(file$payload)
    if (!identical(record$key, key) || !isTRUE(.gho_cache_valid(record$data, key)) ||
        !is.finite(record$started)) stop("identity")
    meta <- attr(record$data, "dsir_metadata")
    acquired <- as.POSIXct(meta$sources$retrieved_at, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    record$age <- as.numeric(difftime(Sys.time(), acquired, units = "days"))
    if (!is.finite(record$age) || record$age < 0) stop("clock")
    record
  }, error = function(e) {
    if (warn) cli::cli_warn("Ignoring an unreadable, inconsistent or future-dated GHO cache entry.",
                            class = "dsir_gho_cache_warning")
    NULL
  })
}

# Count both generations, excluding the file that publication will replace.
# Only the default cache has a budget. Never evict other queries or user files.
.gho_cache_budget <- function(path, tmp, rotate, limit = 256 * 1024^2) {
  entries <- list.files(dirname(path), pattern = "^[a-f0-9]{64}\\.rds(\\.previous)?$")
  replaced <- if (rotate) paste0(basename(path), ".previous") else basename(path)
  kept <- file.path(dirname(path), setdiff(entries, replaced))
  total <- sum(file.size(c(kept, tmp)))
  if (!is.finite(total) || total > limit)
    stop("Default cache limit reached (256 MiB per backend). Choose another cache_dir.")
  invisible(total)
}

# Readers see one committed file. A previous generation is never selected
# automatically, even if the latest response is empty.
.gho_cache_write <- function(path, record) {
  dir <- dirname(path)
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile("gho-", tmpdir = dir)
  backup <- tempfile("previous-", tmpdir = dir)
  on.exit(unlink(c(tmp, backup)), add = TRUE)
  tryCatch({
    if (!dir.exists(dir)) stop("directory unavailable")
    payload <- serialize(record, NULL, version = 3L)
    saveRDS(list(payload = payload, sha256 = digest::digest(payload, algo = "sha256",
      serialize = FALSE)), tmp)
    if (is.null(.gho_cache_read(tmp, record$key, FALSE))) stop("readback failed")
    managed <- identical(normalizePath(dir, winslash = "/", mustWork = TRUE),
      normalizePath(file.path(.gho_cache_root(), record$key$backend),
                    winslash = "/", mustWork = FALSE))
    # Serialize budget checks across different keys in the default directory.
    guard <- if (managed) file.path(dir, ".budget.lock") else paste0(path, ".lock")
    lock <- filelock::lock(guard, timeout = 1000)
    if (is.null(lock)) stop("another writer holds this entry")
    on.exit(filelock::unlock(lock), add = TRUE)
    previous <- .gho_cache_read(path, record$key, FALSE)
    if (managed) .gho_cache_budget(path, tmp, !is.null(previous) && previous$started < record$started)
    if (!is.null(previous)) {
      if (previous$started > record$started) stop("a newer request was already saved")
      if (previous$started < record$started &&
          (!file.copy(path, backup) || !file.rename(backup, paste0(path, ".previous"))))
        stop("could not preserve previous record")
    }
    if (!file.rename(tmp, path)) stop("could not publish new record")
    TRUE
  }, error = function(e) {
    msg <- conditionMessage(e)
    cli::cli_warn(c("GHO data are available but the cache was not updated.", x = "{msg}"),
      class = "dsir_gho_cache_warning")
    FALSE
  })
}

.gho_cache_failure <- function(args, requested, selection, reason, offline = FALSE) {
  backend <- selection$backend
  args$requested_backend <- requested
  args$actual_backend <- backend
  args$fallback_reason <- selection$fallback_reason
  if (requested == "auto") {
    args$policy_id <- .gho_policy_id()
    args$policy_reason <- selection$policy_reason
  }
  out <- .dsi_record(tibble::tibble(Provider = character()), "gho", backend, NA_character_,
    "observations", args, status = "failed", complete = FALSE, record_count = NA_real_,
    retrieval_status = "not_retrieved")
  attr(out, "dsir_metadata")$delivery <- list(mode = "miss", reason = reason)
  attr(out, "dsir_metadata")$refresh <- list(status = if (offline) "not_attempted" else "failed",
    reason = reason)
  out
}

.gho_cache_replay <- function(record, mode, path, config, selection, check, reason = NULL) {
  out <- .dsi_cached_metadata(record$data)
  meta <- attr(out, "dsir_metadata")
  meta$delivery <- list(mode = mode, age_days = record$age, delivered_at = .dsi_timestamp(),
    requested_backend = config$backend, fallback_reason = selection$fallback_reason,
    expired = record$age > config$max_age, size_bytes = file.size(path),
    cache_key = basename(path), persisted = TRUE, label = record$label,
    label_origin = record$label_origin)
  if (config$backend == "auto") {
    meta$delivery$policy_id <- .gho_policy_id()
    meta$delivery$policy_reason <- selection$policy_reason
  }
  meta$refresh <- if (mode == "fallback") {
    list(status = "failed", reason = reason, attempted_at = .dsi_timestamp())
  } else list(status = "not_attempted")
  if (!is.null(meta$freshness)) meta$freshness$historical <- TRUE
  if (check && mode == "offline") {
    meta$freshness <- list(status = "unverified", reason = "offline",
      previous = meta$freshness)
    cli::cli_warn("Offline mode cannot verify the current official release.")
  }
  attr(out, "dsir_metadata") <- meta
  if (mode == "fallback" || meta$delivery$expired) {
    age <- round(record$age, 2L)
    date <- meta$sources$retrieved_at
    cli::cli_warn("Using the {selection$backend} cache acquired {date} ({age} days old). Check delivery and refresh metadata.",
                  class = "dsir_gho_cache_warning")
  }
  if (check && mode != "offline") {
    out <- .dsi_gho_check_freshness(out)
    verification <- attr(out, "dsir_metadata")$freshness
    if (mode == "cache" && verification$status %in% c("verified", "mismatch")) {
      attr(record$data, "dsir_metadata")$freshness <- verification
      attr(out, "dsir_metadata")$delivery$check_saved <- .gho_cache_write(path, record)
    }
  }
  out
}

.gho_cache_fetch <- function(args, config, check) {
  .who_auto_validate("data", args)
  if (length(args$indicator) != 1L) cli::cli_abort("Supply one indicator code.")
  requested <- config$backend
  selection <- if (requested == "auto") .who_auto_select("data", args) else
    list(backend = requested, ready = TRUE)
  if (!selection$ready)
    return(.gho_cache_failure(args, requested, selection, "selection_failed"))
  backend <- selection$backend
  if (backend == "legacy" && !is.null(args$dimensions))
    cli::cli_abort("Named dimensions require the xMart backend.")
  key <- .gho_cache_identity(args, backend)
  hash <- digest::digest(key, algo = "sha256", serializeVersion = 2)
  path <- file.path(config$cache_dir, backend, paste0(hash, ".rds"))
  record <- .gho_cache_read(path, key)
  if (!is.null(record) && !is.null(selection$route)) {
    old <- attr(record$data, "dsir_metadata")$sources$query[[1L]]
    table <- attr(record$data, "who_provenance")$table
    if (!identical(table, selection$route$path) ||
        !identical(as.character(old$provider_indicator), selection$route$id)) record <- NULL
  }
  if (backend == "xmart" && !is.null(record) &&
      nrow(record$data) > getOption("DSIR.who_max_rows", 1000000L)) record <- NULL
  current <- !is.null(record) && record$age <= config$max_age
  recover <- config$on_failure == "cache" && !is.null(record) && record$age <= config$max_stale
  if (config$cache == "only") {
    if (current || recover)
      return(.gho_cache_replay(record, "offline", path, config, selection, check))
    reason <- if (is.null(record)) "no_matching_record" else "expired"
    cli::cli_warn("No usable offline GHO record ({reason}). No network request was made.",
                  class = "dsir_gho_cache_warning")
    return(.gho_cache_failure(args, requested, selection, reason, TRUE))
  }
  if (config$cache == "prefer" && current)
    return(.gho_cache_replay(record, "cache", path, config, selection, check))

  started <- Sys.time()
  transport <- NULL
  x <- withCallingHandlers(
    if (requested == "release") .gho_release_fetch(args) else
      do.call(.who_gho, c(list(operation = "data", backend = requested, .selection = selection), args)),
    dsir_gho_transport = function(event) {
      if (is.null(transport) || isTRUE(transport$retryable)) transport <<- event
    })
  meta <- attr(x, "dsir_metadata")
  details <- list(attempted_at = .dsi_timestamp_utc(started))
  if (!isTRUE(.gho_cache_valid(x, key))) {
    reason <- transport$reason %||% meta$result$status
    if (recover && isTRUE(transport$retryable) && !identical(meta$result$status, "invalid")) {
      # Retry delays can cross the age limit or allow a second writer to
      # commit a newer, possibly empty result. Never revive the old copy.
      current_record <- .gho_cache_read(path, key)
      if (!is.null(current_record) && identical(current_record$started, record$started) &&
          current_record$age <= config$max_stale) {
        return(.gho_cache_replay(current_record, "fallback", path, config, selection, check, reason))
      }
    }
    meta$refresh <- c(details, list(status = "failed", reason = reason))
    meta$delivery <- list(mode = "miss", persisted = FALSE)
    if (isTRUE(meta$result$complete)) {
      cli::cli_warn("GHO cache identity could not be confirmed. No data were saved.")
      return(.gho_cache_failure(args, requested, selection, "identity_failed"))
    }
    attr(x, "dsir_metadata") <- meta
    if (check) x <- .dsi_gho_check_freshness(x)
    return(x)
  }
  if (check) x <- .dsi_gho_check_freshness(x)
  .gho_cache_store(x, path, key, as.numeric(started), details, record)
}

.gho_cache_store <- function(x, path, key, started, details, previous) {
  meta <- attr(x, "dsir_metadata")
  prior <- previous$data
  lost <- character()
  if (nrow(x) && !is.null(prior) && nrow(prior)) {
    cells <- function(d) unique(paste(d$SpatialDim, d$TimeDim, sep = "/"))
    lost <- setdiff(cells(prior), cells(x))
    if (length(lost)) cli::cli_warn("The GHO refresh lost {length(lost)} area-period combinations. Review the coverage change.")
  }
  label <- NULL
  origin <- NULL
  if (!"IndicatorName" %in% names(x) && nrow(x)) {
    catalog <- DSIR::gho_catalog
    keep <- catalog$backend == key$backend & catalog$IndicatorCode == key$indicator
    label <- catalog$IndicatorName[which(keep)[1L]]
    origin <- if (is.na(label)) "unknown" else "bundled_catalog"
    if (is.na(label)) cli::cli_warn("The cached observation has no matching bundled indicator name.")
  }
  meta$validation <- list(count_verified = switch(key$backend, release = NA,
    legacy = isTRUE(meta$sources$query[[1L]]$count_verified), xmart = TRUE),
    lost_area_periods = lost, identity_checked = TRUE)
  attr(x, "dsir_metadata") <- meta
  record <- list(key = key, data = x, started = started, label = label, label_origin = origin)
  saved <- .gho_cache_write(path, record)
  meta$delivery <- list(mode = "live", persisted = saved, cache_key = basename(path),
    size_bytes = if (saved) file.size(path) else NA_real_, label = label, label_origin = origin)
  meta$refresh <- c(details, list(status = "success"))
  attr(x, "dsir_metadata") <- meta
  x
}
