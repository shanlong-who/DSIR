#' Check Annual Series Before Fitting a Trend
#'
#' Inspect the requested calendar window, scale and optional target for each
#' series. The check lists concurrent problems without fitting a model,
#' imputing observations or changing the requested years.
#'
#' @inheritParams dsir_trend
#' @param method Use the intended regression, endpoint or constant scenario.
#'   The constant scenario permits values at the scale boundaries.
#' @param target Optional [dsir_target()] definition. As in [dsir_assess()],
#'   supply the matching unit if the data do not record it. Keep any earlier
#'   reference year in the input for targets with a revised baseline.
#'
#' @details
#' Internal missing years are reported but do not block a fit. Missing
#' endpoints, duplicate years, infinite values and scale violations in the
#' window block a fit. These checks also apply to endpoint scenarios.
#' Constant scenarios require one usable observation. The other methods
#' require at least two. A missing starting year and a later logit boundary,
#' for example, appear as separate issues. A zero baseline cannot define a
#' relative change even if the trend itself can use zero.
#'
#' `earliest_start` is the earliest usable starting year in the requested
#' window after the last invalid observation, with the end held fixed.
#' A missing end or too few remaining values gives `NA`. This field
#' describes fitting support only. A different window can change an
#' assessment and should be justified independently.
#'
#' @return A list with `results`, `issues`, `by` and `metadata`. Each results
#'   row gives one series' window, missing endpoint flags, count and range of
#'   eligible years, `earliest_start` and integer list columns `eligible_years`,
#'   `missing_years` and `invalid_years`. The logical fields `trend_ready` and
#'   `target_ready` describe structural fitting support and whether the target
#'   threshold can be resolved. Without a target, `target_ready` is `NA` and
#'   `ready` checks the trend alone. With a target, `ready` requires both.
#'   Numerical fitting, extrapolation and attainment are outside this check.
#'   `issues` contains the series keys, `year`, `issue` and `blocking` flag.
#'   A year of `NA` denotes a series-wide problem.
#' @seealso [dsir_trend()], [dsir_project()], [dsir_assess()]
#' @export
#' @examples
#' x <- data.frame(year = 2016:2020, value_num = c(12, 0, 18, 24, 29))
#' check <- dsir_preflight(x, start = 2015, scale = "logit", bounds = c(0, 100))
#' check$issues
#' check$results[, c("ready", "earliest_start")]
dsir_preflight <- function(data, by = NULL, year = "year", value = "value_num",
                           start = NULL, end = NULL,
                           method = c("regression", "endpoint", "constant"),
                           scale = c("log", "identity", "logit"),
                           bounds = NULL, unit = NULL, edition = NULL,
                           target = NULL) {
  method <- match.arg(method)
  scale <- match.arg(scale)
  if (!is.null(start)) .dsi_trend_year(start, "start")
  if (!is.null(end)) .dsi_trend_year(end, "end")
  if (!is.null(start) && !is.null(end) && start > end) {
    cli::cli_abort("{.arg start} must be no later than {.arg end}.")
  }
  if (!is.null(target) && !inherits(target, "dsir_target")) {
    cli::cli_abort("Supply a target from {.fn dsir_target}.")
  }
  bounds <- .dsi_trend_bounds(scale, bounds)
  input <- .dsi_trend_input(data, by, year, value, unit, edition)
  x <- input$x
  by <- input$by
  keys <- x[vapply(input$groups, function(i) i[1L], integer(1)), by, drop = FALSE]
  t <- as.integer(x[[year]])
  v <- as.numeric(x[[value]])
  checks <- lapply(input$groups, function(i) {
    .dsi_preflight_window(t[i], v[i], start, end, method, scale, bounds)
  })
  info <- vctrs::vec_rbind(!!!lapply(checks, "[[", "row"))
  notes <- lapply(checks, "[[", "issues")
  index <- rep(seq_along(notes), vapply(notes, nrow, integer(1)))
  issues <- vctrs::vec_rbind(!!!notes)
  info$target_ready <- NA
  info$ready <- info$trend_ready
  if (!is.null(target)) {
    r <- keys
    r$unit <- input$meta$unit
    .dsi_assess_compatible(r, by, input$meta, target)
    base <- rep(NA_real_, nrow(r))
    if (target$type != "absolute" && target$baseline == "revised") {
      base <- vapply(input$groups, function(i) {
        b <- v[i[t[i] == target$baseline_year]]
        if (length(b) == 1L) b else NA_real_
      }, numeric(1))
      base[info$end_year < target$baseline_year] <- NA_real_
    }
    resolved <- .dsi_resolve_target(r, target, base, bounds)
    info$target_ready <- is.na(resolved$issue)
    info$ready <- info$trend_ready & info$target_ready
    j <- which(!info$target_ready)
    if (length(j)) {
      reason <- resolved$issue[j]
      when <- rep(target$year, length(j))
      if (!is.null(target$baseline_year)) {
        when[reason %in% c("missing_baseline", "invalid_baseline")] <- target$baseline_year
      }
      issues <- vctrs::vec_rbind(issues, tibble::tibble(
        year = as.integer(when), issue = reason, blocking = TRUE))
      index <- c(index, j)
    }
  }
  if (any(by %in% c(names(info), names(issues)))) {
    cli::cli_abort("Rename grouping fields that conflict with the preflight output.")
  }
  rows <- vctrs::vec_cbind(keys, info)
  details <- vctrs::vec_cbind(keys[index, , drop = FALSE], issues)
  list(results = rows, issues = details[order(index, issues$year), , drop = FALSE],
       by = by, metadata = c(input$meta, list(start = start, end = end,
         method = method, scale = scale, bounds = bounds, target = target)))
}

