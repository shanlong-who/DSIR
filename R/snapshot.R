#' Snapshot an Expensive Expression to a Local File
#'
#' Evaluates an expression — typically an API pull such as a
#' [gho_data()] / [gho_clean()] pipeline — and saves the result to an
#' `.rds` file. On later calls, the saved snapshot is read back instead
#' of re-evaluating the expression, so analyses re-run reproducibly and
#' offline once the data have been fetched.
#'
#' @details
#' The decision logic is:
#'
#' 1. If `file` exists, `refresh = FALSE`, and the snapshot is younger
#'    than `max_age` days, the snapshot is read and returned. `expr` is
#'    **not** evaluated.
#' 2. Otherwise `expr` is evaluated. A usable result is saved and returned.
#'    A confirmed, complete empty DSIR response supersedes any earlier rows.
#' 3. For ordinary R objects, `NULL`, a zero-row data frame or an empty list
#'    triggers a warning. The previous snapshot is returned when available,
#'    otherwise the empty result is returned. No file is written.
#'
#' A failed, incomplete or fallback-dependent DSIR refresh returns the
#' attempted result with a warning and leaves the file unchanged. Inspect
#' [dsir_metadata()] or the batch status before using it. Pass the entire
#' [gho_download()] batch so that pending and failed items can be detected.
#' The combined table alone has no record of omitted indicators.
#'
#' `snapshot()` deliberately does **not** invent file names, manage a
#' cache directory, or hash arguments: you choose the path, so a project
#' can use a fixed name (`data/indicators.rds`) or a dated one, and the
#' file is plain `saveRDS()` output readable without DSIR.
#'
#' To force a re-fetch, pass `refresh = TRUE` (or delete the file).
#'
#' @param expr An expression producing the object to snapshot. Evaluated
#'   lazily — only when no usable snapshot exists (see Details).
#' @param file Path of the snapshot file (conventionally `.rds`). Read
#'   with [readRDS()] and written with [saveRDS()].
#' @param refresh Logical. Re-evaluate `expr` even if a snapshot exists?
#'   Default `FALSE`.
#' @param max_age Numeric. Maximum acceptable snapshot age in **days**;
#'   an older snapshot triggers re-evaluation as if `refresh = TRUE`.
#'   Default `Inf` (a snapshot never expires).
#'
#' @return The snapshotted object: either the value of `expr` or the
#'   contents of `file`, per the logic above. A message states which of
#'   the two was used.
#' @seealso [gho_data()], [sdg_data()], [bind_indicators()] — the
#'   typical producers of snapshotted objects.
#' @export
#'
#' @examples
#' path <- tempfile(fileext = ".rds")
#'
#' # First call evaluates the expression and writes the snapshot
#' x <- snapshot(data.frame(a = 1:3), path)
#'
#' # Second call reads the snapshot; the expression is not evaluated
#' y <- snapshot(stop("not evaluated"), path)
#' identical(x, y)
#'
#' # Force a refresh
#' z <- snapshot(data.frame(a = 1:5), path, refresh = TRUE)
#' nrow(z)
#'
#' unlink(path)
#' \donttest{
#' # Typical use: pin an API pull for a reproducible report
#' ncd <- snapshot(
#'   gho_clean(gho_data("NCDMORT3070", "country", wpro_cty)),
#'   file.path(tempdir(), "ncdmort3070.rds")
#' )
#' }
snapshot <- function(expr, file, refresh = FALSE, max_age = Inf) {
  # ── Input validation ──────────────────────────────────────────
  if (!is.character(file) || length(file) != 1L || is.na(file) ||
      !nzchar(file)) {
    cli::cli_abort("{.arg file} must be a single, non-empty file path.")
  }
  if (!isTRUE(refresh) && !isFALSE(refresh)) {
    cli::cli_abort("{.arg refresh} must be a single logical value.")
  }
  if (!is.numeric(max_age) || length(max_age) != 1L || is.na(max_age) ||
      max_age <= 0) {
    cli::cli_abort("{.arg max_age} must be a single positive number of days.")
  }

  # ── Use the snapshot when allowed ─────────────────────────────
  has_snapshot <- file.exists(file)
  if (has_snapshot && !refresh) {
    age_days <- as.numeric(
      difftime(Sys.time(), file.mtime(file), units = "days")
    )
    if (age_days <= max_age) {
      cli::cli_inform(
        "Using snapshot {.file {file}} (saved {format(file.mtime(file))})."
      )
      return(readRDS(file))
    }
    cli::cli_inform(
      "Snapshot {.file {file}} is {round(age_days, 1)} days old \\
      (> {max_age}); re-evaluating."
    )
  }

  # ── Evaluate (lazy promise forced here) ───────────────────────
  obj <- expr

  # Preserve failed attempts for diagnosis without publishing them as fresh.
  metadata <- attr(obj, "dsir_metadata", exact = TRUE)
  if (.dsi_snapshot_blocked(metadata) ||
      (inherits(obj, "gho_batch") && !.dsi_snapshot_batch_ready(obj))) {
    cli::cli_warn(c(
      "Incomplete DSIR result or unsuccessful refresh; snapshot not updated.",
      "i" = "Returning the attempted result. Inspect its metadata or batch status."
    ))
    return(obj)
  }
  confirmed_empty <- is.data.frame(obj) && is.list(metadata) && isTRUE(metadata$result$complete) &&
    identical(metadata$result$status, "empty") && isTRUE(metadata$result$rows == 0)
  if (!confirmed_empty && .is_empty_result(obj)) {
    if (has_snapshot) {
      cli::cli_warn(c(
        "The expression returned an empty result; snapshot not updated.",
        "i" = "Returning the existing snapshot {.file {file}} \\
        (saved {format(file.mtime(file))})."
      ))
      return(readRDS(file))
    }
    cli::cli_warn(
      "The expression returned an empty result; no snapshot written."
    )
    return(obj)
  }

  # ── Write and return ──────────────────────────────────────────
  .dsi_snapshot_write(obj, file, overwrite = has_snapshot)
  cli::cli_inform("Snapshot written to {.file {file}}.")
  obj
}

