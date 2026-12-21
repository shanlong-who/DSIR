#' Estimate Historical Trends in Health Indicators
#'
#' Describe a series or a collection of comparable annual series. Fit a
#' straight line on a specified scale, using elapsed calendar years.
#'
#' @param data A data frame or cleaned `dsir_data` with annual observations.
#'   For a trend that will be used for projection, keep any earlier baseline
#'   observations in the data and use `start` to limit the fitting period.
#' @param by Character vector of grouping columns. The default uses a
#'   location identifier (preferably `iso3`) and varying recognised strata
#'   such as `dim1`, `sex` and `age`. For other fields, name the series keys
#'   explicitly. Use `character(0)` for a single series.
#' @param year,value Names of the numeric year and observation columns.
#'   Values use their original units. Years must be whole calendar years.
#' @param start,end Inclusive years of the trend window. By default each
#'   series uses its first and last observed values. A specified boundary
#'   requires a value in that exact year.
#' @param method Use all available years in an ordinary least squares
#'   regression, or compare only the two endpoints.
#' @param scale Transformation before fitting. Use `"log"` for strictly
#'   positive data, `"identity"` for absolute changes, or `"logit"` for
#'   observations strictly between two finite bounds.
#' @param bounds Numeric lower and upper limits in the original units.
#'   Defaults are zero to infinity for log, unbounded for identity, and
#'   zero to one for logit. Use `c(0, 100)` for percentages. No clipping
#'   or correction for boundary values is applied.
#' @param unit Optional non-empty unit string. Must match recorded units.
#' @param edition Optional non-empty label for this data release.
#' @param ci Compute a two-sided t interval for the regression slope, and
#'   for the AARR on the log scale? Requires residual degrees of freedom.
#' @param conf_level Confidence level strictly between zero and one.
#'
#' @details
#' The fitted slope is signed. A negative slope means a decline. On the
#' log scale the discrete AARR is one minus the exponential of the slope,
#' so that a positive AARR indicates a decline. Results follow [aarr()].
#' The logit slope describes annual change in the log odds of the fraction
#' between the two bounds.
#'
#' Intervals assume independent errors with constant variance on the model
#' scale. They quantify fitted historical trends only. Reported observation
#' limits, serial dependence and future events are outside this calculation.
#'
#' Supply one measurement basis per analysis. A group may contain only
#' one observation per calendar year. Duplicate years invalidate the group
#' and appear as missing values in its history. Other groups are retained.
#' Missing years are never filled. Examine flags for gaps, sparse support,
#' changes in the direction of observed differences and series ending at
#' least five years before the latest year in the batch. These prompts for
#' review do not establish structural breaks or the age of underlying surveys.
#'
#' @return A `dsir_trend` list. `results` has one row per series with its
#'   keys, endpoints, observation count, elapsed and missing years, absolute
#'   and relative endpoint changes, annual absolute change, fitted slope,
#'   terminal fit, AARR on the log scale and optional interval limits.
#'   Relative changes and AARRs are fractions. `trajectories` holds the
#'   supplied history through `end`, including observations before `start`.
#'   `diagnostics` gives a failure code or missing value and any review flags.
#'   `by` names the keys. `metadata` records settings and available provenance.
#' @seealso [dsir_project()], [dsir_assess()]
#' @export
#' @examples
#' rates <- data.frame(iso3 = rep(c("LAO", "PHL"), each = 3),
#'                     year = rep(c(2010, 2015, 2020), 2),
#'                     value_num = c(58, 42, 35, 32, 30, 28))
#' trend <- dsir_trend(rates, by = "iso3", ci = TRUE)
#' trend$results
#' trend$diagnostics
#' dsir_trend(rates, method = "endpoint", start = 2015)$results
dsir_trend <- function(data, by = NULL, year = "year", value = "value_num",
                       start = NULL, end = NULL,
                       method = c("regression", "endpoint"),
                       scale = c("log", "identity", "logit"),
                       bounds = NULL, unit = NULL, edition = NULL,
                       ci = FALSE, conf_level = 0.95) {
  method <- match.arg(method)
  scale <- match.arg(scale)
  .dsi_check_flag(ci, "ci")
  if (ci && method == "endpoint") {
    cli::cli_abort("Trend intervals require {.code method = 'regression'}.")
  }
  if (!.dsi_trend_scalar(conf_level) || conf_level <= 0 || conf_level >= 1) {
    cli::cli_abort("{.arg conf_level} must be strictly between zero and one.")
  }
  .dsi_trend_fit(data, by, year, value, start, end, method, scale, bounds,
                 unit, edition, ci, conf_level)
}

