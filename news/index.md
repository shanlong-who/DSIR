# Changelog

## DSIR 1.1.2 (2026-12-22)

- Choose one year or several exact years in GHO and SDG queries with
  `year = 2024` or `year = c(2015, 2024)`. Use the argument by name.
  Existing positional calls keep their original interpretation. Use
  `year_from` and/or `year_to` separately for inclusive ranges.
- Download one result per cause with
  [`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
  and one per indicator with
  [`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md).
  Inspect `status` before combining results, retry failures in memory or
  use `checkpoint` and `resume` to continue a saved job.
- Equivalent GHO year selections reuse existing cache and checkpoint
  keys. Non-consecutive years remain distinct in stored queries and
  citations.

## DSIR 1.1.1 (2026-12-21)

- Check annual data before fitting with
  [`dsir_preflight()`](https://shanlong-who.github.io/DSIR/reference/dsir_preflight.md).
  Review missing endpoints, gaps, invalid years and baseline issues
  together.
- Use
  [`dsir_sensitivity()`](https://shanlong-who.github.io/DSIR/reference/dsir_sensitivity.md)
  to compare named windows, methods and assumptions against a reference
  scenario. Count decisions that change among paired series separately
  from gains and losses in coverage.
- Use `summary(assessment, compact = TRUE)` for current and deadline
  counts with separate denominators and an explicit count at risk.
- Set `digits` in
  [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
  to flag gaps hidden by rounding at the requested precision. All
  classifications still use unrounded values.
- Inspect `comparison$table` or `plot(comparison, type = "revision")`
  for the three estimates and their thresholds across data editions.

## DSIR 1.1.0 (2026-12-21)

- Use
  [`dsir_trend()`](https://shanlong-who.github.io/DSIR/reference/dsir_trend.md)
  to summarise annual series and
  [`dsir_project()`](https://shanlong-who.github.io/DSIR/reference/dsir_project.md)
  to extend an explicit scenario on the original, log or logit scale.
  These deterministic paths carry no forecast interval or attainment
  probability.
- Define a custom target with
  [`dsir_target()`](https://shanlong-who.github.io/DSIR/reference/dsir_target.md)
  or select SDG 3.2.1 or 3.2.2. Use
  [`dsir_assess()`](https://shanlong-who.github.io/DSIR/reference/dsir_assess.md)
  to separate current attainment from projected attainment. Check the
  gap, the required pace and potential loss of attainment.
  [`required_aarr()`](https://shanlong-who.github.io/DSIR/reference/required_aarr.md)
  returns a fraction per year.
- [`dsir_compare()`](https://shanlong-who.github.io/DSIR/reference/dsir_compare.md)
  repeats an assessment with revised estimates for the same years before
  extending the period. It keeps the three assessments separate and
  reports entries, exits and changes hidden in net counts.
- Use [`plot()`](https://rdrr.io/r/graphics/plot.default.html),
  [`summary()`](https://rdrr.io/r/base/summary.html) and
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) on
  analysis results. Existing
  [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md),
  observation tables and snapshot comparisons are unchanged.

## DSIR 1.0.0 (2026-12-16)

CRAN release: 2026-12-19

- The `dsir_data` class, 15 core columns and core retrieval metadata are
  stable. Existing GHO calls remain online by default. Maps, timestamps,
  release checks and method-specific metadata remain experimental.
- Automatic GHO selection now prefers legacy for unstratified country
  queries for TB incidence, MCV2, DTP3 and infant, under-five and
  neonatal mortality on the public WHO services. The recorded policy
  reflects a dated comparison. Specify a backend to reproduce an earlier
  choice.
- Use `backend = "release"` with `release = "gtb-2026"` for TB incidence
  or `"wuenic-2025"` for MCV2 and DTP3 in
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  and
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md).
  Fixed downloads verify the file digest. Moving editions use
  `"gtb-latest"` or `"wuenic-latest"`. Metadata, snapshots and citations
  retain the edition.
- xMart requests filter on published status where available and flag
  missing requested areas. Recreate earlier xMart caches and automatic
  or xMart checkpoints to apply the new checks.
- Printed results distinguish failed and empty requests.
  [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
  warns about incomplete inputs and records their status. Cleaning warns
  when omitted dimensions obscure distinct rows or years lose time
  detail. Shared SDG series use a matching requested indicator code
  where available.
- GHO downloads now check observation identity, geography and pagination
  before returning results. Contradictory counts or keys trigger a
  warning.
  [`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
  preserves the previous file when a GHO batch refresh fails, is
  incomplete or uses a backup. Pass the whole batch to retain
  diagnostics.
- Use `cache = "prefer"` in
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  or
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
  to reuse a local observation cache, `"refresh"` for an update or
  `"only"` with a fixed backend for offline use. Opt in to bounded
  recovery after temporary outages with `on_failure = "cache"`. Inspect
  delivery and refresh separately in
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md).
- Give
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
  a local `checkpoint` directory. Repeat the same request with
  `resume = TRUE` after a restart to reuse completed indicators.
- Compare selected GHO estimates with official releases using
  `check_freshness = TRUE`. The check now includes WHO/UNICEF national
  immunization estimates for MCV2 and DTP3 alongside WHO TB incidence.
  DSIR retains the values from the selected provider.
- Use
  [`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
  offline to cite the original download or create a table of sources for
  a report. Use `citation("DSIR")` for the software.

## DSIR 0.22.0 (2026-12-12)

- Check an entire WHO region with
  `dsir_map_status(region = "WPR", type = "both")`. Each area gets
  separate boundary and centre results.
- Point checks now download detailed polygons by default and require sf.
  The date-line-aware check flags centres outside the boundary extent
  for review. Use `spatial = FALSE` for the previous lightweight point
  request. Point plotting and cache updates still use the original
  coordinates.
- `dsir_map(repair = TRUE)` can repair supplied polygons you have
  permission to modify. Repair is off by default. Inspect the original
  geometry and before and after checks in the map metadata. WHO ADM0
  stays unmodified.

## DSIR 0.21.0 (2026-12-12)

- `dsir_map(download = "allow")` now checks WHO ADM0 for edits by
  default when a map is drawn. Complete, current caches are checked
  every seven days. Use `auto_refresh = FALSE` for the previous
  behaviour, or `download = "never"` for a fully offline map. Supplied
  geometries and explicit refreshes are unchanged.
- Inspect local files with
  [`dsir_map_cache()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_cache.md),
  validate a live WHO response without changing the cache with
  [`dsir_map_status()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_status.md),
  or replace selected records with
  [`dsir_map_update()`](https://shanlong-who.github.io/DSIR/reference/dsir_map_update.md).
  Polygon and point caches stay separate.

## DSIR 0.20.0 (2026-12-12)

- Use `who_areas` to resolve 245 active WHO geography codes, including
  all 38 Western Pacific countries and areas. Member-only lookups retain
  their scope.
- Inspect usable years, country-year multiplicity, response categories
  and available breakdowns with
  [`dsir_profile()`](https://shanlong-who.github.io/DSIR/reference/dsir_profile.md).
  Plot diagnostics now show available codes and suggest how to select
  observed totals.

## DSIR 0.19.0 (2026-12-12)

- Inspect an exact GHO code across providers with
  [`gho_info()`](https://shanlong-who.github.io/DSIR/reference/gho_info.md).
  Add area coverage or request observed dimensions and values
  explicitly.
- Use
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
  for a code vector or an indicator inventory. Inspect each outcome,
  retain individual data objects and retry failed requests.

## DSIR 0.18.1 (2026-12-12)

- Read factor labels for GHO and SDG years, bounds and numeric fields.
- Match M49 requests and GHO area records in country-year coverage
  checks.
- Wrap long chart labels, identify single-country trends and accept
  custom `title`, `subtitle`, `ylab` and `caption` in
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html).

## DSIR 0.18.0 (2026-12-11)

- Search both GHO directories with `gho_indicators(backend = "both")`.
  Look up an exact code or search provider names. Shared codes retain
  both entries, xMart first, with a new `backend` column in this mode.
  Existing searches and observation downloads keep their previous
  behaviour.

## DSIR 0.17.0 (2026-12-05)

- Add optional regression trend confidence intervals to
  [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md).
  With `ci = TRUE`, return named fractions `aarr`, `lower` and `upper`.
  Two observations provide a point estimate only. Duplicate years must
  be resolved before requesting an interval. The scalar default is
  unchanged.
- Accept lowercase and mixed-case ISO3 codes in
  [`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md).
- Exercise the default test suite with external networking disabled in
  CI.

## DSIR 0.16.0 (2026-12-05)

- Coverage tables for GHO, GHE and SDG report distinct observed years,
  retain acquisition metadata and print the query outcome. Only complete
  downloads produce summaries. SDG groups each area and series
  separately.
- Add optional cleaning to
  [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md).
  The default returns its original 16-column long table. With
  `clean = TRUE`, return 15 core columns or 23 columns with
  `keep_dimensions = TRUE`.
- Set `label_digits` in
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for DSIR data
  or in
  [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  to format numeric labels without changing the estimates or scales.

## DSIR 0.15.3 (2026-12-05)

- Validate custom life-table `ax` values against the age interval.
- Ignore zero-weight observations in the weighted geometric mean after
  missing-value handling. Reject infinite weights and contributing
  values.
- Validate non-finite inputs and confidence levels in
  [`age_standardize()`](https://shanlong-who.github.io/DSIR/reference/age_standardize.md).
  Warn when incomplete age groups can change the standard population and
  report the retained share when all weights are known.
- Allow
  [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
  to clean its own output again while preserving retained fields and the
  original cleaning record.
- Print a short count of row and value changes from
  [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md).

## DSIR 0.15.2 (2026-12-02)

- Keep
  [`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md)
  available for existing scripts. Future pie chart features belong in
  ggforma, and new projects can use `ggforma::ggpie()`. Continue
  maintaining
  [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
  and
  [`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md).
- Add optional automatic WHO ADM0 cache updates to
  [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md).
  Use `auto_refresh = TRUE` with `download = "allow"` to check for
  changes. Failed checks or invalid replacements retain a complete
  validated cache.
- Add `check_freshness = TRUE` to
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
  initially for country-level TB incidence. Compare the selected years,
  estimates and bounds against WHO’s official release and inspect the
  result in `dsir_metadata(x)$freshness`.
- Add `repel = TRUE` to
  [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  for value labels on point and polygon maps using the optional ggrepel
  package.
- Add `country_order` to same-year comparisons from
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html). Listed ISO3
  codes appear from top to bottom, followed by other selected countries
  in their default order.
- Use whole-year ticks on trend plots.
- Print concise GHO dimension, count and availability results with the
  actual backend when recorded. Use
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md)
  for query details.
- Show a summary when printing
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md).
  Access the original list fields directly or use
  `print(..., full = TRUE)` for all details.
- Add
  [`dsir_check_coverage()`](https://shanlong-who.github.io/DSIR/reference/dsir_check_coverage.md)
  to screen country and year selections before comparison, with explicit
  statuses for absent, missing, failed or incomparable observations. A
  vignette shows how to build a country trend matrix.
- Extend
  [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
  and
  [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
  to raw SDG and GHE observations, with source-specific keys and
  recorded query scope.
- Add `repel = TRUE` to
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for DSIR
  trends and comparisons. The optional ggrepel package places value
  labels away from nearby labels and points. `label_last = TRUE` labels
  only the last finite estimate of each trend series, with or without
  repulsion.
- Add `dsir_map(type = "point")` for WHO ADM0 centre coordinates. The
  map and its message report the coordinate snapshot dates and the
  unverified WHO GIS release status. Western Pacific coordinates outside
  the regional display are flagged and retained.

## DSIR 0.15.1 (2026-11-27)

- [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  can read detailed WHO ADM0 GeoJSON features that exceed GDAL’s default
  parsing limit, including Indonesia, with a temporary 512 MiB limit.
  Explicit GDAL settings take precedence. Geometry is validated before
  caching.
- [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  distinguishes WHO ADM0 request failures, unreadable downloads, missing
  features, empty geometries and invalid polygons. Boundary errors can
  record HTTP status, download size, checksum and the ArcGIS service
  error code, including rate limits reported with HTTP status 200. Use
  complete, validated `sf` boundaries when the official geometry is
  unusable, or refresh after the WHO service corrects the source.

## DSIR 0.15.0 (2026-11-23)

CRAN release: 2026-11-23

- **Breaking default:**
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  and
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  return cleaned `dsir_data` tables. Use `clean = FALSE` for provider
  columns, raw archives and source snapshots. Both retention flags
  default to `FALSE`. Set `keep_dimensions` or `keep_metadata` on the
  download to retain row-level details. GHO continues to prefer xMart in
  automatic mode.
- Repeating the corresponding cleaner on a cleaned table preserves the
  observations and cleaning record. Requesting previously omitted fields
  explains how to retrieve them.
- Print and summary show current breakdowns. Cleaning records also
  preserve unique observed codes for named dimensions, including omitted
  SDG fields. Their historical scope stays visible after filtering.
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) selects a
  common-year comparison or a trend with repeated years within a series.
  It can group one identified breakdown or complete a single missing
  group or facet mapping. Ambiguous series still require a choice.
  Existing unit, stratum, duplicate and annual-gap checks apply.

## DSIR 0.14.0 (2026-11-01)

This GitHub-only release followed CRAN version 0.13.0. It combines the
0.13.0.9000-0.13.0.9003 development work; the S3 and mapping interfaces
remain experimental.

### Maps

- Report boundary validation failures with area keys, engine versions
  and specific reasons. Errors carry structured diagnostics; successful
  maps retain validation records in boundary metadata, including fresh
  cache checks. Strict validation remains in place without automatic
  repair.
- Add experimental
  [`dsir_map()`](https://shanlong-who.github.io/DSIR/reference/dsir_map.md)
  for `dsir_data`, ordinary analysis tables and `sf` input. Return a
  standard ggplot with a continuous viridis scale and DSIR theme.
  Support custom area/value columns and supplied polygons. Require one
  observation per area and a common year when recorded; check known
  indicator, unit and population context without aggregating.
- Download public WHO ADM0 boundaries only for requested ISO3 countries,
  with interactive permission or explicit `download = "allow"` in
  scripts. Cache validated polygons outside the package for offline
  reuse; `download = "never"` prohibits requests. Explicit refresh
  retains the previous country cache if retrieval or validation fails.
  `sf` is optional.
- Record map creation, input metadata and per-country boundary
  provenance through
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md),
  including queries, retrieval dates, item modification dates and
  download checksums. Reject missing, empty or invalid polygons without
  repair, simplification or substitution. The tested WHO ADM0 service
  still returns empty Philippine geometry; a map including it requires
  corrected official data or complete user-supplied boundaries.

### Data objects and plotting

- **Experimental default change:**
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md),
  [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md)
  and
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  now return `dsir_data`, still inheriting from tibble. Append
  `output = "tibble"` to retain the ordinary class. The typed 15-column
  core and optional-column defaults are unchanged. Download and
  discovery return classes are unchanged.
- Keep acquisition and cleaning metadata in object attributes,
  accessible through
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md).
  Cleaning records its own time, package version, options, row counts,
  dimension retention and constant units/context without duplicating raw
  observations. Plain output also retains these records. Printing shows
  cleaning context, and summaries include the cleaning record.
- Add offline
  [`plot.dsir_data()`](https://shanlong-who.github.io/DSIR/reference/plot.dsir_data.md)
  with explicit `type = "trend"` and `type = "compare"`, country/year
  selection, colour groups, facets and optional reported bounds. Return
  standard ggplots with DSIR themes. Reject ambiguous strata, mixed
  definitions/units, duplicate positions and plot-relevant metadata
  needing review. Do not aggregate or select a latest year implicitly;
  trend lines break at missing estimates and annual gaps.

### Acquisition metadata

- Unify acquisition metadata for GHO, GHE and SDG observations and
  discovery results through
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md),
  without changing their default classes or columns. Record actual
  backends, endpoints, original UTC retrieval times, cache use, source
  counts, query scope and reported versions. Historical catalog fallback
  retains its original date. Existing WHO provenance remains available
  for compatibility.
- Add SDG pagination and local-filter provenance. Empty, failed, invalid
  and incomplete results are distinguishable; missing completeness
  information remains unknown. SDG list failures keep their existing
  `NULL` return.
- Preserve acquisition records through all three cleaners, including
  empty results, and explicit S3 conversion. GHE source-row counts
  remain separate from long-format measure counts. Directory searches
  retain the original catalog scope, and GHE cause discovery records its
  reference selection.

### Explicit conversion and discovery catalogs

- Add experimental
  [`as_dsir_data()`](https://shanlong-who.github.io/DSIR/reference/as_dsir_data.md)
  for explicit conversion after cleaning, and
  [`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md)
  for provenance, field status and current coverage. Downloads and
  discovery tables keep their existing default return classes; cleaners
  use the new default described above. Printing and summaries remain
  offline. Valid column modifications retain the class, mark derived
  fields and flag changed input semantics for review. Invalid core
  schemas, joins, binding and persistent grouping return ordinary
  tables. Source snapshots reject objects whose semantics need review.
- Add versioned `gho_catalog`, `sdg_catalog` and `ghe_catalog` datasets.
  GHO retains separate legacy/xMart rows; SDG preserves nested series
  and provider releases; GHE separates cause and measure rows. Metadata
  records source retrieval dates, historical fallback, reference scope
  and package build version. Catalog membership does not establish
  observation availability. Live discovery, backend selection and the
  internal legacy fallback are unchanged.

## DSIR 0.13.0 (2026-10-30)

CRAN release: 2026-10-30

- Reference WHO’s official GHO API documentation in DESCRIPTION instead
  of the unavailable legacy API root URL. Retrieval behavior is
  unchanged.

- **Default backend change:** GHO queries now use `backend = "auto"`
  unless overridden by an argument or `DSIR.who_backend`. Automatic
  selection prefers xMart and tries legacy only when a successful
  directory omits the exact code or a bounded whole-indicator query
  verifies zero observations. HTTP, parsing and schema failures, empty
  filtered selections and partial coverage do not trigger fallback.
  Explicit `"legacy"` and `"xmart"` retain fixed-provider behavior.

- Automatic selection is shared by data, count, availability, coverage,
  dimension and timestamp queries. Fallback warns, records the actual
  provider and reason, and never combines releases. Named/positional
  dimension filters, native/M49 areas and provider-specific dimension
  columns block fallback. Keyword discovery in auto mode uses xMart
  only; legacy discovery remains explicit. GHE stays on xMart. Use
  explicit providers for reproducible analyses.

- Bundle a dated legacy GHO indicator catalog for
  [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md)
  to search when online requests or parsing fail. Fallback warns with
  the collection date and records snapshot provenance without caching it
  as a live catalog. Successful empty searches and the xMart backend
  keep their existing behavior.

- Move `flextable` (\>= 0.9.0) from Imports to Suggests. Only
  [`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md)
  requires it at runtime and now provides installation guidance when it
  is missing or too old. Examples, demos and tests handle the optional
  dependency.

- Mark
  [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)
  experimental and add opt-in structured diagnostics for directory
  omissions, HTTP/transport failures and unavailable timestamps.
  Preserve its default eight columns, backend precedence and fail-soft
  behavior. Clarify system commit, legacy observation, query and
  publication times.

- Keep the hexagonal DSIR logo and sleeping-cat icons in PNG only,
  update website icon links, and remove assistant skill bundles and
  local artifacts that are not needed to maintain the package.

- Add
  [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
  for offline RDS snapshots of already retrieved GHO observations,
  preserving complete input rows, dimension identity, declared or
  recorded query scope, provider provenance and distinct
  creation/retrieval times. Existing
  [`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
  caching behavior is unchanged.

- Add
  [`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
  for offline added, removed, modified and unchanged observations. Full
  semantic keys, backend/query/units compatibility checks, explicit
  metadata-only changes, original old/new rows, numeric deltas and an
  exact-by-default tolerance protect against misleading comparisons.
  Provider timestamps do not establish an official revision date.

## DSIR 0.12.0 (2026-10-28)

- Add
  [`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md)
  for the latest non-missing observation timestamp of one GHO indicator.
  It supports legacy (`Date`) and xMart (`Sys_CommitDateUtc`), follows
  the existing backend selection rules, and requests one ordered date
  row rather than all observations.
- Add
  [`sdg_last_updated()`](https://shanlong-who.github.io/DSIR/reference/sdg_last_updated.md)
  for the database-level timestamp reported by the UN SDG V5 API. Both
  helpers return one row with the original time string, query scope,
  timestamp field, query time and an explicit status. Missing timestamps
  and failed requests remain distinct. These timestamps are not
  observation years or interchangeable publication dates.

## DSIR 0.11.0 (2026-10-12)

CRAN release: 2026-10-12

### WHO data infrastructure

- GHO retains the legacy OData API as its compatibility default and adds
  the public production WHO xMart API. An internal provider adapter maps
  the official indicator directory, download routes, geography, numeric
  measure families and named dimensions to DSIR fields. Existing
  arguments remain; `dimensions` adds exact named filters. The public
  xMart directory covers a different set of codes and vintages than the
  legacy catalog. Unknown codes warn; no automatic fallback occurs.
- All six GHO query functions accept `backend = "legacy"` or `"xmart"`.
  An explicit argument overrides `DSIR.who_backend` for that call
  without changing the option; an unset option defaults to legacy. GHE
  always uses xMart. `DSIR.who_base_url` accepts a compatible HTTPS
  xMart origin. Reference caches are session-only, expire after ten
  minutes and are scoped to provider/host.
- WHO downloads verify row counts, page consistency and unique
  identifiers. Incomplete downloads are discarded. Long filters use the
  public `/$query` POST endpoint. Compact list filters and batched
  dimension discovery respect the production query limits. A source-row
  limit prevents accidental bulk pulls.
- xMart queries retry HTTP 200 HTML error pages within the existing
  three-attempt limit. If the service still returns HTML, the warning
  identifies a service failure rather than a JSON parsing problem.
  Failed catalogs are not cached.
- `gho_clean(keep_dimensions = TRUE)` retains named xMart dimensions in
  addition to dimension types. Metadata retention adds units, measure
  fields and a row-level `provider` column. Both GHO backends record
  retrieval provenance; cleaning resolves missing labels with the
  recorded provider, even after the session default changes. Unknown
  imported origins stay `NA`. The default remains the unified 15-column
  core.
- GHO distinguishes absent directory codes, successful empty selections,
  and request or parsing failures. Legacy HTTP 404 responses trigger a
  small directory check before a code is reported absent. Valid empty
  observations produce an informational message; failures warn and
  retain empty/NA contracts.

### Global Health Estimates

- Add
  [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md),
  [`ghe_causes()`](https://shanlong-who.github.io/DSIR/reference/ghe_causes.md),
  [`ghe_dimensions()`](https://shanlong-who.github.io/DSIR/reference/ghe_dimensions.md),
  [`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md)
  and
  [`ghe_clean()`](https://shanlong-who.github.io/DSIR/reference/ghe_clean.md),
  using `DEX_CMS/GHE_FULL`. Exact geography, year, sex, age, cause and
  friendly measure filters preserve uncertainty bounds and hierarchy.
  Cause grouping is not presented as a parent identifier. Rates do not
  invent uncertainty bounds. Named context can be retained when binding
  cleaned data.
- Discovery uses official references and small filtered code-list
  slices, avoiding expensive grouping of the full GHE database. Live
  tests require explicit opt-in and are skipped on CRAN.
- Vignette network examples are displayed without execution by default.
  This keeps package builds independent of temporary API availability.

### Standard population: intentional behavior change

- Beginning with DSIR 0.11.0, `who_std_pop` uses the WHO 2026 Standard
  Population (WHO/HSA/DDA/GHE/2026.4, Table 1). Its 18 groups run from
  `0-4` to `85+`. Published percentages sum to 100.02 and are explicitly
  normalized to 100; the derived standard million sums to 1,000,000
  without integer rounding. The four column names remain, but
  `std_million` is now numeric. No old population object is retained.
  Align input ages before standardizing.

## DSIR 0.10.0

CRAN release: 2026-10-01

### New features

- New
  [`sdg_dimensions()`](https://shanlong-who.github.io/DSIR/reference/sdg_dimensions.md)
  retrieves official series-specific dimension codes and labels without
  downloading observations. Optional attribute code lists include units
  and data nature. JSON API codes and SDMX codes are reported
  separately.

- [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  gains `keep_dimensions = TRUE`, retaining `dim1_type`, `dim2_type`,
  and `dim3_type` from each observation’s source fields. Types are not
  inferred from codes or assumed constant across rows.

- Both cleaners gain `keep_metadata = TRUE`. SDG output retains all
  observation attributes (as `attr_*` columns), source and time context,
  plus all footnotes and linked indicator/goal/target codes. GHO output
  retains observation identifiers, source codes, location/time context,
  update timestamps, and comments. Notes and multiple codes use list-
  columns. The 15-column default remains unchanged.

- [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  gains `keep_dimensions = TRUE` to retain named SDG breakdowns as
  additional character columns (`dim_age`, `dim_sex`, `dim_quantile`,
  etc.). Previously the cleaner discarded all SDG dimensions. The
  default remains the 15-column schema, and `dim1` through `dim3` remain
  GHO-only positions. No cross-source mapping or missing category is
  inferred.

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  gains `series` and `dimensions` filters, applied client-side after all
  pages have been retrieved. Dimension filters use exact UN field names
  and codes. Missing requested dimensions warn and return no rows rather
  than ignoring the restriction.

- [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  accepts `series` and `dimensions` filters, calculating coverage for
  the selected observations.

### Bug fixes

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  now checks declared page numbers, page counts, and total row counts
  before applying local filters. An unexpected empty page, changing
  counts, or an incompatible page schema warns and returns no rows
  rather than exposing a partial download as complete.

- [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  no longer suppresses request, parsing, or incomplete- download
  warnings, and warns when required coverage fields are missing.

- [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
  preserves additional columns and fills missing fields when binding
  inputs with different named dimensions. Previously every column
  outside the 15-column core was dropped.

### Documentation

- Document the difference between GHO financial-hardship components and
  the current UN SDG 3.8.2 series, with examples of inspecting,
  preserving, and filtering population breakdowns.

## DSIR 0.9.0

CRAN release: 2026-08-28

### New features

- New
  [`age_standardize()`](https://shanlong-who.github.io/DSIR/reference/age_standardize.md):
  the directly age-standardized rate, with an optional Fay-Feuer gamma
  confidence interval. Standard-population weights may be supplied as
  counts, a standard million, or percentages — they are normalised
  internally.

- New dataset `who_std_pop` for direct age standardization. Its weights
  and age groups are replaced by the WHO 2026 standard in version
  0.11.0.

- New
  [`life_table()`](https://shanlong-who.github.io/DSIR/reference/life_table.md):
  a period life table (qx, lx, dx, Lx, Tx, ex) from age-specific
  mortality rates. Handles abridged and complete tables and an open
  final interval, with Coale-Demeny West infant and child `ax` by sex
  (overridable). Life expectancy at birth is `ex[1]`.

- New
  [`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md):
  evaluate an expression (typically a
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  /
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  pull) once, save the result to an `.rds` file, and read it back on
  later runs so analyses re-run reproducibly and offline. An empty
  result — the signature of an unreachable API — is never written, so a
  failed refresh cannot destroy a good snapshot.

- `who_countries` gains a `wb_income_group` column: the World Bank
  income classification (fiscal year 2027; 2025 GNI per capita, Atlas
  method). Cook Islands and Niue are `NA` as they are not World Bank
  economies.

### Bug fixes

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  — and therefore
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  — no longer errors when a pull spans multiple pages whose nested
  `dimensions` / `attributes` columns differ, which is the signature of
  a multi-series indicator (each series is stratified by its own
  dimension set). Pages are now combined with
  [`vctrs::vec_rbind()`](https://vctrs.r-lib.org/reference/vec_bind.html),
  which takes the union of the nested columns and fills the cells
  missing from a page with `NA`, where base
  [`rbind()`](https://rdrr.io/r/base/cbind.html) failed with
  `duplicate 'row.names' are not allowed` after a
  `provided k variables to replace 1 variables` warning.

- GHO and SDG requests now retry on connection-level failures (timeouts,
  connection resets) and on transient server errors (HTTP 500 / 502 /
  504, alongside the 429 / 503 `httr2` defaults). Previously only 429
  and 503 were retried, so a single network hiccup — the typical symptom
  of GHO API instability — failed the whole download despite the
  configured `max_tries = 3`. The per-request timeout is also raised
  from 20 to 30 seconds. Requires `httr2 (>= 1.0.0)`.

- [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  no longer errors on rows with a missing series code: the per-group
  location/series values are read back from the data instead of
  re-parsed out of the internal grouping key, and a genuine `NA` series
  stays `NA` rather than becoming the string `"NA"`.

## DSIR 0.8.0

CRAN release: 2026-07-02

### New features

- New [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md):
  the average annual rate of reduction, the standard WHO / UNICEF metric
  for tracking progress in declining indicators (maternal / child
  mortality, premature NCD mortality, stunting). The default
  `"regression"` method fits an OLS line to `log(value)` against `year`
  and returns `1 - exp(slope)` (the UNICEF-recommended approach); an
  `"endpoint"` method using only the earliest and latest years is also
  available. Positive values mean the indicator is declining; the result
  is a fraction (multiply by 100 to compare with published tables).
  Duplicated years — the signature of data still mixed across strata
  (`dim1`, `series`) — trigger a warning.

- [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
  [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md),
  [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md),
  and
  [`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md)
  gain `dim1` / `dim2` / `dim3` arguments to filter GHO breakdown
  dimensions (sex, age group, …) server-side, e.g.
  `gho_data("NCDMORT3070", dim1 = "SEX_BTSX")`. Previously the full
  observation table had to be downloaded and filtered locally. Use
  [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)
  to discover the values available for an indicator.

- New vignette
  [`vignette("visualizing-indicators")`](https://shanlong-who.github.io/DSIR/articles/visualizing-indicators.md):
  ggplot2 recipes for the cleaned-indicator schema — confidence-interval
  ribbons, breakdown facets, forest-style country comparisons, dumbbell
  progress plots, and progress tracking with
  [`aarr()`](https://shanlong-who.github.io/DSIR/reference/aarr.md).

### Improvements

- [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)
  now downloads only the requested column (via the OData `$select` query
  option) instead of the full observation table, making it a lightweight
  metadata query even for indicators with hundreds of thousands of rows.
  As a side effect, a misspelled `dimension` name now surfaces a warning
  (the server rejects the request) instead of silently returning an
  empty vector after a full download.

### Bug fixes

- A failed GHO indicator-catalog fetch is no longer cached for the
  session. Previously, if the first
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  call happened while offline, the empty catalog was cached and the
  `indicator` column stayed `NA` for the rest of the session even after
  connectivity returned; the catalog fetch is now retried on the next
  call.

## DSIR 0.7.1

CRAN release: 2026-05-23

- Corrected the maintainer’s ORCID identifier in DESCRIPTION.

## DSIR 0.7.0

CRAN release: 2026-05-21

### Breaking changes

- [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  and
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  now share a single 15-column output schema: `source`, `id`,
  `indicator`, `location`, `iso3`, `location_name`, `year`, `value`,
  `value_num`, `low`, `high`, `series`, `dim1`, `dim2`, `dim3`. This
  lets results from the two APIs be combined directly (see
  [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
  below). Migration notes from 0.6.x:
  - [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
    output no longer has 11 columns; it has 15. New columns include
    `source` (`"gho"`), `iso3` (the ISO3 alpha-3 code when the spatial
    dim matches a WHO Member State, `NA` otherwise), `location_name`
    (resolved against `who_countries` and WHO regional codes; see the
    bug-fix note below), and `series` (always `NA` — an SDG-only
    concept).
  - [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
    output no longer has 10 columns and is reshaped to the unified
    schema. Several columns moved or were renamed: the SDG `goal` and
    `target` columns are no longer carried forward; the SDG indicator
    code is now in `id` (was `indicator`); the human-readable series
    description has moved to `indicator` (was not present before); a new
    `iso3` column holds the ISO3 alpha-3 code via
    [`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md)
    for Member States.
  - Both cleaners now coerce `value_num` / `low` / `high` to numeric;
    non-numeric raw values (e.g. SDG `"<0.1"`) yield `NA` in those
    columns while `value` keeps the raw character form.
  - Both cleaners now coerce `year` to integer.

### New features

- New `bind_indicators(...)`: stacks any number of tibbles returned by
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  and
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  into a single tibble. Because the two cleaners now share a schema, the
  result is uniform and can be filtered, joined, or visualised without
  source-specific code paths; use the `source` column to distinguish GHO
  from SDG rows.

- New
  [`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md):
  maps UN M49 numeric area codes to ISO3 country codes, the counterpart
  to
  [`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md).
  Accepts zero-padded (`"076"`) and bare (`"76"`) input. Non-Member
  areas — including region / world aggregates — return `NA`. Used
  internally by
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  to populate the new `iso3` column.

### Bug fixes

- Fixed a duplicate definition of
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md):
  the function was defined in both `R/sdg.R` and `R/sdg_coverage.R`, and
  R’s alphabetical source-file loading meant the wrong copy (with a
  fragile `\r` composite-key separator and no upfront `.resolve_area()`
  call) was the one actually in effect. The surviving implementation now
  uses `\x1f` as the composite-key separator and resolves the `area`
  argument up-front, so the documented “unknown ISO3 codes warn and are
  dropped” message surfaces cleanly from
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  rather than being swallowed inside an internal call to
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md).

- `.gho_get()` now sets a 20-second per-request timeout and applies the
  same exponential backoff (`backoff = ~ min(2 ^ .x, 30)`) as
  `.sdg_get()`. Previously a hung upstream request could stall an entire
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  call indefinitely.

- Network helpers now also fail soft on malformed response bodies.
  `.gho_get()`, `.sdg_get()`, and the inline call in
  [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)
  wrap
  [`httr2::resp_body_json()`](https://httr2.r-lib.org/reference/resp_body_raw.html)
  in [`tryCatch()`](https://rdrr.io/r/base/conditions.html), so a
  truncated upstream response (premature EOF) surfaces a warning and
  returns `NULL` / `NA_integer_` instead of propagating a parse error to
  the caller. Previously such a response could halt an `R CMD check`
  example run, e.g. `sdg_goals(include_children = TRUE)` against a flaky
  UN endpoint.

- [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  and
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  now populate `location_name` consistently across both APIs. WHO Member
  States are resolved against `who_countries$name_short` in both
  cleaners, so the same country has the same `location_name` regardless
  of source.
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  additionally resolves the WHO regional codes (`AFR`, `AMR`, `SEAR`,
  `EUR`, `EMR`, `WPR`) and `GLOBAL` to their human-readable names.
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  falls back to the SDG API’s original `geoAreaName` for
  non-Member-State rows (e.g. regional and world aggregates), preserving
  information that `who_countries` does not carry.

- [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  now actually populates the `indicator` column. The GHO data endpoint
  (`/api/{IndicatorCode}`) does not return `IndicatorName`, so the old
  implementation left `indicator` `NA` for every row despite the
  documented mapping.
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  now lazy-loads the indicator catalog (via
  [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md))
  once per R session and resolves `IndicatorCode` against it to fill the
  `indicator` column with the human-readable name. The output schema is
  unchanged; if the catalog cannot be fetched, `indicator` falls back to
  `NA` and a warning surfaces from
  [`gho_indicators()`](https://shanlong-who.github.io/DSIR/reference/gho_indicators.md).

### Documentation

- All network examples now use `\donttest{}` instead of `\dontrun{}`, so
  CRAN reviewers can opt to run them.

### Internal

- Added `httptest2` to Suggests. The GHO and SDG helpers gain offline
  regression tests covering the empty `value=[]` fix, the OData
  pagination loop, the multi-value SDG `indicator` / `areaCode`
  repeated-key URL form, the client-side SDG year filter, and the
  graceful-failure behaviour on HTTP errors.

- Test coverage expanded for
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md),
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md),
  [`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md),
  [`m49_to_iso3()`](https://shanlong-who.github.io/DSIR/reference/m49_to_iso3.md),
  `scale_*_dsi_col()`, the `who_countries` dataset, and the regional
  ISO3 vectors.

## DSIR 0.6.0

### Behavior changes

- [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
  now draws grid lines in both directions by default. New `grid`
  argument controls direction — pass `grid = "y"` to restore the
  previous look (horizontal grid only). This change fixes the visual
  glitch where horizontal bar charts (made with
  [`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html))
  had grid lines running parallel to the bars instead of crossing them.

- [`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)
  gains a `grid` argument mirroring
  [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)’s
  — defaults to `"both"` (unchanged behaviour); pass `"y"`, `"x"`, or
  `"none"` to control which direction(s) the grid runs.

### New features

- New
  [`scale_y_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
  and
  [`scale_x_dsi_col()`](https://shanlong-who.github.io/DSIR/reference/scale_dsi_col.md)
  — drop-in replacements for
  [`scale_y_continuous()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
  /
  [`scale_x_continuous()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
  that remove the lower axis expansion, so columns in bar charts sit
  flush with the axis (WHO publication style).

- New
  [`theme_dsi_facet()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi_facet.md)
  for faceted plots — uses panel borders, light-grey strip backgrounds,
  and bilateral grid lines.

- New GHO data-availability helpers, for screening indicator / filter
  combinations before pulling a full result set:

  - [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md)
    returns `TRUE` / `FALSE` / `NA` for whether the server has any rows
    for an indicator and filter.
  - [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)
    returns the row count the same filter would yield, using the OData
    `$count=true` endpoint (no rows transferred).
  - [`gho_coverage()`](https://shanlong-who.github.io/DSIR/reference/gho_coverage.md)
    returns a tibble with `location`, `year_min`, `year_max`, `n_obs`
    per area, using `$select=SpatialDim,TimeDim` to keep the payload
    small.

- [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md)
  gains a `search` parameter, mirroring `gho_indicators(search)`.
  Accepts either a single string (split on whitespace into terms) or a
  character vector (terms used verbatim). All terms must match (AND
  semantics, case-insensitive substring on the indicator `description`
  column). The filter is applied client-side because the UN SDG
  `/Indicator/List` endpoint is not OData and exposes no server-side
  search parameter; the list is small enough (~250 rows) that this is
  cheap.

- New
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md):
  series-exploration helper for SDG indicators. An SDG indicator
  (e.g. `"3.4.1"`) typically contains several series stratified by sex,
  age, or cause;
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  returns a tibble of `(location, series, year_min, year_max, n_obs)` so
  you can see which series exist and how each is covered. This is
  intentionally framed as series-exploration rather than as a
  [`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md)
  /
  [`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)-style
  availability precheck — SDG data is generally complete, so those
  screening helpers are deliberately not provided for SDG.

- New
  [`geomean()`](https://shanlong-who.github.io/DSIR/reference/geomean.md):
  geometric mean of a numeric vector, with optional weights via `w`.
  Useful for aggregating ratio-based health indicators such as UHC
  service-coverage tracers. Handles NA (removed by default), zeros
  (returns 0), and negative values (warns and returns NaN).

- New
  [`iso3_to_m49()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_m49.md):
  maps ISO3 country codes to UN M49 numeric codes using the bundled
  `who_countries` dataset. Non-Member codes return `NA`. Input is
  case-insensitive.

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  and
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  now accept ISO3 codes directly for the `area` argument; M49 codes
  continue to work unchanged. DSIR’s regional vectors (`wpro_cty`,
  `afro_cty`, etc.) can now be passed directly to SDG functions,
  matching the existing GHO workflow. ISO3 and M49 cannot be mixed
  within a single call.

- New
  [`iso3_to_region()`](https://shanlong-who.github.io/DSIR/reference/iso3_to_region.md):
  maps ISO3 country codes to WHO region codes (`"AFR"`, `"AMR"`,
  `"SEAR"`, `"EUR"`, `"EMR"`, `"WPR"`) using the bundled `who_countries`
  dataset. Pass `long = TRUE` for full names (`"Western Pacific"`,
  etc.). Non-Member codes (e.g. Associate Members like `"PRI"`) return
  `NA`. Stays in sync with WHO governance changes reflected in DSIR —
  e.g. Indonesia in WPR since EB156 (May 2025).

### Bug fixes

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md):
  year filtering (`year_from` / `year_to`) is now applied client-side.
  The UN SDG API’s server-side `timePeriodStart` / `timePeriodEnd`
  parameters were causing HTTP 500 errors and ~30x slowdowns on at least
  some indicator/area combinations (e.g. `3.2.1` with `area = "608"`);
  client-side filtering avoids the issue. User-facing behaviour is
  unchanged.
  [`sdg_coverage()`](https://shanlong-who.github.io/DSIR/reference/sdg_coverage.md)
  inherits the fix automatically because it dispatches through
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md).

- `.sdg_get()` now sets a 20-second per-request timeout and exponential
  backoff between retries (`backoff = ~ min(2^.x, 30)`), so a hung
  upstream request cannot stall a call indefinitely.

- The internal pagination helper `.gho_get()` previously produced a
  spurious 1-row, 1-column tibble (`V1` of type list) when the server
  returned an empty result set (`value = []`). Empty `value` chunks are
  now skipped and an empty tibble is returned when no rows accumulate.
  This affected
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  on filters with no matches (e.g. an indicator + area combination GHO
  has no data for) and `gho_indicators(search)` when no indicator name
  matched the search term.

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  now correctly filters when more than one indicator or area code is
  supplied. The SDG API expects multi-value parameters as repeated keys
  (`indicator=A&indicator=B`), but the previous implementation joined
  them with commas (`indicator=A,B`); the API silently dropped the
  filter and returned all rows. Single-value calls were unaffected.

- [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  no longer errors with `duplicate 'row.names' are not allowed` when the
  result spans more than one page. The per-page row-name handling has
  been simplified.

## DSIR 0.5.0

### Breaking changes

- [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md):
  removed the `color` argument and added `accent` instead. The semantics
  are different: `color` previously controlled text colour, while
  `accent` now controls axis line and tick colour. If you used
  `theme_dsi(color = X)` in 0.2.x, change to `theme_dsi(accent = X)` and
  note that the visual effect has shifted from “everywhere” to “axis
  only”. Text colour is now fixed to `grey20` to follow modern
  publication conventions.

### Bug fixes

- [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  now correctly handles long `area` vectors. Previously, passing more
  than ~22 ISO3 codes hit the upstream query string length limit and
  resulted in HTTP 400 errors. Switched from chained OR clauses to the
  OData `in` operator, which generates a much shorter URL and supports
  up to ~115 codes per call.

### New features

- New
  [`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md):
  post-processor for
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  output. Selects the useful columns and renames them to snake_case
  (`id`, `location`, `year`, `dim1`-`dim3`, `value`, `value_num`, `low`,
  `high`, `indicator`). Output schema is stable across indicators —
  missing columns are filled with `NA`. See
  [`?gho_clean`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
  for details.

- New
  [`sdg_clean()`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md):
  counterpart for
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md).
  Renames the SDG API columns to snake_case and flattens the `indicator`
  list-column. Returns `value`, `low`, and `high` as character to
  preserve non-numeric entries (`"<0.1"`, aggregate notes); coerce with
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html) downstream. See
  [`?sdg_clean`](https://shanlong-who.github.io/DSIR/reference/sdg_clean.md)
  for details.

### Improvements

- [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
  redesigned to follow modern publication conventions (BBC, OECD,
  Financial Times style):

  - Removed panel border; axis lines only on left and bottom
  - Removed vertical grid lines (kept horizontal only)
  - Lighter grid colour (`grey92`, was `grey85`)
  - Larger title and subtitle
  - Text colour standardised to `grey20`
  - Title left-aligned to plot edge
  - New `legend_position` argument

- [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  now infers `spatial_type = "country"` when `area` is provided without
  an explicit `spatial_type`. Pass `spatial_type` explicitly to silence
  the message.

- [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  now validates the `area` argument: must be a non-NA, non-empty
  character vector.

## DSIR 0.4.0

### New features

- New `who_countries` dataset: a tibble of all 194 WHO Member States
  with ISO3, ISO2, UN M49 numeric code, official and short names, WHO
  region, and a `is_pic` flag for the 14 Pacific Island Country Member
  States.

- New regional ISO3 character vectors for ergonomic filtering:
  `afro_cty`, `amro_cty`, `searo_cty`, `euro_cty`, `emro_cty`, plus
  `pic_cty`. All are derived from `who_countries` and stay consistent
  with the master table.

### Important data changes

- **`wpro_cty` now contains 28 countries (was 22 in 0.2.0).** This
  reflects the May 2025 World Health Assembly decision (EB156)
  reassigning Indonesia from the South-East Asia Region to the Western
  Pacific Region, along with Cook Islands and Niue, which are full WHO
  Member States but were previously omitted. Code that aggregates over
  `wpro_cty` (sums, counts, joins) will produce different results than
  under DSIR 0.2.x — this is intended.

### Internal

- Added `data-raw/who_countries.R` as the single source of truth for all
  country-related datasets. Editing one file regenerates the master
  tibble and all derived vectors.

## DSIR 0.3.0

### New features

- GHO and SDG network functions now return tibbles instead of plain data
  frames, improving printing of wide result tables. Tibbles inherit from
  data.frame, so existing code continues to work.

## DSIR 0.2.0

CRAN release: 2026-04-21

Initial CRAN submission. Renamed from `DSI` to avoid a name clash with
the existing CRAN `DSI` package.

### New features

- [`gho_dimensions()`](https://shanlong-who.github.io/DSIR/reference/gho_dimensions.md)
  returns the unique values of a dimension column for a given GHO
  indicator, to make it easier to discover which breakdowns (sex, age,
  region, etc.) are available before calling
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md).
- [`sdg_targets()`](https://shanlong-who.github.io/DSIR/reference/sdg_targets.md)
  lists Sustainable Development Goal targets from the UN SDG API,
  complementing
  [`sdg_goals()`](https://shanlong-who.github.io/DSIR/reference/sdg_goals.md)
  and
  [`sdg_indicators()`](https://shanlong-who.github.io/DSIR/reference/sdg_indicators.md).

### Improvements

- [`theme_dsi()`](https://shanlong-who.github.io/DSIR/reference/theme_dsi.md)
  and
  [`dsi_flextable_defaults()`](https://shanlong-who.github.io/DSIR/reference/dsi_flextable_defaults.md)
  now default to the device / package default font (`base_family = ""`),
  so they work on systems where Cambria is not installed. Pass
  `base_family = "Cambria"` to get the original look.
- [`ggpie()`](https://shanlong-who.github.io/DSIR/reference/ggpie.md)
  gains input validation and uses tidy-evaluation helpers internally, so
  `R CMD check` no longer reports undefined global variables.
- `gho_*()` and `sdg_*()` now fail gracefully when the remote service is
  unreachable, per CRAN policy for packages that hit the network. They
  warn and return an empty data frame (or `NULL`) instead of raising a
  hard error.
- Full `roxygen2` help pages for every exported function, with
  cross-references between related functions.
- All runnable examples use `\donttest{}` (not `\dontrun{}`) for
  network-dependent code, so CRAN reviewers can opt into running them.
