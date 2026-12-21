#' Compare Target Assessments Across Two Data Editions
#'
#' Repeat an assessment for the same years before extending the period.
#' This is an offline sensitivity analysis of deterministic scenarios.
#'
#' @param old,new Two annual data frames, cleaned DSIR tables, or two
#'   in-memory [data_snapshot()] objects. Snapshots must pass the checks
#'   in [compare_snapshots()] and are cleaned before analysis. For plain
#'   tables the caller must verify the same definition, scope and units.
#' @param target A single [dsir_target()] specification, applied throughout.
#' @inheritParams dsir_project
#' @param start,end Common first and last year for A and B. The defaults are
#'   the earliest and latest years in the entire old table. Set both explicitly
#'   for a window shared by series with different periods of coverage.
#' @param new_end Last year for C, by default the latest year in the new table.
#'   Must be at least `end` and no later than the target year.
#' @param editions Two distinct labels in chronological order. Required
#'   for tables. For snapshots, the default labels identify the two inputs,
#'   without making assumptions about publication dates.
#' @param official_old,official_new Optional pair of data frames with the same
#'   series keys and a logical `met` column. TRUE means the published assessment
#'   indicates attainment or expected attainment by the deadline. Missing
#'   entries are unknown. Use published decisions, never rounded projections.
#'
#' @details
#' A uses the earlier edition through `end`. B uses the later edition through
#' the same year. C uses the later edition through `new_end`. All start in
#' the same year. The regression comparison A to B requires the same set of
#' usable fitting years. For endpoint fits only the two endpoints matter.
#' An unmatched series or unequal fitting support cannot be counted as a
#' fixed-period change. The target itself may change with a revised baseline.
#' Inspect the three thresholds before interpreting a crossing.
#'
#' The three comparisons describe changes under a specified rule. They do
#' not identify the causes of published decisions or measure prediction
#' accuracy. The latest historical year is distinct from the publication date.
#' @return A `dsir_assessment_comparison` list. `results` has one row per
#'   series in either edition, including `projected_a`, `projected_b`,
#'   `projected_c`, the three target values, judgements and signed changes.
#'   `revision_changed`, `extension_changed` and `overall_changed` refer
#'   to binary projected attainment in A vs B, B vs C and A vs C respectively.
#'   Unknown comparisons are NA. `flows` counts entries into and exits from
#'   the group projected to miss the target. Net equals entries minus exits.
#'   Offset counts movements hidden by cancellation within each comparison.
#'   `table` gives three rows per series in `stage` order (A, B, C), including
#'   `edition`, `start_year`, `end_year`, `target_year`, `projected`,
#'   `target_value`, `projected_met`, `status`, `unit` and the assessment
#'   diagnostic. Missing stages remain visible. `common_years` describes A/B
#'   support and `revision_comparable` additionally requires both decisions.
#'   Both flags refer to the same A/B pair on all three rows. A key whose name
#'   clashes with a table field receives a unique numeric suffix in this table.
#'   Use `plot(change, type = "revision")` to see each value and threshold.
#'   `assessments` contains all three complete assessments. `trajectories`,
#'   `by`, `diagnostics` and `metadata` support inspection and plotting.
#' @seealso [dsir_assess()], [compare_snapshots()], [dsir_analysis]
#' @export
#' @examples
#' old <- data.frame(year = 2018:2020, value_num = c(45, 43, 42))
#' new <- data.frame(year = 2018:2021, value_num = c(45, 42, 39, 38))
#' goal <- dsir_target("3.2.1")
#' change <- dsir_compare(old, new, goal, method = "endpoint",
#'                        unit = "per 1000 live births", editions = c("v1", "v2"))
#' change$results
#' change$flows
#' change$table
#' plot(change, type = "revision")
dsir_compare <- function(old, new, target, by = NULL, year = "year", value = "value_num",
                         start = NULL, end = NULL, new_end = NULL,
                         method = c("regression", "endpoint", "constant"),
                         scale = c("log", "identity", "logit"), bounds = NULL,
                         unit = NULL, anchor = c("latest", "fitted"),
                         worsening = c("continue", "hold"), rate = NULL,
                         editions = NULL, official_old = NULL, official_new = NULL) {
  method <- match.arg(method)
  scale <- match.arg(scale)
  anchor <- match.arg(anchor)
  worsening <- match.arg(worsening)
  if (!inherits(target, "dsir_target")) cli::cli_abort("Use {.fn dsir_target} for {.arg target}.")
  snapshots <- c(inherits(old, "dsir_data_snapshot"), inherits(new, "dsir_data_snapshot"))
  evidence <- NULL
  if (any(snapshots)) {
    if (!all(snapshots)) cli::cli_abort("Provide two snapshots or two annual tables.")
    evidence <- compare_snapshots(old, new)$summary
    old <- .dsi_cmp_clean(old)
    new <- .dsi_cmp_clean(new)
    editions <- editions %||% c("old", "new")
  }
  if (!is.character(editions) || length(editions) != 2L || anyNA(editions) ||
      any(!nzchar(trimws(editions))) || anyDuplicated(trimws(editions))) {
    cli::cli_abort("Supply two distinct {.arg editions} in chronological order.")
  }
  years <- function(x) {
    if (!is.data.frame(x) || !nrow(x) || !rlang::is_string(year) ||
        !is.numeric(x[[year]]) || !all(is.finite(x[[year]]))) {
      cli::cli_abort("Each edition needs a non-empty annual table with finite numeric years.")
    }
    x[[year]]
  }
  dates <- years(old)
  update <- years(new)
  start <- start %||% min(dates)
  end <- end %||% max(dates)
  new_end <- new_end %||% max(update)
  if (!all(vapply(list(start, end, new_end), function(x) {
    is.numeric(x) && length(x) == 1L && is.finite(x) && x == trunc(x)
  }, logical(1))) || start > end || end > new_end || new_end > target$year) {
    cli::cli_abort("Require whole years with start <= end <= new_end <= target year.")
  }
  assess <- function(data, last, edition) {
    p <- dsir_project(data, to = target$year, by = by, year = year, value = value,
                      start = start, end = last, method = method, scale = scale,
                      bounds = bounds, unit = unit, edition = edition, anchor = anchor,
                      worsening = worsening, direction = target$direction, rate = rate)
    dsir_assess(p, target)
  }
  a <- assess(old, end, editions[[1L]])
  b <- assess(new, end, editions[[2L]])
  if (!identical(a$by, b$by)) {
    cli::cli_abort("Series keys differ across editions. Supply the same explicit {.arg by} columns.")
  }
  by <- a$by
  reserved <- c("assessment", "common_years", "historical_revision", "projection_revision",
                "threshold_revision", "extension_effect", "overall_change", "official_old",
                "official_new", "revision_concordant", "met", "revision_changed",
                "extension_changed", "overall_changed", "official_changed")
  if (any(by %in% reserved | grepl("^(projected|met|target|status|current|reason)_[abc]$", by))) {
    cli::cli_abort("Rename grouping fields that conflict with the comparison output.")
  }
  .dsi_cmp_context(old, new, by)
  c_fit <- if (new_end == end) b else assess(new, new_end, editions[[2L]])
  fits <- list(A = a, B = b, C = c_fit)
  keys <- .dsi_cmp_union(a$results, b$results, by)
  positions <- lapply(fits, function(x) .dsi_cmp_match(keys, x$results, by))
  observed <- !is.na(positions$A) & !is.na(positions$B)
  common <- observed
  if (method == "regression" && (is.null(rate) || anchor == "fitted")) {
    support <- function(x) {
      z <- x$trajectories
      z <- z[z$type == "historical" & z$year >= start & z$year <= end & is.finite(z$value), ]
      i <- .dsi_cmp_match(z, keys, by)
      split(z$year, factor(i, levels = seq_len(nrow(keys))))
    }
    common <- common & unname(mapply(setequal, support(a), support(b)))
  }
  result <- .dsi_cmp_results(fits, keys, by, positions, observed, common)
  if (xor(is.null(official_old), is.null(official_new))) {
    cli::cli_abort("Supply both official tables or neither.")
  }
  pairs <- list(revision = c("met_a", "met_b"), extension = c("met_b", "met_c"),
                overall = c("met_a", "met_c"))
  if (!is.null(official_old)) {
    lookup <- function(tab) {
      if (!is.data.frame(tab) || !all(c(by, "met") %in% names(tab)) || !is.logical(tab$met) ||
          anyDuplicated(tab[by]) || (!length(by) && nrow(tab) != 1L)) {
        cli::cli_abort("Each official table needs unique series keys and a logical {.field met} column.")
      }
      tab$met[.dsi_cmp_match(keys, tab, by)]
    }
    result$official_old <- lookup(official_old)
    result$official_new <- lookup(official_new)
    pairs$official <- c("official_old", "official_new")
  }
  flows <- vector("list", length(pairs))
  names(flows) <- names(pairs)
  for (label in names(pairs)) {
    left <- result[[pairs[[label]][1L]]]
    right <- result[[pairs[[label]][2L]]]
    if (label == "revision") right[!common] <- NA
    result[[paste0(label, "_changed")]] <- left != right
    flows[[label]] <- .dsi_cmp_flow(label, left, right)
  }
  if (!is.null(official_old)) {
    result$revision_concordant <- result$official_changed & result$revision_changed &
      result$official_old == result$met_a & result$official_new == result$met_b
  }
  paths <- lapply(names(fits), function(tag) {
    path <- fits[[tag]]$trajectories
    path$assessment <- rep(tag, nrow(path))
    path
  })
  list_out <- list(results = result, by = by, target = target, assessments = fits,
                   flows = vctrs::vec_rbind(!!!flows),
                   trajectories = vctrs::vec_rbind(!!!paths),
                   diagnostics = result[c(by, "diagnostic", "common_years")],
                   metadata = list(editions = editions, start = start, end = end,
                                   new_end = new_end, method = method, scale = scale,
                                   snapshots = evidence, settings = lapply(fits, function(f) f$metadata)))
  list_out$table <- .dsi_revision_table(list_out)
  structure(list_out, class = c("dsir_assessment_comparison", "dsir_analysis"))
}