.dsi_snapshot_blocked <- function(metadata) {
  if (!is.list(metadata)) return(FALSE)
  isFALSE(metadata$result$complete) ||
    any(metadata$result$status %in% c("failed", "invalid", "incomplete", "partial")) ||
    identical(metadata$delivery$mode, "fallback") || identical(metadata$refresh$status, "failed")
}

.dsi_snapshot_batch_ready <- function(batch) {
  status <- batch$status
  if (!is.data.frame(status) || !nrow(status) ||
      !all(c("code", "status") %in% names(status)) ||
      anyNA(status$code) || anyDuplicated(status$code) ||
      !identical(unname(status$code), names(batch$items)) ||
      !all(status$status %in% c("success", "empty", "status_only")) ||
      isFALSE(batch$checkpoint$durable)) return(FALSE)
  if ("progress" %in% names(status) && !all(status$progress %in% "completed")) return(FALSE)
  if ("delivery" %in% names(status) && any(status$delivery %in% "fallback")) return(FALSE)
  if ("refresh" %in% names(status) && any(status$refresh %in% "failed")) return(FALSE)
  all(vapply(batch$items, function(item) {
    is.data.frame(item) && !.dsi_snapshot_blocked(attr(item, "dsir_metadata", exact = TRUE))
  }, logical(1)))
}

# Close and read the candidate before replacing a published RDS file.
.dsi_snapshot_write <- function(obj, file, overwrite) {
  parent <- dirname(file)
  if (!dir.exists(parent) && !dir.create(parent, recursive = TRUE, showWarnings = FALSE)) {
    cli::cli_abort("Cannot create snapshot directory {.file {parent}}.")
  }
  candidate <- tempfile(".dsir-snapshot-", tmpdir = parent, fileext = ".rds")
  on.exit(unlink(candidate), add = TRUE)
  saveRDS(obj, candidate)
  invisible(readRDS(candidate))
  if (!overwrite && file.exists(file)) {
    cli::cli_abort("Snapshot file already exists. Choose another path.")
  }
  if (!file.rename(candidate, file)) {
    cli::cli_abort("Could not publish snapshot {.file {file}}. Any existing file was retained.")
  }
  invisible(NULL)
}


# Ordinary R objects lack the recorded outcome of a DSIR acquisition.
.is_empty_result <- function(obj) {
  is.null(obj) ||
    (is.data.frame(obj) && nrow(obj) == 0L) ||
    (is.list(obj) && !is.data.frame(obj) && length(obj) == 0L)
}
