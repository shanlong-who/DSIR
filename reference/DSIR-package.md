# DSIR: Data Science Infrastructure for Global Health in R

A small, opinionated toolkit for global health data analysis. It bundles
a publication-ready `ggplot2` theme
([`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md),
[`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md))
with flush-axis bar-chart scales
([`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md),
[`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)),
sensible `flextable` defaults
([`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md)),
a quick pie chart helper
([`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md)),
regional country-code datasets
([wpro_cty](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md))
with WHO region and UN M49 lookups
([`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md),
[`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md),
[`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md)),
a geometric mean helper for indicator aggregation
([`geomean()`](https://shanlong-who.github.io/DSIR/reference/geomean.md)),
clients for the WHO Global Health Observatory legacy and public xMart
APIs
([`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md),
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
[`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md),
[`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md),
[`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md),
[`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md),
[`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)),
Global Health Estimates
([`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md),
[`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md),
[`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md),
[`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md))
and the UN Sustainable Development Goals API
([`sdg_goals()`](https://shanlong-who.github.io/DSIR/reference/sdg_goals.md),
[`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md),
[`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md),
[`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md),
[`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md),
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md),
[`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md),
[`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md)),
plus a unified cleaning / binding pipeline
([`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md),
[`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md),
[`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md),
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md))
that puts GHO, SDG and GHE output into the same 15-column core schema,
with optional dimension types, named dimensions, and source metadata.
Auditable local GHO extracts can be saved with
[`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
and compared offline with
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md),
preserving their full observation keys and query context.

## Details

For annual series check usable years with
[`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md).
Use
[`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md)
and
[`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md)
to describe historical changes and extend a deterministic scenario.
Define a goal with
[`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md),
check progress with
[`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
and compare conclusions across editions with
[`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md).
[`required_aarr()`](https://shanlong-who.github.io/DSIR/reference/required_aarr.md)
gives the annual reduction needed to reach a positive threshold. Use
[`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
to test how assumptions affect the decision.

## See also

Useful links:

- <https://github.com/shanlong-who/DSIR>

- <https://shanlong-who.github.io/DSIR/>

- Report bugs at <https://github.com/shanlong-who/DSIR/issues>

## Author

**Maintainer**: Shanlong Ding <dings@who.int>
([ORCID](https://orcid.org/0000-0001-9048-6670))

Authors:

- Shanlong Ding <dings@who.int>
  ([ORCID](https://orcid.org/0000-0001-9048-6670))