.dsi_trend_scalar <- function(x) {
  is.numeric(x) && is.null(dim(x)) && length(x) == 1L && is.finite(x)
}

.dsi_trend_year <- function(x, name) {
  if (!.dsi_trend_scalar(x) || x != trunc(x) || x < 1 || x > 9999) {
    cli::cli_abort("{.arg {name}} must be a single whole calendar year between 1 and 9999.")
  }
}

.dsi_trend_bounds <- function(scale, bounds) {
  if (is.null(bounds)) {
    return(switch(scale, log = c(0, Inf), identity = c(-Inf, Inf), logit = c(0, 1)))
  }
  if (!is.numeric(bounds) || !is.null(dim(bounds)) || length(bounds) != 2L ||
      anyNA(bounds) || bounds[1] >= bounds[2] ||
      (scale == "logit" && !is.finite(diff(bounds))) ||
      (scale == "log" && bounds[1] < 0)) {
    cli::cli_abort("Use increasing {.arg bounds}, finite for logit and non-negative for log.")
  }
  as.numeric(bounds)
}

.dsi_trend_flags <- function(...) {
  flags <- c(...)
  flags <- flags[!is.na(flags)]
  if (length(flags)) paste(flags, collapse = ", ") else NA_character_
}

# Recognise documented DSIR dimensions and common plain-table aliases.
# A new analysis must never pool a population simply because years differ.
.dsi_trend_input <- function(data, by, year, value, unit, edition) {
  if (!is.data.frame(data) || !nrow(data) || anyDuplicated(names(data)) ||
      anyNA(names(data)) || any(!nzchar(names(data)))) {
    cli::cli_abort("Supply a non-empty data frame with unique column names.")
  }
  for (arg in c("year", "value", "unit", "edition")) {
    label <- get(arg, inherits = FALSE)
    if (is.null(label) && arg %in% c("unit", "edition")) next
    if (!rlang::is_string(label) || !nzchar(trimws(label))) {
      cli::cli_abort("{.arg {arg}} must be a non-empty string.")
    }
  }
  if (year == value || !all(c(year, value) %in% names(data))) {
    cli::cli_abort("Specify distinct columns present in {.arg data} for {.arg year} and {.arg value}.")
  }
  metadata <- if (inherits(data, "dsir_data")) dsir_metadata(data) else
    attr(data, "dsir_metadata", exact = TRUE)
  x <- .dsi_data_plain(data)
  if (is.logical(x[[value]]) && all(is.na(x[[value]])) && is.null(dim(x[[value]]))) {
    x[[value]] <- rep(NA_real_, nrow(x))
  }
  for (field in c(year, value)) {
    if (!is.numeric(x[[field]]) || !is.null(dim(x[[field]]))) {
      cli::cli_abort("Column {.val {field}} must be a numeric vector.")
    }
  }
  years <- x[[year]]
  if (any(!is.finite(years) | years != trunc(years) | years < 1 | years > 9999)) {
    cli::cli_abort("Observation years must be whole calendar years between 1 and 9999.")
  }

  fields <- setdiff(names(x), c(year, value))
  spatial <- intersect(c("iso3", "location", "country", "location_name"), fields)
  present <- spatial[vapply(x[spatial], function(z) !all(is.na(z)), logical(1))]
  geography <- utils::head(present, 1L)
  strata <- union(fields[.dsi_data_roles(fields) == "dimension"],
                  intersect(fields, c("sex", "age", "age_group", "stratum", "residence")))
  strata <- setdiff(strata, c("iso3", "location", "location_name", "year"))
  keys <- union(geography, setdiff(strata, names(metadata$cleaning$aliases)))
  if (is.null(by)) {
    varying <- keys[vapply(x[keys], function(z) length(unique(z)) > 1L, logical(1))]
    by <- union(geography, varying)
  }
  if (!is.character(by) || anyNA(by) || anyDuplicated(by) || !all(by %in% fields)) {
    cli::cli_abort("Use distinct grouping column names present in the table for {.arg by}.")
  }
  reserved <- c("year", "value", "type", "start_year", "end_year", "start_value",
    "end_value", "n", "span", "missing_years", "absolute_change", "relative_change",
    "annual_change", "trend", "slope", "slope_lower", "slope_upper", "fitted_value",
    "aarr", "aarr_lower", "aarr_upper", "unit", "diagnostic", "flags", "target_year",
    "projected", "applied_slope", "anchor_value", "target", "status", "target_value",
    "baseline_value", "required_aarr", "gap", "target_id")
  clash <- intersect(by, reserved)
  if (length(clash)) cli::cli_abort("Rename reserved grouping columns {.val {clash}}.")
  for (key in by) {
    k <- x[[key]]
    if (!is.atomic(k) || !is.null(dim(k)) || anyNA(k) || any(!nzchar(trimws(as.character(k))))) {
      cli::cli_abort("Grouping column {.val {key}} must contain complete scalar keys.")
    }
  }
  # Reuse the cleaned-data safeguards for omitted fields, time precision,
  # measurement basis, recorded aliases and post-cleaning changes.
  info <- .dsi_plot_context(x, metadata, by, interval = FALSE, require_indicator = FALSE)
  u <- if (identical(info$unit, "Value (unit not recorded)")) NA_character_ else info$unit
  if (!is.null(unit) && !is.na(u) && unit != u) {
    cli::cli_abort("Supplied {.arg unit} conflicts with recorded units.")
  }
  if (is.null(unit)) unit <- u
  identity <- intersect(c("source", "provider", "id", "indicator", "indicator_id",
                          "series", "scope", "edition", "measure_field",
                          "attr_unit_mult", "attr_unit_multiplier", "attr_unitmult",
                          "attr_unitmultiplier", "spatial_type"), fields)
  varying <- function(nm) length(unique(x[[nm]])) > 1L
  mixed <- identity[vapply(identity, varying, logical(1))]
  if (length(mixed)) cli::cli_abort("Select one indicator and edition. Mixed fields {.val {mixed}}.")
  omitted <- setdiff(intersect(c("sex", "age", "age_group", "stratum", "residence"), fields), by)
  if (any(vapply(omitted, varying, logical(1)))) {
    cli::cli_abort("Include varying population strata in {.arg by} or select one stratum.")
  }
  groups <- if (length(by)) vctrs::vec_group_loc(x[by])$loc else list(seq_len(nrow(x)))
  if (length(geography) && !geography %in% by &&
      any(vapply(groups, function(i) length(unique(x[[geography]][i])) > 1L, logical(1)))) {
    cli::cli_abort("Include the country or location in {.arg by}.")
  }
  fixed <- function(nm) {
    if (nm %in% fields && !varying(nm)) as.character(x[[nm]][1L]) else NA_character_
  }
  context <- union(identity, strata)
  context <- context[!vapply(context, varying, logical(1))]
  recorded <- fixed("edition")
  if (is.null(edition)) edition <- recorded
  if (!is.na(recorded) && edition != recorded) {
    cli::cli_abort("Supplied {.arg edition} conflicts with the recorded release.")
  }
  id <- fixed("indicator_id")
  if (is.na(id)) id <- fixed("id")
  meta <- list(unit = unit, edition = edition, indicator_id = id, series = fixed("series"),
               indicator = fixed("indicator"), scope = fixed("scope"),
               context = lapply(x[context], function(v) as.character(v[1L])),
               year = year, value = value, provenance = metadata)
  list(x = x, groups = groups, by = by, meta = meta)
}