.dsi_preflight_window <- function(t, v, start, end, method, scale, bounds) {
  # Match dsir_trend's default window before screening the values.
  measured <- t[!is.na(v)]
  last <- if (!is.null(end)) as.integer(end) else if (length(measured)) max(measured) else max(t)
  measured <- measured[measured <= last]
  first <- if (!is.null(start)) as.integer(start) else if (length(measured)) min(measured) else last
  years <- if (first <= last) seq.int(first, last) else integer()
  in_window <- t >= first & t <= last
  t <- t[in_window]
  v <- v[in_window]
  duplicates <- t[duplicated(t)]
  outside <- v < bounds[1L] | v > bounds[2L]
  invalid <- list(duplicate_year = duplicates, non_finite = t[is.infinite(v)],
                  outside_bounds = t[is.finite(v) & outside])
  if (method != "constant" && scale == "log") {
    invalid$non_positive <- t[is.finite(v) & v <= 0]
  }
  if (method != "constant" && scale == "logit") {
    invalid$logit_boundary <- t[v %in% bounds]
  }
  invalid <- lapply(invalid, unique)
  bad <- sort(unique(as.integer(unlist(invalid, use.names = FALSE))))
  missing <- setdiff(years, c(t[!is.na(v)], duplicates))
  eligible <- setdiff(years, c(bad, missing))
  no_start <- first > last || first %in% missing
  no_end <- first > last || last %in% missing
  need <- if (method == "constant") 1L else 2L
  possible <- if (length(bad)) eligible[eligible > max(bad)] else eligible
  earliest <- if (last %in% eligible && length(possible) >= need) possible[1L] else NA_integer_
  defects <- c(invalid, list(
    missing_start = first[no_start], missing_end = last[no_end],
    missing_year = setdiff(missing, c(first, last)),
    insufficient_data = NA_integer_[length(eligible) < need]))
  codes <- rep(names(defects), lengths(defects))
  issues <- tibble::tibble(year = as.integer(unlist(defects, use.names = FALSE)),
                           issue = codes, blocking = codes != "missing_year")
  row <- tibble::tibble(
    start_year = first, end_year = last, n_eligible = length(eligible),
    first_eligible_year = eligible[1L],
    last_eligible_year = if (length(eligible)) max(eligible) else NA_integer_,
    earliest_start = earliest, missing_start = no_start, missing_end = no_end,
    eligible_years = list(eligible), missing_years = list(missing), invalid_years = list(bad),
    trend_ready = !any(issues$blocking))
  list(row = row, issues = issues)
}
