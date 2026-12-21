#' DSIR: Data Science Infrastructure for Global Health in R
#'
#' A small, opinionated toolkit for global health data analysis.
#' It bundles a publication-ready `ggplot2` theme ([theme_dsi()],
#' [theme_dsi_facet()]) with flush-axis bar-chart scales
#' ([scale_y_dsi_col()], [scale_x_dsi_col()]),
#' sensible `flextable` defaults ([dsi_flextable_defaults()]),
#' a quick pie chart helper ([ggpie()]), regional country-code
#' datasets ([wpro_cty]) with WHO region and UN M49 lookups
#' ([iso3_to_region()], [iso3_to_m49()], [m49_to_iso3()]), a
#' geometric mean helper for indicator aggregation ([geomean()]),
#' clients for the WHO Global Health Observatory legacy and public xMart APIs
#' ([gho_indicators()], [gho_data()], [gho_dimensions()],
#' [gho_has_data()], [gho_count()], [gho_coverage()], [gho_last_updated()]), Global Health Estimates
#' ([ghe_data()], [ghe_causes()], [ghe_dimensions()], [ghe_coverage()]) and the UN
#' Sustainable Development Goals API ([sdg_goals()], [sdg_targets()],
#' [sdg_indicators()], [sdg_areas()], [sdg_dimensions()], [sdg_data()],
#' [sdg_coverage()], [sdg_last_updated()]),
#' plus a unified cleaning / binding pipeline ([gho_clean()],
#' [sdg_clean()], [ghe_clean()], [bind_indicators()]) that puts GHO, SDG and GHE output
#' into the same 15-column core schema, with optional dimension types,
#' named dimensions, and source metadata.
#' Auditable local GHO extracts can be saved with [data_snapshot()] and
#' compared offline with [compare_snapshots()], preserving their full
#' observation keys and query context.
#'
#' For annual series check usable years with [dsir_preflight()].
#' Use [dsir_trend()] and [dsir_project()] to describe
#' historical changes and extend a deterministic scenario. Define a goal
#' with [dsir_target()], check progress with [dsir_assess()] and compare
#' conclusions across editions with [dsir_compare()]. [required_aarr()]
#' gives the annual reduction needed to reach a positive threshold.
#' Use [dsir_sensitivity()] to test how assumptions affect the decision.
#'
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom httr2 %>%
#' @importFrom rlang .data %||%
#' @importFrom tibble as_tibble tibble
## usethis namespace: end
NULL
