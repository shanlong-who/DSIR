#' Project Annual Health Indicators Under a Specified Scenario
#'
#' Continue a historical trend, hold a level constant, or supply a signed
#' annual slope. Each projected series uses its own last year as the origin.
#' These deterministic scenarios provide no prediction intervals or
#' probabilities of target attainment.
#'
#' @param data A table accepted by [dsir_trend()] or an existing
#'   `dsir_trend` result. For a fitted trend, omit the fitting arguments
#'   from `by` through `edition`.
#' @param to Final calendar year. If the year is in the observed period,
#'   use the exact historical value, leaving gaps unfilled.
#' @inheritParams dsir_trend
#' @param method Use all years in a regression, compare the endpoints,
#'   or carry the last observed value forward (`"constant"`). A constant
#'   scenario needs only one value and works at the limits of `bounds`.
#' @param anchor Start at the latest observed value or at the regression
#'   fit for that year. Only regression has a separate fitted anchor.
#' @param worsening By default all signed trends continue. Set `"hold"`
#'   to replace a worsening slope with zero in the projected years.
#' @param direction Specify `"lower"` or `"higher"` to define improvement.
#'   Required when `worsening` is `"hold"`.
#' @param rate Optional finite signed annual slope on the chosen scale,
#'   replacing the fitted slope in projected years. On the log scale a
#'   3 percent annual decrease is `log(0.97)`. On the identity scale use
#'   original units per year. On the logit scale use log odds per year.
#'   A custom rate and the constant method are mutually exclusive.
#'
#' @details
#' Each projected value is the inverse transformation of the transformed
#' anchor plus the applied slope times years elapsed. A constant or held
#' value stays at the anchor. Invalid projections are missing. Choose
#' a scale and bounds consistent with the indicator and record all choices.
#' Country-level scenarios calculated separately do not guarantee coherent
#' totals or consistency among related indicators.
#'
#' @return A `dsir_projection` list with the components of [dsir_trend()].
#'   `results` also reports `anchor_value`, `applied_slope`, `target_year`
#'   and `projected`. The slope used for the scenario may differ from the
#'   historical slope. `trajectories` contains the supplied history and
#'   annual projected values, labelled by `type`. Check `diagnostics` for
#'   failed series and for horizons longer than the observed window.
#' @seealso [dsir_target()], [dsir_assess()], [dsir_compare()]
#' @export
#' @examples
#' x <- data.frame(year = c(2010, 2015, 2020), value_num = c(40, 35, 30))
#' p <- dsir_project(x, to = 2030, method = "endpoint")
#' p$results
#' p$trajectories
#' dsir_project(dsir_trend(x), to = 2030, rate = log(0.97))$results
#'
#' # Illustrative coverage measured as a percentage
#' x$value_num <- c(72, 85, 91)
#' dsir_project(x, scale = "logit", bounds = c(0, 100))$results
dsir_project <- function(data, to = 2030, by = NULL, year = "year",
                         value = "value_num", start = NULL, end = NULL,
                         method = c("regression", "endpoint", "constant"),
                         scale = c("log", "identity", "logit"),
                         bounds = NULL, unit = NULL, edition = NULL,
                         anchor = c("latest", "fitted"),
                         worsening = c("continue", "hold"), direction = NULL,
                         rate = NULL) {
  .dsi_trend_year(to, "to")
  anchor <- match.arg(anchor)
  worsening <- match.arg(worsening)
  if (!is.null(direction)) direction <- rlang::arg_match0(direction, c("lower", "higher"))
  if (worsening == "hold" && is.null(direction)) {
    cli::cli_abort("Supply {.arg direction} when holding a worsening trend.")
  }
  if (!is.null(rate) && !.dsi_trend_scalar(rate)) {
    cli::cli_abort("{.arg rate} must be a single finite number.")
  }
  if (inherits(data, "dsir_trend")) {
    if (!missing(by) || !missing(year) || !missing(value) || !missing(start) ||
        !missing(end) || !missing(method) || !missing(scale) || !missing(bounds) ||
        !missing(unit) || !missing(edition)) {
      cli::cli_abort("Omit fitting arguments when projecting an existing trend.")
    }
    trend <- data
  } else {
    method <- match.arg(method)
    scale <- match.arg(scale)
    trend <- .dsi_trend_fit(data, by, year, value, start, end, method, scale,
                            bounds, unit, edition, FALSE, 0.95)
  }
  if (trend$metadata$method == "constant" && !is.null(rate)) {
    cli::cli_abort("Do not combine a constant projection with a custom {.arg rate}.")
  }
  if (anchor == "fitted" && trend$metadata$method != "regression") {
    cli::cli_abort("A fitted anchor requires the regression method.")
  }
  .dsi_project_trend(trend, as.integer(to), anchor, worsening, direction, rate)
}

