#' Inspect and Plot Indicator Analyses
#'
#' Print an analysis, extract a plain results table, summarise outcomes or
#' draw deterministic paths and gaps. Methods work locally.
#'
#' @name dsir_analysis
#' @param x,object Output of [dsir_trend()], [dsir_project()], [dsir_assess()]
#'   or [dsir_compare()].
#' @param ... Further arguments for printing the results tibble. Reserved
#'   for the other methods.
#' @param row.names Optional row names for the data frame.
#' @param optional Passed to [as.data.frame()].
#' @param compact Set to `TRUE` for a one-row assessment summary. Counts
#'   of current and target-year attainment have separate known denominators.
#'   `at_risk` counts series meeting the rule now but missing a future deadline.
#'   The default status counts and comparison flows are unchanged.
#' @param y Unused. Leave as `NULL`.
#' @param type Use `"trajectory"` for series panels. An assessment also
#'   supports `"gap"` for signed target gaps and `"pace"` for historical
#'   and required annual percentage reductions on the log scale.
#'   Use `"revision"` on a [dsir_compare()] result to plot the three
#'   target-year estimates and their corresponding thresholds.
#' @param country Optional vector of codes when `iso3` is a grouping column.
#' @param title,subtitle,ylab,caption Optional strings passed to the plot.
#' @details
#' Points mark supplied observations. Lines break across missing years.
#' A dashed segment extends the selected scenario from its anchor.
#' External point estimates are drawn without interpolating a series.
#' A dotted reference line marks each resolved threshold. A required path
#' describes the pace needed to reach the threshold. No forecast intervals
#' or probabilities are implied. Comparison panels show A (old), B (revised)
#' and C (extended). Different scenarios can share the same history.
#'
#' @return `print()` returns the input invisibly. `summary()` returns a
#'   tibble of trend or status counts, projection coverage, or comparison
#'   flows. `as.data.frame()` extracts the series results. `plot()` returns
#'   a ggplot. The original object retains the settings and diagnostics.
#'   The compact summary counts `current_met` out of `current_known` and
#'   `projected_met` out of `projected_known`. These totals overlap with
#'   the status counts. `rounding_risk` counts target-year display ties.
#'   For a past deadline, the target-year decision uses the historical value.
#' @examples
#' rates <- data.frame(iso3 = rep(c("AAA", "BBB"), each = 3),
#'                     year = rep(2022:2024, 2), value_num = c(36, 35, 32, 29, 27, 26))
#' p <- dsir_project(rates, unit = "per 1000 live births")
#' a <- dsir_assess(p, dsir_target("3.2.1"))
#' summary(a)
#' summary(a, compact = TRUE)
#' as.data.frame(a)[c("iso3", "gap", "status")]
#' plot(a)
#' plot(a, type = "pace")
NULL

#' @rdname dsir_analysis
#' @export
print.dsir_analysis <- function(x, ...) {
  label <- switch(class(x)[1L],
    dsir_trend = "Historical trend",
    dsir_projection = "Deterministic projection",
    dsir_assessment = "Target assessment",
    dsir_assessment_comparison = "Assessment comparison")
  cat(label, "|", nrow(x$results), "series |", x$metadata$method, "|", x$metadata$scale, "\n")
  if (!is.null(x$target)) cat("Target", x$target$year, "|", x$target$unit, "\n")
  if (!is.null(x$flows)) {
    print(x$flows, ...)
  } else {
    show <- c(x$by, "start_year", "end_year", "end_value", "aarr", "target_year",
              "projected", "target_value", "status", "diagnostic", "assessment_diagnostic")
    print(x$results[intersect(show, names(x$results))], ...)
    if (inherits(x, "dsir_assessment") && !is.null(x$metadata$digits)) {
      n <- sum(x$results$rounding_risk | x$results$current_rounding_risk, na.rm = TRUE)
      if (n > 0L) {
        cat("Rounding to", x$metadata$digits, "decimal places hides a gap in", n,
            "series. Check rounding_risk and current_rounding_risk.\n")
      }
    }
  }
  invisible(x)
}