.dsi_trend_transform <- function(v, scale, bounds) {
  switch(scale, log = log(v), identity = v,
         logit = log(v - bounds[1]) - log(bounds[2] - v))
}

.dsi_trend_inverse <- function(z, scale, bounds) {
  switch(scale, log = exp(z), identity = z,
         logit = bounds[1] + diff(bounds) * stats::plogis(z))
}

# Estimate the signed slope and fitted terminal point on the selected scale.
.dsi_trend_model <- function(t, v, method, scale, bounds, ci, conf_level) {
  limits <- rep(NA_real_, 2L)
  last <- length(v)
  z <- .dsi_trend_transform(v, scale, bounds)
  fitted <- v[last]
  if (method == "endpoint" || last == 2L) {
    # The exact two-point fit avoids numerical error in a zero-residual
    # regression. A ratio retains precision when log levels nearly agree.
    delta <- z[last] - z[1L]
    if (scale == "log") {
      ratio <- v[last] / v[1L]
      if (is.finite(ratio) && ratio >= .Machine$double.xmin) delta <- log(ratio)
    }
    slope <- delta / (t[last] - t[1L])
  } else {
    # Centre years to avoid fitting a large intercept at calendar year zero.
    elapsed <- t - mean(t)
    deviation <- z - mean(z)
    ss <- sum(elapsed^2)
    slope <- sum(elapsed * deviation) / ss
    fitted <- .dsi_trend_inverse(mean(z) + slope * elapsed[last], scale, bounds)
    if (ci && last > 2L) {
      se <- sqrt(sum((deviation - slope * elapsed)^2) / ((last - 2) * ss))
      limits <- slope + c(-1, 1) * stats::qt((1 + conf_level) / 2, df = last - 2L) * se
      limits[!is.finite(limits)] <- NA_real_
    }
  }
  if (all(v == v[1L])) {
    slope <- 0
    fitted <- v[last]
    if (ci && last > 2L) limits[] <- 0
  }
  rate <- NA_real_
  rate.limits <- rep(NA_real_, 2L)
  if (scale == "log") {
    # Avoid tiny spurious declines from an intercept-only series.
    rate <- if (slope == 0) 0 else aarr(t, v, method = if (last == 2L) "endpoint" else method)
    if (!is.finite(rate)) rate <- -expm1(slope)
    rate.limits <- -expm1(rev(limits))
    rate.limits[!is.finite(rate.limits)] <- NA_real_
    if (!is.finite(rate)) rate <- NA_real_
  }
  list(slope = slope, limits = limits, fitted = fitted, rate = rate, rate_limits = rate.limits)
}

