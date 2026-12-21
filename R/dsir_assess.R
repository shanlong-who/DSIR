#' Assess Progress Towards an Indicator Target
#'
#' Compare the latest observation and the value at the target year with
#' the same unrounded threshold. Retain published classifications separately.
#'
#' @param projection Output of [dsir_project()] or a data frame of external
#'   point estimates with one row per series and columns `end_year`,
#'   `end_value`, `target_year`, `projected` and `unit`. In an external
#'   table, give the value for exactly the target year, using an observation
#'   for a past deadline. Use the original scale. For targets defined by
#'   a change, supply the fixed reference level with [dsir_target()].
#' @param target A definition created by [dsir_target()].
#' @param by Character vector of grouping columns for an external table.
#'   Required for multiple rows. A DSIR projection already stores its keys.
#' @param official Optional name of a column in the input results or a data
#'   frame with an `official` column and the projection keys. Unmatched labels
#'   remain missing. An existing `official` column is retained by default.
#'   If an external table has a published `status` column, specify
#'   `official = "status"` to retain those labels before calculating
#'   the new status. These labels do not override calculated statuses.
#' @param digits Number of decimal places (0 to 15) to check for a display
#'   tie. Defaults to whole units. This does not round the stored values.
#'
#' @details
#' Both the projection and the target must state the same unit. For the
#' two SDG targets, the UN code `PER_1000_LIVE_BIRTHS` denotes the same
#' unit as `per 1000 live births`. No multiplier conversion is performed.
#' Use unscaled rates, with no recorded multiplier or a zero exponent.
#' Check population, age, indicator and geographic scope before use. Selecting a
#' built-in SDG definition asserts the appropriate national indicator where
#' inputs lack identifying metadata. A supplied indicator code or series
#' must agree with the selected definition. Use a custom target for a
#' different population or an indicator with an unrecognised code.
#'
#' If the projection extends beyond the deadline, the assessment uses its
#' value in the target year. For past deadlines it uses the observation
#' in exactly that year. Current attainment still describes the last
#' observation. No backward extrapolation or baseline substitution occurs.
#' The forward-looking labels apply only to future deadlines. For a current
#' or past deadline the labels describe attainment at that deadline.
#'
#' `gap` is positive for a shortfall, negative for a surplus and zero at
#' equality. For a strict inequality, equality fails. Required paces describe
#' the boundary, which must be exceeded for a strict inequality. The
#' `target` trajectory connects the latest observation to that boundary
#' using a constant proportional pace on the log scale when both endpoints
#' are positive, and a constant absolute change otherwise. A series already
#' meeting its target needs no improvement and its required path stays level.
#'
#' @return A `dsir_assessment` list with `target`, `results`, `trajectories`,
#'   `diagnostics`, `metadata` and `by`. The results include
#'   `target_value`, `baseline_value`, `current_met`, `projected_met`,
#'   `gap`, `status`, `status3` and `official`. A missing projection can
#'   leave `current_met` known. A missing baseline or unmatched target
#'   leaves the threshold unknown. Check `assessment_diagnostic` and the
#'   projection diagnostics for each series.
#'
#'   `rounding_risk` and `current_rounding_risk` flag different values that
#'   would equal the threshold after rounding both with [round()] to
#'   `digits` decimal places. A surplus or a shortfall can be hidden.
#'   Exact equality is not flagged. An unknown comparison gives `NA`.
#'   Printing the assessment reports the number of affected series.
#'   Decisions always use the original values. Use
#'   `summary(x, compact = TRUE)` to retain the separate count at risk.
#'
#'   Future statuses are `achieved`, `at_risk` (met now but missed at the
#'   deadline), `on_track`, `acceleration_needed` or `insufficient_data`.
#'   `status3` combines the first two under `achieved`. A missed current
#'   or past deadline is `not_met`. All are analytical labels.
#'
#'   `required_change` is signed in original units per year. For positive
#'   levels, `required_aarr` (lower) and `required_growth` (higher) give
#'   non-negative annual fractions. `boundary_change` and `boundary_growth`
#'   give the signed annual change in units and the signed compound growth
#'   fraction to reach the exact threshold, even for a current achiever.
#'   For example, positive boundary growth for an upper limit measures
#'   how fast an indicator could rise before losing attainment. On the log
#'   scale for a lower target, `pace_gap` is required AARR minus historical
#'   AARR, expressed as a fraction. Positive values indicate a faster
#'   decline is needed to reach the target or to maintain the current level.
#'
#'   `attainment_year` is the first year
#'   meeting the target from the last observation through the supplied
#'   projection horizon. It can fall after the deadline. It makes no claim
#'   about earlier attainment or persistence. Missing years are not inferred
#'   from external point estimates.
#' @seealso [required_aarr()], [dsir_compare()]
#' @export
#' @examples
#' d <- data.frame(year = c(2010, 2020, 2024), value_num = c(50, 36, 30))
#' p <- dsir_project(d, to = 2040, unit = "per 1000 live births")
#' a <- dsir_assess(p, dsir_target("3.2.1"))
#' a$results
#'
#' # An externally supplied projection and a separate published label
#' external <- data.frame(end_year = 2024, end_value = 96, projected = 91,
#'                        target_year = 2030, unit = "percent", label = "met")
#' goal <- dsir_target(value = 95, direction = "higher", unit = "percent")
#' dsir_assess(external, goal, official = "label")$results
dsir_assess <- function(projection, target, by = NULL, official = NULL, digits = 0) {
  if (!is.numeric(digits) || length(digits) != 1L || !is.null(dim(digits)) ||
      !is.finite(digits) || digits < 0 || digits > 15 || digits != trunc(digits)) {
    cli::cli_abort("Use one whole number from 0 to 15 for {.arg digits}.")
  }
  if (!inherits(target, "dsir_target")) cli::cli_abort("Supply a {.fn dsir_target} definition.")
  if (is.data.frame(projection)) {
    projection <- .dsi_external_projection(projection, by, target)
  } else if (!inherits(projection, "dsir_projection") || !is.null(by)) {
    cli::cli_abort("Supply a DSIR projection without {.arg by}, or a table of point estimates.")
  }
  r <- projection$results
  key <- projection$by
  paths <- projection$trajectories
  meta <- projection$metadata
  .dsi_assess_compatible(r, key, meta, target)
  labels <- .dsi_official_labels(r, key, official)
  n <- nrow(r)
  groups <- if (length(key)) vctrs::vec_match(paths[key], r[key]) else rep(1L, nrow(paths))
  # Match exact years. An empty history must never borrow another group's value.
  at <- function(year, history = TRUE) {
    type <- if (history) "historical" else "projected"
    keep <- paths$year %in% year & paths$type == type
    paths$value[keep][match(seq_len(n), groups[keep])]
  }
  if (any(r$target_year < target$year & r$end_year < target$year, na.rm = TRUE)) {
    cli::cli_abort("Project at least through the target year.")
  }
  different <- which(r$target_year != target$year)
  if (length(different)) {
    p <- ifelse(r$end_year >= target$year, at(target$year), at(target$year, FALSE))
    p[!is.finite(p) | p < meta$bounds[1] | p > meta$bounds[2]] <- NA_real_
    r$projected[different] <- p[different]
  }
  r$target_year <- rep(target$year, n)
  today <- which(r$target_year == r$end_year)
  r$projected[today] <- r$end_value[today]
  baseline <- if (!is.null(target$baseline_year)) at(target$baseline_year) else rep(NA_real_, n)
  resolved <- .dsi_resolve_target(r, target, baseline, meta$bounds)
  r$baseline_value <- resolved$base
  r$target_value <- resolved$value
  r$official <- labels
  r <- .dsi_classify_target(r, target, resolved$issue)
  meta$digits <- as.integer(digits)
  r$rounding_risk <- .dsi_rounding_risk(r$projected, r$target_value, digits)
  r$current_rounding_risk <- .dsi_rounding_risk(r$end_value, r$target_value, digits)
  r <- .dsi_target_pace(r, target$direction, meta$scale)
  met <- .dsi_target_met(paths$value, r$target_value[groups], target$comparator)
  eligible <- which(met & paths$year > r$end_year[groups])
  first <- tapply(paths$year[eligible], factor(groups[eligible], levels = seq_len(n)), min)
  r$attainment_year <- as.integer(first)
  now <- which(r$current_met)
  r$attainment_year[now] <- as.integer(r$end_year[now])
  required <- .dsi_target_path(r, key, meta$scale)
  if (!is.null(required)) paths <- vctrs::vec_rbind(paths, required)
  diagnostics <- projection$diagnostics
  diagnostics$assessment_diagnostic <- r$assessment_diagnostic
  diagnostics$rounding_risk <- r$rounding_risk
  diagnostics$current_rounding_risk <- r$current_rounding_risk
  structure(list(results = r, trajectories = paths, diagnostics = diagnostics,
    metadata = meta, by = key, target = target),
    class = c("dsir_assessment", "dsir_analysis"))
}