#' @rdname dsir_analysis
#' @export
as.data.frame.dsir_analysis <- function(x, row.names = NULL, optional = FALSE, ...) {
  out <- as.data.frame(x$results, optional = optional, ...)
  if (!is.null(row.names)) row.names(out) <- row.names
  out
}

#' @rdname dsir_analysis
#' @export
summary.dsir_analysis <- function(object, ..., compact = FALSE) {
  rlang::check_dots_empty()
  if (!rlang::is_bool(compact)) cli::cli_abort("Use TRUE or FALSE for {.arg compact}.")
  if (compact) {
    if (!inherits(object, "dsir_assessment")) {
      cli::cli_abort("Use {.arg compact} with a target assessment.")
    }
    r <- object$results
    # Saved 1.1.0 objects predate the display check. Use whole units for them.
    ties <- r[["rounding_risk"]] %||% .dsi_rounding_risk(r$projected, r$target_value, 0L)
    return(tibble::tibble(
      total = nrow(r), current_known = sum(!is.na(r$current_met)),
      current_met = sum(r$current_met, na.rm = TRUE),
      projected_known = sum(!is.na(r$projected_met)),
      projected_met = sum(r$projected_met, na.rm = TRUE),
      at_risk = sum(r$status == "at_risk"), rounding_risk = sum(ties, na.rm = TRUE),
      achieved = sum(r$status == "achieved"), on_track = sum(r$status == "on_track"),
      acceleration_needed = sum(r$status == "acceleration_needed"),
      not_met = sum(r$status == "not_met"), insufficient_data = sum(r$status == "insufficient_data")
    ))
  }
  if (!is.null(object$flows)) return(object$flows)
  r <- object$results
  groups <- switch(class(object)[1L],
    dsir_assessment = r$status,
    dsir_trend = r$trend,
    dsir_projection = ifelse(is.finite(r$projected), "available", "unavailable"))
  groups[is.na(groups)] <- "unavailable"
  counts <- table(groups)
  tibble::tibble(outcome = names(counts), n = as.integer(counts))
}