# Reshape the already aligned values so the table and flows use identical pairs.
.dsi_revision_table <- function(x) {
  r <- x$results
  m <- x$metadata
  stack <- function(prefix) {
    columns <- r[paste0(prefix, c("_a", "_b", "_c"))]
    as.vector(do.call(rbind, unname(as.list(columns))))
  }
  n <- nrow(r)
  reason <- stack("reason")
  status <- stack("status")
  reason[is.na(status)] <- "unmatched_series"
  data <- tibble::tibble(
    stage = rep(c("A", "B", "C"), n),
    edition = rep(unname(m$editions[c(1, 2, 2)]), n),
    start_year = m$start, end_year = rep(c(m$end, m$end, m$new_end), n),
    target_year = x$target$year, projected = stack("projected"),
    target_value = stack("target"), projected_met = stack("met"),
    status = status, unit = x$target$unit, assessment_diagnostic = reason,
    common_years = rep(r$common_years, each = 3L),
    revision_comparable = rep(!is.na(r$revision_changed), each = 3L))
  if (!length(x$by)) return(data)
  keys <- r[rep(seq_len(n), each = 3L), x$by, drop = FALSE]
  names(keys) <- make.unique(c(names(data), x$by))[-seq_along(data)]
  vctrs::vec_cbind(keys, data)
}