.dsi_rounding_risk <- function(value, threshold, digits) {
  value != threshold & round(value, digits) == round(threshold, digits)
}

.dsi_external_projection <- function(x, by, target) {
  r <- tibble::as_tibble(x)
  fields <- c("end_year", "end_value", "target_year", "projected", "unit")
  if (!all(fields %in% names(r)) || !nrow(r)) {
    cli::cli_abort("Supply point estimates with end_year, end_value, target_year, projected and unit.")
  }
  if (is.null(by)) by <- character()
  if (!is.character(by) || anyDuplicated(by) || !all(by %in% names(r)) ||
      any(by %in% c(fields, "year", "value", "type")) ||
      (!length(by) && nrow(r) > 1L) ||
      (length(by) && (anyNA(r[by]) || anyDuplicated(r[by])))) {
    cli::cli_abort("External estimates need unique, complete keys in {.arg by}.")
  }
  for (field in c("target_year", "end_year")) {
    y <- r[[field]]
    .dsi_target_number(y, nrow(r), field)
    if (any(y != trunc(y) | y < 1 | y > 9999)) cli::cli_abort("Use whole calendar years.")
  }
  for (field in c("end_value", "projected")) {
    y <- r[[field]]
    if (!is.numeric(y) || !is.null(dim(y)) || any(is.infinite(y))) {
      cli::cli_abort("Supply finite numeric estimates or missing values.")
    }
  }
  if (any(r$target_year != target$year)) cli::cli_abort("External target years must match the deadline.")
  if (any(r$end_year == r$target_year & r$end_value != r$projected, na.rm = TRUE)) {
    cli::cli_abort("Use the same value when the observation year equals the deadline.")
  }
  if (target$type != "absolute" && target$baseline != "fixed") {
    cli::cli_abort("Use a fixed baseline for external point estimates.")
  }
  paths <- r[by]
  paths$year <- r$end_year
  paths$value <- r$end_value
  paths$type <- "historical"
  future <- paths
  future$year <- r$target_year
  future$value <- r$projected
  future$type <- ifelse(r$target_year > r$end_year, "projected", "historical")
  paths <- vctrs::vec_rbind(paths, future[r$target_year != r$end_year, ])
  diagnostics <- r[by]
  diagnostics$diagnostic <- NA_character_
  diagnostics$flags <- NA_character_
  list(results = r, by = by, trajectories = paths, diagnostics = diagnostics,
       metadata = list(method = "external", scale = "identity", bounds = c(-Inf, Inf),
                       unit = unique(r$unit)))
}