#' @rdname dsir_analysis
#' @export
plot.dsir_analysis <- function(x, y = NULL, ..., type = c("trajectory", "gap", "pace", "revision"),
                               country = NULL, title = NULL, subtitle = NULL,
                               ylab = NULL, caption = NULL) {
  rlang::check_dots_empty()
  if (!is.null(y)) cli::cli_abort("Leave {.arg y} empty.")
  type <- match.arg(type)
  for (label in list(title, subtitle, ylab, caption)) {
    if (!is.null(label) && !rlang::is_string(label)) cli::cli_abort("Plot labels must be strings.")
  }
  if (type %in% c("gap", "pace") && !inherits(x, "dsir_assessment")) {
    cli::cli_abort("Use {.fn dsir_assess} before plotting gaps or required pace.")
  }
  if (!is.null(country) && (!"iso3" %in% x$by || !is.character(country) ||
      !length(country) || anyNA(country) || !all(country %in% x$results$iso3))) {
    cli::cli_abort("Select available {.field iso3} codes from a country analysis.")
  }
  if (type == "revision") {
    if (!inherits(x, "dsir_assessment_comparison")) {
      cli::cli_abort("Use {.fn dsir_compare} before plotting revisions.")
    }
    return(.dsi_revision_plot(x, country, title, subtitle, ylab, caption))
  }
  subset_country <- function(data) {
    if (is.null(country)) data else data[data$iso3 %in% country, , drop = FALSE]
  }
  rows <- subset_country(x$results)
  panels <- if (length(x$by)) {
    make.unique(do.call(paste, c(unname(as.list(rows[x$by])), sep = " / ")))
  } else "Series"
  unit <- x$target$unit %||% x$metadata$unit
  if (is.null(unit) || is.na(unit)) unit <- "Value"
  if (type != "trajectory") {
    return(.dsi_assessment_plot(x, rows, panels, type, title, subtitle, ylab, caption))
  }
  if (inherits(x, "dsir_assessment")) {
    status <- gsub("_", " ", rows$status, fixed = TRUE)
    panels <- paste0(panels, "  |  ", status)
  }
  panels_for <- function(data) {
    if (length(x$by)) panels[vctrs::vec_match(data[x$by], rows[x$by])] else rep("Series", nrow(data))
  }
  comparison <- inherits(x, "dsir_assessment_comparison")
  fits <- if (comparison) x$assessments else list(A = x)
  paths <- lapply(names(fits), function(tag) {
    fit <- fits[[tag]]
    r <- subset_country(fit$results)
    z <- subset_country(fit$trajectories)
    if (!nrow(r)) return(NULL)
    path <- tibble::tibble(series = panels_for(z), year = z$year, value = z$value,
                           type = z$type)
    if ("anchor_value" %in% names(r)) {
      use <- which(is.finite(r$anchor_value) & is.finite(r$applied_slope))
      anchor <- tibble::tibble(series = panels_for(r)[use], year = r$end_year[use],
                               value = r$anchor_value[use], type = rep("projected", length(use)))
      path <- vctrs::vec_rbind(path, anchor)
    }
    goal <- if ("target_value" %in% names(r)) r$target_value else rep(NA_real_, nrow(r))
    rule <- tibble::tibble(series = panels_for(r), goal = goal, end_year = r$end_year)
    if (comparison) {
      last <- if (tag == "C") x$metadata$new_end else x$metadata$end
      label <- paste(switch(tag, A = "A  Earlier", B = "B  Revised", C = "C  Extended"),
                     "to", last)
      path$stage <- rep(label, nrow(path))
      rule$stage <- label
    }
    list(path = path, rule = rule)
  })
  data <- vctrs::vec_rbind(!!!lapply(paths, function(z) z$path))
  limits <- vctrs::vec_rbind(!!!lapply(paths, function(z) z$rule))
  if (!any(is.finite(data$value))) cli::cli_abort("No finite values to display.")
  data <- data[is.finite(data$value), , drop = FALSE]
  cutoffs <- limits[is.finite(limits$end_year), , drop = FALSE]
  limits <- limits[is.finite(limits$goal), , drop = FALSE]
  ord <- order(data$series, data$type, data$year)
  if (comparison) ord <- order(data$series, data$stage, data$type, data$year)
  data <- data[ord, ]
  data$run <- cumsum(c(TRUE, diff(data$year) != 1 |
    diff(vctrs::vec_group_id(data[intersect(c("series", "type", "stage"), names(data))])) != 0))
  multi <- duplicated(data$run) | duplicated(data$run, fromLast = TRUE)
  name <- c(historical = "History", projected = "Scenario", target = "Required path")
  data$type <- factor(data$type, levels = names(name), labels = name)
  colour <- c("History" = "#233E52", "Scenario" = "#0072B2", "Required path" = "#D55E00")
  style <- c("History" = "solid", "Scenario" = "dashed", "Required path" = "dotdash")
  p <- ggplot2::ggplot(data, ggplot2::aes(.data$year, .data$value, colour = .data$type))
  if (any(data$type == "Scenario") && nrow(cutoffs)) {
    p <- p + ggplot2::geom_vline(data = cutoffs, ggplot2::aes(xintercept = .data$end_year),
                                 colour = "grey75", linewidth = 0.4)
  }
  if (nrow(limits)) {
    p <- p + ggplot2::geom_hline(data = limits, ggplot2::aes(yintercept = .data$goal),
                                 colour = "grey35", linetype = "dotted")
  }
  if (any(multi)) {
    p <- p + ggplot2::geom_line(data = data[multi, ],
      ggplot2::aes(linetype = .data$type, group = .data$run), linewidth = 0.8)
  }
  line_types <- names(style)[names(style) %in% data$type[multi]]
  show <- names(style)[names(style) %in% data$type]
  if (length(line_types)) {
    p <- p + ggplot2::scale_linetype_manual(values = style, guide = "none")
  }
  points <- data$type == "History" | !multi
  p <- p + ggplot2::geom_point(data = data[points, ], size = 1.8, show.legend = TRUE) +
    ggplot2::scale_colour_manual(values = colour, name = NULL, limits = show,
      guide = ggplot2::guide_legend(override.aes = list(
        linetype = unname(style[show]),
        shape = ifelse(show == "History" | !show %in% line_types, 16, NA_integer_)))) +
    ggplot2::scale_x_continuous(breaks = function(x) {
      ticks <- pretty(x, n = 4)
      ticks[ticks == trunc(ticks)]
    })
  if (comparison) {
    p <- p + ggplot2::facet_grid(rows = ggplot2::vars(.data$series),
                                  cols = ggplot2::vars(.data$stage))
  } else if (length(x$by)) {
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$series))
  }
  headline <- if (comparison) "Assessment across editions" else if (!is.null(x$target)) {
    paste("Progress towards the", x$target$year, "target")
  } else if (inherits(x, "dsir_projection")) "Deterministic projection" else "Historical series"
  note <- if (comparison) paste(x$metadata$editions, collapse = " to ") else NULL
  foot <- if (nrow(limits)) {
    rule <- if (length(unique(limits$goal)) == 1L) {
      paste(x$target$comparator, format(limits$goal[1L], digits = 6))
    } else "varies by series or edition"
    paste("Dotted line: target", rule, "in", x$target$year)
  }
  p + theme_dsi(grid = "y") +
    ggplot2::theme(panel.spacing = grid::unit(1.2, "lines"),
                   plot.background = ggplot2::element_rect(fill = "white", colour = NA)) +
    ggplot2::labs(x = NULL, y = ylab %||% unit,
    title = title %||% headline, subtitle = subtitle %||% note, caption = caption %||% foot)
}