.dsi_project_trend <- function(trend, to, anchor, worsening, direction, rate) {
  result <- trend$results
  meta <- trend$metadata
  keys <- trend$by
  history <- trend$trajectories
  count <- nrow(result)
  origin <- if (anchor == "latest") result$end_value else result$fitted_value
  slope <- result$slope
  problem <- result$diagnostic
  if (meta$method == "constant") slope[] <- 0
  if (!is.null(rate)) {
    slope[] <- rate
    if (anchor == "latest") problem[problem == "insufficient_data" & !is.na(problem)] <- NA_character_
  }
  if (worsening == "hold") {
    slope <- if (direction == "lower") pmin(0, slope) else pmax(0, slope)
  }
  bounds <- meta$bounds
  outside <- function(v) !is.finite(v) | v < bounds[1] | v > bounds[2]
  problem[is.na(problem) & outside(origin)] <- "anchor_out_of_bounds"
  result$anchor_value <- origin
  result$target_year <- to
  result$projected <- NA_real_

  # A historical request looks up the actual row, regardless of model fit.
  historical <- to <= result$end_year
  if (any(historical)) {
    h <- history[history$year == to, , drop = FALSE]
    pos <- if (length(keys)) vctrs::vec_match(result[keys], h[keys]) else 1L
    observed <- h$value[pos]
    observed[outside(observed)] <- NA_real_
    result$projected[historical] <- observed[historical]
    problem[historical] <- ifelse(is.na(result$projected[historical]),
                                  "missing_target_year", NA_character_)
  }

  slope[historical | !is.na(problem)] <- NA_real_
  result$applied_slope <- slope
  horizon <- to - result$end_year
  future <- which(!historical & is.na(problem))
  paths <- history
  if (length(future)) {
    index <- rep(future, horizon[future])
    step <- sequence(horizon[future])
    value <- origin[index]
    # In particular, keep exact zeros and boundary values on flat paths.
    moving <- slope[index] != 0
    i <- index[moving]
    h <- step[moving]
    shift <- h * slope[i]
    if (meta$scale == "log") {
      # Direct ratio powers preserve exact boundaries such as 100 -> 50
      # -> 25. Fall back to log arithmetic for extreme ratios or factors.
      factor <- exp(shift)
      if (is.null(rate)) {
        pair <- meta$method == "endpoint" | result$n[i] == 2L
        ratio <- origin[i] / result$start_value[i]
        pair <- pair & is.finite(ratio) & ratio >= .Machine$double.xmin
        factor[pair] <- ratio[pair]^(h[pair] / result$span[i[pair]])
      }
      extreme <- !is.finite(factor) | factor < .Machine$double.xmin
      estimates <- origin[i] * factor
      estimates[extreme] <- exp(log(origin[i[extreme]]) + shift[extreme])
      value[moving] <- estimates
    } else {
      value[moving] <- .dsi_trend_inverse(
        .dsi_trend_transform(value[moving], meta$scale, bounds) + shift, meta$scale, bounds)
    }
    invalid <- outside(value)
    if (meta$scale == "log") invalid <- invalid | (moving & value <= 0)
    if (meta$scale == "logit") invalid <- invalid | (moving & value %in% bounds)
    value[invalid] <- NA_real_
    problem[unique(index[invalid])] <- "projection_out_of_bounds"
    target <- step == horizon[index]
    result$projected[future] <- value[target]
    long <- future[horizon[future] > result$span[future]]
    result$flags[long] <- vapply(result$flags[long], .dsi_trend_flags, character(1),
                                 "long_horizon", USE.NAMES = FALSE)
    projected <- tibble::tibble(year = result$end_year[index] + step,
                                value = value, type = "projected")
    paths <- vctrs::vec_rbind(history, vctrs::vec_cbind(result[index, keys, drop = FALSE], projected))
  }
  result$diagnostic <- problem
  meta <- c(meta, list(to = to, anchor = anchor, worsening = worsening,
                       direction = direction, rate = rate))
  structure(list(results = result, trajectories = paths, by = keys, metadata = meta,
    diagnostics = result[c(keys, "diagnostic", "flags")]),
    class = c("dsir_projection", "dsir_analysis"))
}