.dsi_assess_compatible <- function(r, key, meta, target) {
  reserved <- c("target_value", "baseline_value", "current_met", "projected_met", "gap",
                "status", "status3", "required_growth", "required_change", "required_aarr",
                "boundary_change", "boundary_growth", "pace_gap", "attainment_year",
                "assessment_diagnostic", "official", "rounding_risk", "current_rounding_risk")
  if (any(key %in% reserved)) cli::cli_abort("A grouping column conflicts with an assessment field.")
  if (!all(target$keys %in% key)) cli::cli_abort("Use only grouping keys in the target table.")
  units <- target$unit
  if (target$builtin) units <- c(units, "PER_1000_LIVE_BIRTHS")
  if (!all(r$unit %in% units)) {
    cli::cli_abort("Specify the same unit in the projection and target.")
  }
  if (length(meta$direction) && !identical(meta$direction, target$direction)) {
    cli::cli_abort("Projection and target directions differ.")
  }
  # Compact cleaned data may store constant dimensions only in the
  # cleaning record, while expanded data retain the underlying columns.
  fields <- meta$provenance$cleaning$fields
  recorded <- function(name) {
    values <- c(as.character(meta$context[[name]]), as.character(r[[name]]),
                fields$constant[fields$column == name & fields$distinct == 1L])
    unique(values[!is.na(values) & nzchar(values)])
  }
  multipliers <- c(recorded("attr_unit_mult"), recorded("attr_unit_multiplier"),
                   recorded("attr_unitmult"), recorded("attr_unitmultiplier"))
  if (any(multipliers != "0")) {
    cli::cli_abort("Convert scaled measurements to the target unit before assessment.")
  }
  scopes <- c(as.character(meta$scope), recorded("scope"))
  spatial <- toupper(recorded("spatial_type"))
  expected <- switch(target$scope, national = "COUNTRY", regional = "REGION",
                     global = c("GLOBAL", "WORLD"))
  world <- any(toupper(recorded("location")) %in% c("WORLD", "GLOBAL", "001", "1"))
  if (any(!is.na(scopes) & scopes != target$scope) || any(!spatial %in% expected) ||
      (world && target$scope != "global") ||
      (target$scope != "national" && any(key %in% c("iso3", "country")))) {
    cli::cli_abort("Geographic scope differs from the target. Supply the appropriate aggregate.")
  }
  if (!target$builtin) return(invisible(NULL))
  if ("sdg" %in% recorded("source") && "location" %in% key &&
      anyNA(.dsi_area_iso(as.character(r$location)))) {
    cli::cli_abort("Confirm national geography before applying a country target to SDG data.")
  }
  ids <- c(as.character(meta$indicator_id), as.character(meta$series),
           as.character(r[["indicator_id"]]), as.character(r[["id"]]), as.character(r[["series"]]))
  allowed <- if (target$id == "3.2.1") {
    c("3.2.1", "SH_DYN_MORT", "MDG_0000000007", "U5MR")
  } else {
    c("3.2.2", "SH_DYN_NMRT", "WHOSIS_000003", "NMR")
  }
  if (any(!is.na(ids) & nzchar(ids) & !toupper(ids) %in% allowed)) {
    cli::cli_abort("The supplied indicator ID or series does not match this SDG target.")
  }
}