.dsi_assessment_plot <- function(x, r, panels, type, title, subtitle, ylab, caption) {
  if (type == "gap") {
    keep <- is.finite(r$gap)
    if (!any(keep)) cli::cli_abort("No finite gaps to display.")
    d <- tibble::tibble(series = panels[keep], gap = r$gap[keep])
    d$series <- factor(d$series, levels = d$series[order(d$gap)])
    return(ggplot2::ggplot(d, ggplot2::aes(.data$gap, .data$series)) +
      ggplot2::geom_vline(xintercept = 0, colour = "grey55") +
      ggplot2::geom_col(fill = "#0072B2", width = 0.65, orientation = "y") +
      theme_dsi(grid = "x") + ggplot2::labs(x = x$target$unit, y = ylab,
        title = title %||% paste("Gap in", x$target$year),
        subtitle = subtitle %||% "Positive values indicate a shortfall.", caption = caption))
  }
  if (x$metadata$scale != "log" || x$target$direction != "lower" ||
      !"aarr" %in% names(r)) cli::cli_abort("Pace plots require a log-scale reduction target.")
  keep <- is.finite(r$aarr) & is.finite(r$required_aarr)
  if (!any(keep)) cli::cli_abort("No comparable annual reductions to display.")
  d <- tibble::tibble(series = panels[keep], historical = r$aarr[keep] * 100,
                       required = r$required_aarr[keep] * 100)
  d$series <- factor(d$series, levels = d$series[order(d$required - d$historical)])
  ggplot2::ggplot(d, ggplot2::aes(y = .data$series)) +
    ggplot2::geom_segment(ggplot2::aes(x = .data$historical, xend = .data$required,
                                       yend = .data$series), colour = "grey60") +
    ggplot2::geom_point(ggplot2::aes(x = .data$historical, colour = "Historical"), size = 3) +
    ggplot2::geom_point(ggplot2::aes(x = .data$required, colour = "Required"),
                        shape = 17, size = 3) +
    ggplot2::scale_colour_manual(values = c(Historical = "#0072B2", Required = "#D55E00"),
                                  name = NULL) +
    theme_dsi(grid = "x") + ggplot2::labs(x = "Average annual reduction (%)", y = ylab,
      title = title %||% "Historical and required pace", subtitle = subtitle, caption = caption)
}
