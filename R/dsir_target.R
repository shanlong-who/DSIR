#' Annual Reduction Required to Meet a Threshold
#'
#' Compute the constant fractional decline from a current level to an
#' inclusive upper limit, using the same discrete annual convention as [aarr()].
#'
#' @param current Positive current values.
#' @param target Positive upper limits in the same unit as `current`.
#' @param years Positive numbers of years remaining until the deadline.
#' @return A numeric vector of fractions, zero where the current value is
#'   already at or below the limit. Missing inputs give missing results.
#'   Inputs must have a common length or be scalars.
#' @details For a current level above the target, the result is
#'   `1 - (target / current)^(1 / years)`. Multiply by 100 for a percentage.
#'   For other directions, zero limits or a deadline already reached, use
#'   [dsir_assess()] to evaluate attainment separately.
#' @export
#' @examples
#' 100 * required_aarr(c(40, 25, 18), 25, 2030 - 2024)
required_aarr <- function(current, target, years) {
  for (x in list(current, target, years)) {
    if (!is.numeric(x) || !is.null(dim(x)) ||
        any(!is.na(x) & (x <= 0 | !is.finite(x)))) {
      cli::cli_abort("Supply positive finite numeric vectors or missing values.")
    }
  }
  a <- vctrs::vec_recycle_common(current = current, target = target, years = years)
  pmax(-expm1((log(a$target) - log(a$current)) / a$years), 0)
}