.dsi_revision_plot <- function(x, country = NULL, title = NULL, subtitle = NULL,
                               ylab = NULL, caption = NULL) {
  # Rebuild only for saved comparisons made before the table was introduced.
  d <- x$table %||% .dsi_revision_table(x)
  if (!is.null(country)) d <- d[d$iso3 %in% country, ]
  if (!any(is.finite(d$projected) | is.finite(d$target_value))) {
    cli::cli_abort("No finite values or thresholds to display.")
  }
  labels <- if (length(x$by)) {
    keys <- d[d$stage == "A", seq_along(x$by), drop = FALSE]
    make.unique(do.call(paste, c(unname(as.list(keys)), sep = " / ")))
  } else "Series"
  d$series <- rep(labels, each = 3L)
  d$series[!d$revision_comparable] <- paste(d$series[!d$revision_comparable],
                                            "| A/B not comparable")
  d$decision <- ifelse(is.na(d$projected_met), "Unknown",
                       ifelse(d$projected_met, "Met", "Missed"))
  ticks <- paste0(d$stage[1:3], "\n", d$start_year[1:3], "-", d$end_year[1:3])
  editions <- paste("A", x$metadata$editions[1L], "  |  B and C", x$metadata$editions[2L])
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$stage)) +
    ggplot2::geom_segment(ggplot2::aes(xend = .data$stage, y = .data$projected,
                                      yend = .data$target_value),
                          colour = "grey65", linewidth = 0.8, na.rm = TRUE) +
    ggplot2::geom_point(ggplot2::aes(y = .data$target_value, colour = "Threshold"),
                        shape = 0, size = 4.5, stroke = 1, na.rm = TRUE) +
    ggplot2::geom_point(ggplot2::aes(y = .data$projected, colour = "Projection"),
                        size = 2.8, na.rm = TRUE) +
    ggplot2::geom_text(ggplot2::aes(label = .data$decision), y = Inf,
                       vjust = 1.3, size = 3.2) +
    ggplot2::scale_x_discrete(breaks = c("A", "B", "C"), labels = ticks) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0.10, 0.28))) +
    ggplot2::scale_colour_manual(name = NULL,
      values = c(Projection = "#0072B2", Threshold = "#D55E00")) +
    ggplot2::labs(x = NULL, y = ylab %||% x$target$unit,
      title = title %||% paste("Assessment for", x$target$year),
      subtitle = subtitle %||% editions,
      caption = caption %||% paste("Met if the projected value is", x$target$comparator,
                                   "the threshold.")) +
    theme_dsi(grid = "y") +
    ggplot2::theme(plot.background = ggplot2::element_rect(fill = "white", colour = NA))
  if (length(x$by) || any(!d$revision_comparable)) {
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$series), ncol = min(2L, length(labels)))
  }
  p
}

