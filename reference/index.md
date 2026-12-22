# Package index

## Data objects and discovery catalogs

Cleaned observations, dimension summaries, automatic plots with optional
value labels and offline discovery catalogs.

- [`as_dsir_data()`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
  [`print(`*`<dsir_data>`*`)`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
  [`summary(`*`<dsir_data>`*`)`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
  : Explicitly Create a DSIR Data Object
- [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md)
  : Inspect DSIR Data, Catalog and Retrieval Metadata
- [`dsir_profile()`](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md)
  : Profile a Cleaned Indicator Before Analysis
- [`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md)
  : Check Country and Year Coverage Before Comparing Estimates
- [`plot(`*`<dsir_data>`*`)`](https://shanlong-who.github.io/DSIR/reference/plot.dsir_data.md)
  : Plot a Cleaned DSIR Indicator
- [`gho_catalog`](https://shanlong-who.github.io/DSIR/reference/gho_catalog.md)
  : Bundled GHO Indicator Catalog from Both Backends
- [`sdg_catalog`](https://shanlong-who.github.io/DSIR/reference/sdg_catalog.md)
  : Bundled SDG Indicator and Series Catalog
- [`ghe_catalog`](https://shanlong-who.github.io/DSIR/reference/ghe_catalog.md)
  : Bundled GHE Cause and Measure Catalog

## WHO country metadata

Datasets and helpers for WHO Member States and regional groupings.

- [`who_countries`](https://shanlong-who.github.io/DSIR/reference/who_countries.md)
  : WHO Member States with regional and Pacific classifications
- [`who_areas`](https://shanlong-who.github.io/DSIR/reference/who_areas.md)
  : Active WHO Countries and Areas With Three-Letter Codes
- [`afro_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  [`amro_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  [`searo_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  [`euro_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  [`emro_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  [`wpro_cty`](https://shanlong-who.github.io/DSIR/reference/who_region_vectors.md)
  : WHO regional Member State ISO3 vectors
- [`pic_cty`](https://shanlong-who.github.io/DSIR/reference/pic_cty.md)
  : Pacific Island Country ISO3 codes
- [`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md)
  : Look Up the WHO Region for ISO3 Codes
- [`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md)
  : Convert ISO3 Codes to UN M49 Numeric Codes
- [`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md)
  : Convert UN M49 Numeric Codes to ISO3 Codes

## Demographic methods

Life tables and age standardization for mortality and rate analysis.

- [`life_table()`](https://shanlong-who.github.io/DSIR/reference/life_table.md)
  : Period Life Table from Age-Specific Mortality Rates
- [`age_standardize()`](https://shanlong-who.github.io/DSIR/reference/age_standardize.md)
  : Directly Age-Standardized Rate
- [`who_std_pop`](https://shanlong-who.github.io/DSIR/reference/who_std_pop.md)
  : WHO 2026 Standard Population

## Projections and target assessment

Check data, estimate trends, assess progress and compare scenarios and
data editions.

- [`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md)
  : Check Annual Series Before Fitting a Trend
- [`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md)
  : Estimate Historical Trends in Health Indicators
- [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md)
  : Project Annual Health Indicators Under a Specified Scenario
- [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  [`print(`*`<dsir_target>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  : Define a Health Indicator Target
- [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
  : Assess Progress Towards an Indicator Target
- [`required_aarr()`](https://shanlong-who.github.io/DSIR/reference/required_aarr.md)
  : Annual Reduction Required to Meet a Threshold
- [`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
  [`print(`*`<dsir_sensitivity>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
  : Compare Target Decisions Under Alternative Projection Scenarios
- [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
  : Compare Target Assessments Across Two Data Editions
- [`print(`*`<dsir_analysis>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_analysis.md)
  [`as.data.frame(`*`<dsir_analysis>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_analysis.md)
  [`summary(`*`<dsir_analysis>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_analysis.md)
  [`plot(`*`<dsir_analysis>`*`)`](https://shanlong-who.github.io/DSIR/reference/dsir_analysis.md)
  : Inspect and Plot Indicator Analyses

## GHO indicator data

WHO Global Health Observatory queries with xMart-first automatic
selection and explicit provider controls.

- [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md)
  : List GHO Indicators
- [`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md)
  : Inspect a GHO Code Across Directories
- [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
  : Download Multiple GHO Indicators and Track Each Outcome
- [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)
  : List Dimensions of a GHO Indicator
- [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  : Fetch GHO Data
- [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  : Tidy a GHO Data Frame
- [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)
  : Count Observations for a GHO Indicator Filter
- [`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md)
  : Summarise Per-Location Data Coverage of a GHO Indicator
- [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md)
  : Check Whether a GHO Indicator Has Data for a Filter
- [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)
  : Query the Latest GHO Indicator Timestamp
- [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
  : Bind Cleaned Indicator Tibbles

## GHE estimates

Current WHO Global Health Estimates with exact cause, age, sex and
measure filters.

- [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md)
  : Fetch WHO Global Health Estimates
- [`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
  : Download Global Health Estimates by Cause
- [`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md)
  : Explore Global Health Estimates Causes
- [`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md)
  : Explore Global Health Estimates Dimensions
- [`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md)
  : Summarise Global Health Estimates Coverage
- [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
  : Put GHE Estimates in the Unified DSIR Schema

## SDG indicator data

Cleaned observations, raw responses and indicator discovery from the UN
SDG API.

- [`sdg_goals()`](https://shanlong-who.github.io/DSIR/reference/sdg_goals.md)
  : List SDG Goals
- [`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md)
  : List SDG Targets
- [`sdg_areas()`](https://shanlong-who.github.io/DSIR/reference/sdg_areas.md)
  : List SDG Geographic Areas
- [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md)
  : List SDG Indicators
- [`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md)
  : List SDG Dimension Codes and Labels
- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  : Fetch SDG Data
- [`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md)
  : Download SDG Data by Indicator
- [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  : Tidy an SDG Data Frame
- [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  : Explore Series Coverage of an SDG Indicator
- [`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md)
  : Query the SDG Database Update Timestamp

## Experimental polygon and point maps

Checked choropleths with user-supplied polygons or explicitly downloaded
WHO ADM0 boundaries.

- [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  : Map an Indicator with Recorded or User-Supplied Boundaries
- [`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md)
  : Inspect the Local WHO Map Cache
- [`dsir_map_status()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_status.md)
  : Check Live WHO Map Data Without Changing the Cache
- [`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md)
  : Refresh Selected WHO Map Files Without Plotting

## Visual themes

ggplot2 and flextable styling helpers for WHO-style outputs.

- [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
  : DSIR ggplot2 theme — WHO publication-style
- [`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)
  : DSIR ggplot2 theme for faceted plots
- [`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md)
  : Set DSIR Flextable Defaults
- [`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md) :
  Create a Pie Chart with ggplot2
- [`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
  [`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
  : Continuous Scales for DSIR Bar / Column Charts

## Utilities

Calculate changes, preserve extracts and cite the data used in a report.

- [`geomean()`](https://shanlong-who.github.io/DSIR/reference/geomean.md)
  : Geometric Mean
- [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md) :
  Average Annual Rate of Reduction (AARR)
- [`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
  : Snapshot an Expensive Expression to a Local File
- [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
  : Save Global Health Observations as an Auditable Data Snapshot
- [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
  : Compare Two Local Global Health Data Snapshots
- [`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
  : Cite the Data Behind a DSIR Analysis
