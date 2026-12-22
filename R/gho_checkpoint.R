# Each run stores complete indicators independently of the observation cache.
.gho_checkpoint_active <- new.env(parent = emptyenv())

.gho_checkpoint_lock <- function(path, resume) {
  if (!rlang::is_string(path) || !nzchar(trimws(path))) {
    cli::cli_abort("{.arg checkpoint} must be a directory path.")
  }
  if (!dir.exists(path) &&
      (resume || !dir.create(path, recursive = TRUE, showWarnings = FALSE))) {
    cli::cli_abort("Cannot access checkpoint directory {.file {path}}.")
  }
  if (!resume && length(setdiff(list.files(path, all.files = TRUE, no.. = TRUE), ".dsir.lock"))) {
    cli::cli_abort("Use an empty checkpoint directory or set {.code resume = TRUE}.")
  }
  if (resume && !file.exists(file.path(path, "manifest.rds"))) {
    cli::cli_abort("No checkpoint manifest at {.file {path}}.")
  }
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  # OS file locks may be reentrant within a single R process.
  if (!is.null(.gho_checkpoint_active[[path]])) {
    cli::cli_abort("A writer already holds checkpoint {.file {path}}.")
  }
  lock <- filelock::lock(file.path(path, ".dsir.lock"), timeout = 0)
  if (is.null(lock)) cli::cli_abort("A writer already holds checkpoint {.file {path}}.")
  .gho_checkpoint_active[[path]] <- TRUE
  function() {
    .gho_checkpoint_active[[path]] <- NULL
    filelock::unlock(lock)
  }
}

.gho_checkpoint_read <- function(path) {
  # Hash the bytes, avoiding changes in R's serialization of materialized data.
  envelope <- readRDS(path)
  if (!is.list(envelope) || !is.raw(envelope$payload) ||
      !identical(envelope$sha256, digest::digest(envelope$payload, "sha256", serialize = FALSE))) {
    cli::cli_abort("Invalid checkpoint checksum for {.file {path}}.")
  }
  unserialize(envelope$payload)
}

.gho_checkpoint_write <- function(value, path) {
  candidate <- tempfile(".dsir-", tmpdir = dirname(path))
  on.exit(unlink(candidate), add = TRUE)
  payload <- serialize(value, NULL, version = 3)
  saveRDS(list(payload = payload, sha256 = digest::digest(payload, "sha256", serialize = FALSE)),
          candidate, compress = FALSE)
  .gho_checkpoint_read(candidate)
  if (!file.rename(candidate, path)) {
    cli::cli_abort("Could not commit checkpoint {.file {path}}.")
  }
  invisible(TRUE)
}

.gho_checkpoint_open <- function(path, codes, selection, resume) {
  manifest <- file.path(path, "manifest.rds")
  # Normalize set-valued filters only. The order of the inventory matters.
  scope <- selection
  for (key in c("area", "dim1", "dim2", "dim3")) {
    if (!is.null(scope[[key]])) scope[[key]] <- sort(unique(unname(scope[[key]])), method = "radix")
  }
  if (length(scope$dimensions)) scope$dimensions <- .dsi_snapshot_scope(scope$dimensions)
  for (key in c("year_from", "year_to", "year")) {
    if (!is.null(scope[[key]])) scope[[key]] <- sort(unique(as.integer(scope[[key]])))
  }
  if (scope$backend %in% c("xmart", "auto")) {
    scope$origin <- .who_config(scope$backend)$base
    if (is.null(scope$source)) scope$published_only <- TRUE
  }
  if (scope$backend == "auto") scope$policy_id <- .gho_policy_id()
  if (scope$backend == "release") scope$sha256 <- .gho_release_pins[[scope$release]]
  request <- list(version = 1L, codes = codes, scope = scope)
  paths <- file.path(path, sprintf("item-%06d.rds", seq_along(codes)))
  records <- stats::setNames(vector("list", length(codes)), codes)
  if (resume) {
    job <- .gho_checkpoint_read(manifest)
    if (!is.list(job) || !identical(job$request, request) ||
        !rlang::is_string(job$id) || length(job$state) != length(codes)) {
      cli::cli_abort("Use the original codes, order, filters, backend and cache settings to resume.")
    }
    # A crash between item commit and manifest update leaves a valid item.
    # Check its identity and restore it even if the manifest says running.
    for (i in which(file.exists(paths))) {
      saved <- tryCatch(suppressWarnings(.gho_checkpoint_read(paths[i])), error = function(e) NULL)
      if (!is.list(saved) || !identical(saved$id, job$id) ||
          !identical(saved$code, codes[i]) || !is.list(saved$record) ||
          !identical(saved$record$status$code, codes[i])) {
        code <- codes[i]
        cli::cli_warn("Ignoring a damaged or mismatched checkpoint item for {.val {code}}.")
        next
      }
      records[[i]] <- saved$record
    }
    job$state[job$state == "running"] <- "interrupted"
    job$state[job$state == "completed" & !lengths(records)] <- "pending"
    job$state[lengths(records) > 0L] <- "completed"
  } else {
    if (length(setdiff(list.files(path, all.files = TRUE, no.. = TRUE), ".dsir.lock"))) {
      cli::cli_abort("Use an empty checkpoint directory or set {.code resume = TRUE}.")
    }
    job <- list(id = digest::digest(list(request, Sys.time(), Sys.getpid()), "sha256"),
                started_at = .dsi_timestamp(), request = request, state = rep("pending", length(codes)))
  }
  .gho_checkpoint_write(job, manifest)
  list(job = job, manifest = manifest, paths = paths, records = records)
}

.gho_checkpoint_save <- function(cp, i, record = NULL) {
  if (is.null(record)) {
    cp$job$state[i] <- "running"
  } else {
    saved <- list(id = cp$job$id, code = cp$job$request$codes[i], record = record)
    .gho_checkpoint_write(saved, cp$paths[i])
    cp$job$state[i] <- "completed"
  }
  .gho_checkpoint_write(cp$job, cp$manifest)
  cp
}