.dsi_official_labels <- function(r, key, official) {
  if ("official" %in% names(r)) {
    if (!is.null(official) && !identical(official, "official")) {
      cli::cli_abort("Rename the existing {.field official} column before supplying different labels.")
    }
    official <- "official"
  }
  if ("status" %in% names(r) && !identical(official, "status")) {
    cli::cli_abort("Rename the existing {.field status} column or use {.code official = 'status'}.")
  }
  if (is.null(official)) return(rep(NA_character_, nrow(r)))
  if (is.character(official) && length(official) == 1L && official %in% names(r)) {
    return(as.character(r[[official]]))
  }
  if (!is.data.frame(official) || !all(c(key, "official") %in% names(official))) {
    cli::cli_abort("Supply an official label column name or a keyed table with an official column.")
  }
  x <- tibble::as_tibble(official)
  if ((!length(key) && nrow(x) != 1L) || anyNA(x[key]) || anyDuplicated(x[key])) {
    cli::cli_abort("Official labels need one row per unique key.")
  }
  pos <- if (length(key)) vctrs::vec_match(r[key], x[key]) else 1L
  as.character(x$official[pos])
}


.dsi_resolve_target <- function(r, target, base, bounds) {
  n <- nrow(r)
  k <- target$keys
  if (length(k)) {
    pos <- vctrs::vec_match(r[k], target$value[k])
    amount <- target$value$value[pos]
  } else {
    amount <- rep(target$value, n)
  }
  issue <- rep(NA_character_, n)
  issue[is.na(amount)] <- "missing_target"
  limit <- amount
  if (target$type != "absolute") {
    if (target$baseline == "fixed") {
      base <- if (!is.null(target$baseline_value)) {
        rep(target$baseline_value, n)
      } else {
        target$value$baseline_value[pos]
      }
    }
    issue[is.na(issue) & !is.finite(base)] <- "missing_baseline"
    bad <- base < bounds[1L] | base > bounds[2L] | (target$type == "relative" & base <= 0)
    issue[which(is.na(issue) & bad)] <- "invalid_baseline"
    change <- if (target$direction == "lower") -amount else amount
    limit <- if (target$type == "relative") base * (1 + change) else base + change
  }
  invalid <- !is.finite(limit) | limit < bounds[1L] | limit > bounds[2L]
  issue[is.na(issue) & invalid] <- "invalid_target"
  limit[!is.na(issue)] <- NA_real_
  list(base = base, value = limit, issue = issue)
}