.dsi_trend_one <- function(t, v, start, end, method, scale, bounds, ci, conf_level, latest) {
  repeated <- duplicated(t) | duplicated(t, fromLast = TRUE)
  last <- if (!is.null(end)) as.integer(end) else if (any(!is.na(v))) max(t[!is.na(v)]) else t[length(t)]
  observed <- t[t <= last & !is.na(v)]
  first <- if (!is.null(start)) as.integer(start) else if (length(observed)) min(observed) else last
  # Never average distinct observations sharing a year.
  v[repeated] <- NA_real_
  keep <- t >= first & t <= last & !is.na(v)
  y <- t[keep]
  z <- v[keep]
  n <- length(y)
  v0 <- v[match(first, t)]
  vt <- v[match(last, t)]
  span <- last - first
  valid <- function(value) {
    is.finite(value) && value >= bounds[1L] && value <= bounds[2L]
  }
  if (!valid(v0) || first > last) v0 <- NA_real_
  if (!valid(vt)) vt <- NA_real_
  diagnostic <- if (any(repeated & t >= first & t <= last)) {
    "duplicate_year"
  } else if (any(!is.finite(z))) {
    "non_finite"
  } else if (any(z < bounds[1L] | z > bounds[2L])) {
    "outside_bounds"
  } else if (!is.null(start) && is.na(v0)) {
    "missing_start"
  } else if (!is.null(end) && is.na(vt)) {
    "missing_end"
  } else if (!n) {
    "no_data"
  } else if (method != "constant" && scale == "log" && any(z <= 0)) {
    "non_positive"
  } else if (method != "constant" && scale == "logit" && any(z %in% bounds)) {
    "logit_boundary"
  } else if (method != "constant" && n < 2L) {
    "insufficient_data"
  } else NA_character_
  slope <- fitted <- rate <- NA_real_
  limits <- rate.limits <- rep(NA_real_, 2L)
  if (is.na(diagnostic) && method != "constant") {
    model <- .dsi_trend_model(y, z, method, scale, bounds, ci, conf_level)
    if (!is.finite(model$slope) || !is.finite(model$fitted)) {
      diagnostic <- "non_finite_fit"
    } else {
      slope <- model$slope
      fitted <- model$fitted
      limits <- model$limits
      rate <- model$rate
      rate.limits <- model$rate_limits
    }
  }
  change <- if (n >= 2L && span > 0L) vt - v0 else NA_real_
  delta <- diff(z)
  gaps <- if (span >= 0L) span + 1L - n else NA_integer_
  flags <- .dsi_trend_flags(
    if (n < 3L) "sparse",
    if (isTRUE(gaps > 0L)) "gaps",
    if (latest - last >= 5L) "older_series",
    if (any(delta > 0, na.rm = TRUE) && any(delta < 0, na.rm = TRUE)) "direction_reversal"
  )
  result <- tibble::tibble(
    start_year = first, end_year = last, start_value = v0, end_value = vt,
    n = n, span = if (span >= 0L) span else NA_integer_, missing_years = gaps,
    absolute_change = change,
    relative_change = if (isTRUE(v0 != 0)) change / v0 else NA_real_,
    annual_change = if (isTRUE(span > 0L)) change / span else NA_real_,
    trend = if (is.na(slope)) NA_character_ else if (slope > 0) "increasing" else
      if (slope < 0) "decreasing" else "stable",
    slope = slope, slope_lower = limits[1], slope_upper = limits[2],
    fitted_value = fitted, aarr = rate, aarr_lower = rate.limits[1],
    aarr_upper = rate.limits[2], diagnostic = diagnostic, flags = flags
  )
  h <- t <= last & !duplicated(t)
  v[!is.finite(v) | v < bounds[1L] | v > bounds[2L]] <- NA_real_
  history <- tibble::tibble(year = t[h], value = v[h], type = rep("historical", sum(h)))
  list(result = result, history = history)
}