.dsi_cmp_clean <- function(x) {
  switch(x$layout,
    gho_raw = gho_clean(x$data, keep_dimensions = TRUE, keep_metadata = TRUE),
    gho_clean = x$data,
    sdg_raw = sdg_clean(x$data, keep_dimensions = TRUE, keep_metadata = TRUE),
    ghe_raw = ghe_clean(x$data, keep_dimensions = TRUE),
    cli::cli_abort("Unsupported snapshot layout."))
}

.dsi_cmp_context <- function(old, new, by) {
  # Compare the measurement basis and any constant population fields.
  # A different spelling of a place label does not change an ISO3 key.
  fields <- union(names(old), names(new))
  identity <- c("source", "provider", "backend", "id", "indicator_id", "series",
    "measure", "measure_field", "scope", "unit", "attr_units", "attr_unit_mult",
    "attr_unit_multiplier", "attr_unitmult", "attr_unitmultiplier",
    "sex", "age", "age_group", "stratum", "residence", "spatial_type")
  if (!any(c("id", "indicator_id") %in% fields)) identity <- c(identity, "indicator")
  if (!any(c("iso3", "location", "country", "location_name") %in% by)) {
    identity <- c(identity, "iso3", "location", "country", "location_name")
  }
  identity <- union(intersect(identity, fields), grep("^dim([0-9]|_)", fields, value = TRUE))
  fixed <- function(x) sort(unique(as.character(x[!is.na(x)])))
  for (field in setdiff(identity, by)) {
    if (!identical(fixed(old[[field]]), fixed(new[[field]]))) {
      cli::cli_abort("Incompatible editions. The measurement or stratum field {.val {field}} differs.")
    }
  }
  backend <- function(x) attr(x, "dsir_metadata", exact = TRUE)$sources$backend
  if (!identical(backend(old), backend(new))) cli::cli_abort("Recorded source backends differ.")
  # Compact tables keep omitted constant strata in the acquisition record.
  hidden <- function(x) {
    fields <- attr(x, "dsir_metadata", exact = TRUE)$cleaning$fields
    if (is.null(fields)) return(character())
    i <- which(is.na(fields$retained_as) & fields$distinct == 1L &
                 !is.na(fields$constant) & .dsi_data_roles(fields$column) %in% c("dimension", "measure"))
    i <- i[order(fields$column[i])]
    stats::setNames(as.character(fields$constant[i]), fields$column[i])
  }
  if (!identical(hidden(old), hidden(new))) {
    cli::cli_abort("Recorded population or measure fields differ across editions.")
  }
}

.dsi_cmp_union <- function(left, right, by) {
  if (!length(by)) return(tibble::new_tibble(list(), nrow = 1L))
  vctrs::vec_unique(vctrs::vec_rbind(left[by], right[by]))
}

.dsi_cmp_match <- function(needle, haystack, by) {
  if (!length(by)) return(rep.int(1L, nrow(needle)))
  vctrs::vec_match(needle[by], haystack[by])
}

.dsi_cmp_results <- function(fits, keys, by, positions, observed, common) {
  result <- keys
  fields <- c(projected = "projected", met = "projected_met", target = "target_value",
              status = "status", current = "end_value", reason = "assessment_diagnostic")
  for (tag in names(fits)) {
    z <- fits[[tag]]$results
    for (field in names(fields)) {
      name <- paste0(field, "_", tolower(tag))
      result[[name]] <- z[[fields[[field]]]][positions[[tag]]]
    }
  }
  result$common_years <- common
  result$diagnostic <- ifelse(!observed, "unmatched_series",
    ifelse(!common, "unequal_fitting_years",
      ifelse(is.na(result$met_a) | is.na(result$met_b) | is.na(result$met_c),
             "incomplete_assessment", NA_character_)))
  result$historical_revision <- result$current_b - result$current_a
  result$projection_revision <- ifelse(common, result$projected_b - result$projected_a, NA_real_)
  result$threshold_revision <- result$target_b - result$target_a
  result$extension_effect <- result$projected_c - result$projected_b
  result$overall_change <- result$projected_c - result$projected_a
  result
}

.dsi_cmp_flow <- function(label, earlier, later) {
  entries <- sum(earlier & !later, na.rm = TRUE)
  exits <- sum(!earlier & later, na.rm = TRUE)
  n <- sum(!is.na(earlier) & !is.na(later))
  tibble::tibble(comparison = label, comparable = n, unknown = length(earlier) - n,
                 entries = entries, exits = exits, gross = entries + exits,
                 net = entries - exits, offset = 2L * min(entries, exits))
}