.dsi_target_met <- function(x, target, op) {
  switch(op, "<=" = x <= target, ">=" = x >= target, "<" = x < target, ">" = x > target)
}


.dsi_classify_target <- function(r, target, issue) {
  now <- .dsi_target_met(r$end_value, r$target_value, target$comparator)
  then <- .dsi_target_met(r$projected, r$target_value, target$comparator)
  past <- r$end_year >= r$target_year
  status <- rep("insufficient_data", nrow(r))
  status[which(past & then)] <- "achieved"
  status[which(past & !then)] <- "not_met"
  status[which(!past & now & then)] <- "achieved"
  status[which(!past & now & !then)] <- "at_risk"
  status[which(!past & !now & then)] <- "on_track"
  status[which(!past & !now & !then)] <- "acceleration_needed"
  unknown <- is.na(issue) & status == "insufficient_data"
  if ("diagnostic" %in% names(r)) {
    issue[unknown] <- as.character(r$diagnostic[unknown])
  }
  issue[unknown & is.na(issue)] <- "incomplete_assessment"
  r$current_met <- now
  r$projected_met <- then
  r$status <- status
  r$status3 <- ifelse(status == "at_risk", "achieved", status)
  r$assessment_diagnostic <- issue
  r$gap <- if (target$direction == "lower") r$projected - r$target_value else r$target_value - r$projected
  r
}


.dsi_target_pace <- function(r, direction, scale) {
  years <- r$target_year - r$end_year
  known <- !is.na(r$current_met) & years > 0
  r$required_change <- r$required_aarr <- r$required_growth <- rep(NA_real_, nrow(r))
  r$boundary_change <- r$boundary_growth <- r$pace_gap <- rep(NA_real_, nrow(r))
  i <- which(known)
  r$boundary_change[i] <- (r$target_value[i] - r$end_value[i]) / years[i]
  r$required_change[i] <- ifelse(r$current_met[i], 0, r$boundary_change[i])
  j <- which(known & r$target_value > 0 & r$end_value > 0)
  r$boundary_growth[j] <- expm1((log(r$target_value[j]) - log(r$end_value[j])) / years[j])
  if (direction == "lower") {
    r$required_aarr[j] <- required_aarr(r$end_value[j], r$target_value[j], years[j])
    if (scale == "log") r$pace_gap <- r$required_aarr - r$aarr
  } else {
    r$required_growth[j] <- pmax(r$boundary_growth[j], 0)
  }
  r
}


.dsi_target_path <- function(r, key, scale) {
  i <- which(!is.na(r$required_change))
  if (!length(i)) return(NULL)
  years <- r$target_year[i] - r$end_year[i]
  idx <- rep(i, years + 1L)
  step <- sequence(years + 1L) - 1L
  proportion <- step / rep(years, years + 1L)
  start <- r$end_value[idx]
  end <- ifelse(r$current_met[idx], start, r$target_value[idx])
  value <- start + (end - start) * proportion
  k <- which(scale == "log" & start > 0 & end > 0 & proportion > 0 & proportion < 1)
  value[k] <- exp(log(start[k]) + (log(end[k]) - log(start[k])) * proportion[k])
  value[proportion == 1] <- end[proportion == 1]
  out <- r[idx, key, drop = FALSE]
  out$year <- as.integer(r$end_year[idx] + step)
  out$value <- value
  out$type <- "target"
  out
}
