#' Compare Target Decisions Under Alternative Projection Scenarios
#'
#' Repeat [dsir_project()] and [dsir_assess()] for one data edition and
#' one target. Compare every alternative with the first scenario. Count
#' changes of decision separately from gains and losses of usable series.
#'
#' @inheritParams dsir_trend
#' @param target One [dsir_target()] definition. Its year and direction
#'   apply to every scenario.
#' @param scenarios A named list of at least two lists with distinct labels.
#'   The first is the reference. Each list may override `start`, `end`,
#'   `method`, `scale`, `bounds`, `anchor`, `worsening` or `rate`. Use
#'   `list()` to keep all shared settings.
#' @param ... Named arguments shared by all scenarios. Supply the settings
#'   above and any common `unit` and `edition` as in [dsir_project()].
#'   For printing, additional arguments passed to the summary tibble.
#' @param x A sensitivity analysis to print.
#'
#' @details
#' A series is eligible when its decision at the deadline is known. Only
#' series with two known decisions contribute to the paired denominator.
#' A decision changes when the unrounded value moves to the opposite side
#' of the target rule. A change in current attainment alone does not count.
#' The comparison is pairwise, so the denominator may differ by alternative.
#'
#' Use full argument names. An explicit `NULL` in a scenario resets a
#' nullable setting, for example `rate = NULL` to use the estimated slope.
#' Keep the units and group keys fixed. Choose windows and assumptions
#' before interpreting the results. These deterministic comparisons provide
#' no probabilities of attainment. Use [dsir_compare()] for data revisions.
#'
#' @return A `dsir_sensitivity` list. `summary` has one row per alternative,
#'   including the total series, `paired`, `changed`, `gained`, `lost`,
#'   `neither`, `newly_met` and `newly_missed` counts. The last two split
#'   the changed decisions by direction. `results` has one row per series
#'   and alternative with both projections, statuses and deadline decisions.
#'   Its `eligibility` is `paired`, `gained`, `lost` or `neither`. The
#'   logical `changed` is missing for unpaired series. `assessments` holds
#'   the complete assessments, including diagnostics. `settings` records
#'   the resolved settings for each scenario. `target` and `by` retain the
#'   common definition and keys. Printing shows the summary and returns
#'   the analysis invisibly.
#' @export
#' @examples
#' x <- data.frame(iso3 = rep(c("AAA", "BBB"), c(3, 2)),
#'                 year = c(2015, 2020, 2025, 2020, 2025),
#'                 value_num = c(65, 89, 85, 73, 81))
#' goal <- dsir_target(value = 90, direction = "higher", unit = "percent")
#' s <- dsir_sensitivity(
#'   x, goal, list(main = list(start = 2015), recent = list(start = 2020),
#'                 flat = list(method = "constant")),
#'   by = "iso3", end = 2025, scale = "logit", bounds = c(0, 100),
#'   unit = "percent"
#' )
#' s$summary
#' s$results
dsir_sensitivity <- function(data, target, scenarios, by = NULL, year = "year",
                             value = "value_num", ...) {
  if (!is.data.frame(data)) cli::cli_abort("Supply one annual data frame.")
  if (!inherits(target, "dsir_target")) cli::cli_abort("Supply a {.fn dsir_target} definition.")
  named <- function(x) {
    labels <- names(x)
    is.list(x) && !is.data.frame(x) && !is.null(labels) && !anyNA(labels) &&
      all(nzchar(trimws(labels))) && !anyDuplicated(trimws(labels))
  }
  if (!named(scenarios) || length(scenarios) < 2L) {
    cli::cli_abort("Supply at least two scenarios with distinct, non-empty names.")
  }
  options <- c("start", "end", "method", "scale", "bounds", "anchor", "worsening", "rate")
  shared <- list(...)
  if (length(shared) && (!named(shared) ||
      !all(names(shared) %in% c(options, "unit", "edition")))) {
    cli::cli_abort("Use unique, full names for shared projection settings.")
  }
  fixed <- list(data = data, by = by, year = year, value = value,
                to = target$year, direction = target$direction)
  fits <- lapply(names(scenarios), function(label) {
    override <- scenarios[[label]]
    if (!is.list(override) || is.data.frame(override) || is.null(override) ||
        (length(override) && (!named(override) || !all(names(override) %in% options)))) {
      cli::cli_abort("Scenario {.val {label}} must be a list of allowed, uniquely named projection settings.")
    }
    args <- shared
    if (length(override)) args[names(override)] <- override
    projection <- do.call(dsir_project, c(fixed, args), quote = TRUE)
    dsir_assess(projection, target)
  })
  names(fits) <- names(scenarios)
  keys <- fits[[1L]]$by
  reference <- fits[[1L]]$results
  reserved <- c("reference", "scenario", "reference_projected", "reference_status",
                "reference_met", "eligibility", "changed")
  if (any(keys %in% reserved)) cli::cli_abort("Rename grouping fields that conflict with sensitivity results.")

  contrasts <- lapply(names(fits)[-1L], function(label) {
    other <- fits[[label]]$results
    pos <- .dsi_cmp_match(reference, other, keys)
    r <- reference[keys]
    r$reference <- names(fits)[1L]
    r$scenario <- label
    r$reference_projected <- reference$projected
    r$projected <- other$projected[pos]
    r$reference_status <- reference$status
    r$status <- other$status[pos]
    r$reference_met <- reference$projected_met
    r$projected_met <- other$projected_met[pos]
    left <- !is.na(r$reference_met)
    right <- !is.na(r$projected_met)
    r$eligibility <- ifelse(left, ifelse(right, "paired", "lost"),
                            ifelse(right, "gained", "neither"))
    r$changed <- r$reference_met != r$projected_met
    counts <- tibble::tibble(
      reference = names(fits)[1L], scenario = label, total = nrow(r),
      paired = sum(left & right), changed = sum(r$changed, na.rm = TRUE),
      gained = sum(!left & right), lost = sum(left & !right), neither = sum(!left & !right),
      newly_met = sum(!r$reference_met & r$projected_met, na.rm = TRUE),
      newly_missed = sum(r$reference_met & !r$projected_met, na.rm = TRUE)
    )
    list(results = r, summary = counts)
  })
  fields <- c(options, "unit", "edition", "to", "direction")
  settings <- lapply(fits, function(x) x$metadata[fields])
  structure(list(results = vctrs::vec_rbind(!!!lapply(contrasts, "[[", "results")),
                 summary = vctrs::vec_rbind(!!!lapply(contrasts, "[[", "summary")),
                 assessments = fits, settings = settings, target = target, by = keys),
            class = "dsir_sensitivity")
}

#' @rdname dsir_sensitivity
#' @export
print.dsir_sensitivity <- function(x, ...) {
  print(x$summary, ...)
  invisible(x)
}