.dsi_trend_fit <- function(data, by, year, value, start, end, method, scale,
                           bounds, unit, edition, ci, conf_level) {
  if (!is.null(start)) .dsi_trend_year(start, "start")
  if (!is.null(end)) .dsi_trend_year(end, "end")
  if (!is.null(start) && !is.null(end) && start > end) {
    cli::cli_abort("{.arg start} must be no later than {.arg end}.")
  }
  bounds <- .dsi_trend_bounds(scale, bounds)
  input <- .dsi_trend_input(data, by, year, value, unit, edition)
  x <- input$x
  by <- input$by
  t <- as.integer(x[[year]])
  v <- as.numeric(x[[value]])
  latest <- if (is.null(end)) max(t) else end
  fits <- lapply(input$groups, function(idx) {
    i <- idx[order(t[idx])]
    .dsi_trend_one(t[i], v[i], start, end, method, scale, bounds, ci, conf_level, latest)
  })
  keys <- x[vapply(input$groups, function(i) i[1L], integer(1)), by, drop = FALSE]
  result <- vctrs::vec_rbind(!!!lapply(fits, "[[", "result"))
  result$unit <- input$meta$unit
  result <- vctrs::vec_cbind(keys, result)
  history <- lapply(fits, "[[", "history")
  index <- rep(seq_along(history), vapply(history, nrow, integer(1)))
  paths <- vctrs::vec_cbind(keys[index, , drop = FALSE], vctrs::vec_rbind(!!!history))
  meta <- c(input$meta, list(start = start, end = end, method = method, scale = scale,
    bounds = bounds, ci = ci, conf_level = conf_level,
    package_version = as.character(utils::packageVersion("DSIR"))))
  structure(list(results = result, trajectories = paths, by = by, metadata = meta,
    diagnostics = result[c(by, "diagnostic", "flags")]), class = c("dsir_trend", "dsir_analysis"))
}