#' Define a Health Indicator Target
#'
#' Choose an offline SDG 3.2 threshold or define a policy target for
#' [dsir_assess()]. [sdg_targets()] retrieves the UN target directory.
#'
#' @param id Use `"3.2.1"` or `"3.2.2"` alone for the built-in definitions.
#'   A custom target can have a different identifier or omit it.
#' @param value Numeric threshold or magnitude of change. Alternatively,
#'   supply a data frame with a numeric `value` column and the key columns
#'   identifying each group, such as `iso3`. A subset of the projection
#'   keys can assign one target to several strata. Each key must be unique.
#' @param year Integer target year.
#' @param direction `"lower"` for a maximum or `"higher"` for a minimum.
#' @param unit Exact unit label used in [dsir_project()]. Supply it for a
#'   custom target. No conversion between fractions and percentages is made.
#' @param type `"absolute"` for a level, `"relative"` for a fractional change
#'   or `"change"` for a change in the original unit. Specify a non-negative
#'   magnitude and give the sign through `direction`.
#' @param baseline_year Exact reference year for relative and change targets.
#' @param baseline_value Fixed reference level. Supply a scalar or include a
#'   `baseline_value` column in the keyed table supplied as `value`.
#' @param baseline `"revised"` reads each edition's reference year from the
#'   supplied history. `"fixed"` retains an explicit reference level.
#' @param scope `"national"`, `"regional"` or `"global"`. Supply data already
#'   calculated for that level. No geographic aggregation is performed.
#' @param comparator Inclusive by default. Use `"<="` or `"<"` for lower
#'   targets and `">="` or `">"` for higher targets.
#' @param source,version Optional single strings recording the source and
#'   version of a custom definition.
#' @return A `dsir_target` list with the definition, units, geography,
#'   baseline policy and source. Relative thresholds are resolved by
#'   [dsir_assess()] for each group.
#' @details
#' The national limits for 2030 are 25 under-five deaths (3.2.1) and
#' 12 neonatal deaths (3.2.2) per 1000 live births. Both use
#' `unit = "per 1000 live births"`. Check that rates use this denominator,
#' the appropriate age group and the national population of interest.
#' The built-in definitions contain no country classifications.
#'
#' For a baseline coverage of 80 on a scale of 0 to 100, a relative
#' increase of 0.10 gives 88. An increase of 10 percentage points gives 90.
#' With a revised baseline, changing the data edition can move the threshold.
#' With a fixed baseline, record the original reference edition in `version`.
#' @references [United Nations, Sustainable Development Goal 3](https://sdgs.un.org/goals/goal3).
#' @export
#' @examples
#' dsir_target("3.2.1")
#' dsir_target(value = 95, direction = "higher", unit = "percent")
#' dsir_target(value = 0.5, type = "relative", direction = "lower",
#'             unit = "per 100000", baseline_year = 2015)
#' dsir_target(value = 10, type = "change", direction = "higher",
#'             unit = "percent", baseline_year = 2020,
#'             baseline = "fixed", baseline_value = 80)
#' dsir_target(value = data.frame(iso3 = c("AAA", "BBB"), value = c(90, 95)),
#'             unit = "percent", direction = "higher")
dsir_target <- function(id = NULL, value = NULL, year = 2030, direction = NULL,
                        unit = NULL, type = "absolute", baseline_year = NULL,
                        baseline_value = NULL, baseline = "revised",
                        scope = "national", comparator = NULL,
                        source = NULL, version = NULL) {
  if (!is.null(id)) .dsi_target_string(id, "id")
  builtin <- !is.null(id) && id %in% c("3.2.1", "3.2.2")
  if (builtin) {
    if (length(match.call()) != 2L) {
      cli::cli_abort("Specify a built-in target by ID alone. For custom rules, use a different ID.")
    }
    value <- if (id == "3.2.1") 25 else 12
    direction <- "lower"
    unit <- "per 1000 live births"
    source <- "https://sdgs.un.org/goals/goal3"
    version <- "2030 Agenda (2015), target 3.2"
  }
  .dsi_target_string(unit, "unit")
  if (!is.null(source)) .dsi_target_string(source, "source")
  if (!is.null(version)) .dsi_target_string(version, "version")
  direction <- rlang::arg_match0(direction, c("lower", "higher"))
  type <- rlang::arg_match0(type, c("absolute", "relative", "change"))
  baseline <- rlang::arg_match0(baseline, c("revised", "fixed"))
  scope <- rlang::arg_match0(scope, c("national", "regional", "global"))
  choices <- if (direction == "lower") c("<=", "<") else c(">=", ">")
  if (is.null(comparator)) comparator <- choices[1L]
  if (!is.character(comparator) || length(comparator) != 1L || !comparator %in% choices) {
    cli::cli_abort("Choose a comparator consistent with the direction of improvement.")
  }
  year <- .dsi_target_year(year, "year")
  keys <- character()
  keyed <- is.data.frame(value)
  if (keyed) {
    value <- tibble::as_tibble(value)
    keys <- setdiff(names(value), c("value", "baseline_value"))
    if (!nrow(value) || !length(keys) || !("value" %in% names(value)) ||
        anyNA(value[keys]) || anyDuplicated(value[keys])) {
      cli::cli_abort("Supply a target table with unique, complete keys and a {.field value} column.")
    }
  }
  amount <- if (keyed) value$value else value
  .dsi_target_number(amount, if (keyed) nrow(value) else 1L, "value")
  table_base <- keyed && "baseline_value" %in% names(value)
  if (type == "absolute") {
    if (!is.null(baseline_year) || !is.null(baseline_value) || table_base || baseline == "fixed") {
      cli::cli_abort("Absolute thresholds do not use a baseline.")
    }
  } else {
    if (any(amount < 0) || (type == "relative" && direction == "lower" && any(amount > 1))) {
      cli::cli_abort("Use non-negative changes and relative reductions of at most 1.")
    }
    baseline_year <- .dsi_target_year(baseline_year, "baseline_year")
    if (baseline_year >= year) cli::cli_abort("The baseline must precede the target year.")
    if (baseline == "fixed") {
      if (table_base && !is.null(baseline_value)) {
        cli::cli_abort("Supply fixed baseline values in only one place.")
      }
      base <- if (table_base) value$baseline_value else baseline_value
      .dsi_target_number(base, if (table_base) nrow(value) else 1L, "baseline_value")
      if (type == "relative" && any(base <= 0)) {
        cli::cli_abort("Relative changes require a positive baseline.")
      }
    } else if (!is.null(baseline_value) || table_base) {
      cli::cli_abort("Use {.code baseline = 'fixed'} to supply a baseline value.")
    }
  }
  structure(list(id = id, value = value, year = year, direction = direction,
    unit = unit, type = type, baseline_year = baseline_year,
    baseline_value = baseline_value, baseline = baseline, scope = scope,
    comparator = comparator, source = source, version = version,
    keys = keys, builtin = builtin), class = "dsir_target")
}


.dsi_target_string <- function(x, name) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    cli::cli_abort("{.arg {name}} must be a non-empty string.")
  }
}


.dsi_target_number <- function(x, n, name) {
  if (!is.numeric(x) || length(x) != n || !is.null(dim(x)) || any(!is.finite(x))) {
    cli::cli_abort("{.arg {name}} must contain one finite numeric value per target.")
  }
}


.dsi_target_year <- function(x, name) {
  .dsi_target_number(x, 1L, name)
  if (x < 1 || x > 9999 || x != trunc(x)) {
    cli::cli_abort("{.arg {name}} must be an integer year from 1 to 9999.")
  }
  as.integer(x)
}


#' @rdname dsir_target
#' @param x Target definition to print.
#' @param ... Reserved for future print options.
#' @export
print.dsir_target <- function(x, ...) {
  value <- if (length(x$keys)) paste(nrow(x$value), "keyed targets") else x$value
  cat("Target", x$id, "|", x$scope, "|", x$year, "\n")
  if (x$type == "absolute") {
    cat(x$comparator, value, x$unit, "\n")
  } else {
    cat(x$direction, "|", x$type, "change", value,
        "|", x$baseline, "baseline", x$baseline_year, "\n")
  }
  invisible(x)
}
