# DSIR design notes

The original review covered main at `634c2bf` (DSIR 0.10.0) on 2026-10-04.
The contracts below also record the later changes through DSIR 1.0.0.
For file locations and maintenance entry points, see the
[repository maintenance guide](repository-hygiene.md).

These notes preserve useful decisions from the former
`conversation-export.md`, `development_proposals.md`, and development
sections of `AGENTS.md` and `CLAUDE.md`. They are a maintenance record,
not a commitment to add features. Current behavior is defined by the source,
tests, help pages, and [release notes](../../NEWS.md).

## Implemented proposals

| Earlier proposal | Current status and evidence |
| --- | --- |
| Download only the requested GHO dimension column | Implemented in 0.8.0: `gho_dimensions()` uses `.gho_build_url(select = dimension)`. See [GHO source](../../R/gho.R) and [dimension tests](../../tests/testthat/test-gho-dimensions.R). |
| Add server-side GHO breakdown filters | Implemented in 0.8.0 with explicit `dim1`, `dim2`, and `dim3` arguments. The generic `filter_extra` sketch was not adopted. See [availability tests](../../tests/testthat/test-gho-availability.R). |
| Keep plotting guidance in a vignette | Implemented in [visualizing indicators](../../vignettes/visualizing-indicators.Rmd): interval ribbons, facets, forest comparisons, dumbbell plots, and progress tracking. No separate forest or dumbbell export was added. |
| Add average annual rate of reduction | Implemented as [`aarr()`](../../R/aarr.R) in 0.8.0. It returns a fraction: the regression method is `1 - exp(slope)`; the endpoint method is `1 - (last / first)^(1 / elapsed_years)`. |
| Share HTTP configuration between fetching and counting | Implemented in 0.9.0 through [`.dsi_request()`](../../R/http.R), used by GHO fetch/count and SDG fetch. Response parsing remains specific to each endpoint. |

## Settled feature boundaries

| Idea | Decision and rationale |
| --- | --- |
| `get_latest()`, `ggdot()` | Declined in the 2026-05-13 development record. Straightforward data selection and chart recipes belong in analysis code. Do not reopen without a user request. |
| `ggbar()`, `ggcol()` | Deferred as thin wrappers around explicit ggplot code; no export is planned. |
| `ggforest()`, `ggdumbbell()` | The 0.8.0 development record chose vignette recipes rather than new exports. |
| `project_indicator()` | The original one-line wrapper remains out of scope. The [1.1.0 design](projection-and-target-assessment.md) adds explicit scenarios, assessments and comparisons across editions. |
| `aggregate_regions()` | Not adopted in the 0.8.0 review: aggregation rules depend on the indicator and population weights require continuing maintenance. `who_countries` provides identifiers and regions, not an annual population-weight series. Supply suitable weights and document the aggregation method in each analysis. |
| `gho_indicators(force_refresh = ...)` | Not adopted in the 0.8.0 review. The actual cache defect was fixed: failed/empty catalog fetches are not cached, so the next cleaner call can retry. A successful catalog remains session-cached; refreshing that cache is a separate, unimplemented capability. |
| `who_iso3()`, `standardize_country_names()`, WHO name override vectors | Deferred. Existing `countrycode()` custom matches cover typical needs. Consider a small override vector only if repeated WHO-specific naming needs justify maintenance; no new export is planned. |
| Excess-mortality/ACM event and validation helpers | Deferred until the source calculator and its input-template assumptions are stable. Do not extract project-specific helpers prematurely. |

## Contracts worth preserving

- **Stable interface in 1.0.0:** keep the DSIR data class, typed core columns,
  acquisition timestamps and result fields compatible. Provider-specific
  checks, timestamp interpretation, additional diagnostics and map interfaces
  may evolve. Preserve acquisition evidence across cleaning and snapshot reads.
- **Observation storage:** GHO disk caching is opt-in. Key by the full selection,
  actual provider and origin. An online automatic selection still runs before
  replay. Offline reads require a fixed backend. Only explicit permission
  allows time-bounded recovery after a transient outage. A complete empty
  selection supersedes existing observations. Keep refresh and delivery
  separate from the original request, coverage and official verification.
  Preserve a previous generation and publish a validated candidate under a
  per-key lock. Never load an untrusted local RDS file.
- **Restart and citation:** checkpoint complete items in the original code order,
  independently of the observation cache. Restart an interrupted indicator at
  the first page. Do not promote an unfinished or fallback-dependent batch to
  a new snapshot. Generate citations from the original acquisition records.
  The official TB or WHO/UNICEF reference used for checking is separate from
  the backend used for download.


- **Acquisition metadata:** raw and cleaned downloads and discovery
  results expose metadata through `dsir_metadata()`. Server
  retrieval time, cache delivery, historical fallback and current table size
  are distinct. Source counts precede local filtering and GHE measure pivoting.
  SDG records pagination before local filters; unknown completeness stays
  unknown. Cleaners and explicit S3 conversion retain acquisition records,
  including on empty results. Existing WHO attributes remain compatible;
  failed SDG list requests still return `NULL`. Plain-table metadata describes
  acquisition and does not track arbitrary later transformations.
- **Data objects:** development after 0.13.0 adds
  `as_dsir_data()` conversion of cleaned tables. Since 0.13.0.9002, cleaners
  default to this subclass, with an explicit `output = "tibble"` alternative.
  Since 0.15.0, GHO and SDG observation downloads also use this subclass by
  default. Raw mode and directories retain their provider columns. The
  corresponding cleaner accepts already cleaned tables and cannot recover
  omitted fields. Named dimension codes are recorded at cleaning time,
  separately from the breakdowns present in current rows.
  The subclass describes structured data with metadata,
  not a guarantee of unmodified API observations. Source provenance remains
  historical; current coverage is computed from current rows. Valid mutations
  retain the class, flag derived columns and invalidate affected interpretation.
  Invalid core schemas, joins, binding and persistent grouping drop object
  metadata. Cleaning records live in attributes on both outputs and distinguish
  cleaning time from retrieval time. They summarize retention and constant
  semantic context without hiding a copy of raw observations in the object.
  Automatic and explicit `trend` and `compare` plots return ggplots after checking
  indicator/measure/unit identity, population strata, unique positions and
  field-review status. They never aggregate, convert units, select a latest
  year implicitly or bridge missing annual observations. Other chart types
  remain outside this first experimental method.
- **Experimental maps:** since 0.13.0.9003, `dsir_map()` accepts DSIR objects,
  ordinary tables and supplied `sf` polygons, returning a ggplot. WHO ADM0
  geometry remains external, with explicit download permission and validated
  per-country caches. ISO3 and stable feature IDs must match; empty/invalid
  geometries and ambiguous analysis keys fail. Never repair, simplify, dissolve
  or fill WHO gaps from other sources automatically. The observed empty
  Philippine geometry is checked from the data, not a hard-coded blacklist.
  Supplied polygons may use other keys and need no network. Retain the shared
  plot semantic checks, common-year requirement and no-aggregation rule.
  Map metadata records creation and per-country acquisition, not an audit of
  later ggplot edits. Item modification time is not a boundary reference date.
  Explicit point maps use the same WHO layer's published centre fields and a
  separate cache. The snapshot date records coordinate retrieval. Keep all
  requested points and mark Western Pacific display outliers at their
  reported coordinates.
- **Visualization helpers:** keep the public `ggpie()` API and behavior for
  existing scripts. Limit DSIR pie chart work to compatibility and bug fixes.
  Recommend `ggforma::ggpie()` for new projects. Continue maintaining
  `theme_dsi()` and `theme_dsi_facet()` for DSIR's plots and existing users.
- **Public discovery catalogs:** `gho_catalog` retains backend-specific rows;
  `sdg_catalog` preserves nested series and their shared indicator links;
  `ghe_catalog` lists causes and measures separately rather than inventing
  combinations. Snapshot, package and reported provider versions are distinct.
  Original retrieval dates and GHE reference scope are recorded. Historical
  fallback may seed a first catalog only when explicitly enabled; failed or
  partial refreshes cannot overwrite an existing catalog. These datasets do
  not change live discovery or prove that observations are available.
- **Default cleaned schema:** the 15-column order and types are defined in
  [`R/clean_schema.R`](../../R/clean_schema.R). Empty cleaner output has
  these same types. The 0.10.0 optional dimensions and metadata add columns
  without changing that default; `bind_indicators()` preserves extra fields.
- **Values and labels:** preserve raw `value` alongside numeric
  `value_num`. WHO Member State labels come from `who_countries$name_short`.
  GHO additionally resolves its region/world codes; SDG falls back to raw
  `geoAreaName` for non-Member areas. SDG's human indicator label comes
  from observation `seriesDescription` and may be missing.
- **Country codes:** `who_countries$m49_code` is the M49 source, not
  `un_m49`. It uses three-character zero-padded values.
  `m49_to_iso3()` accepts padded and bare forms; aggregates and non-Member
  areas return NA. SDG area resolution rejects mixed ISO3 and M49 input,
  warns and drops unknown ISO3 codes, and errors if none remain.
- **GHO discovery:** supplying `area` without `spatial_type` assumes
  country data and informs the caller. Use `gho_dimensions()` to discover
  actual codes; sex codes include prefixes such as `SEX_BTSX`.
  A missing or invalid requested column can produce an API error, which
  follows the documented fail-soft behavior.
- **Failure shapes:** raw `gho_data()` can return a zero-column empty
  tibble; `gho_clean()` converts empty input to the typed default schema.
  Cleaning may fetch the indicator catalog on its first call.
- **Catalog caching:** cache only successful non-empty results. The
  [cache regressions](../../tests/testthat/test-gho-catalog-cache.R)
  protect recovery after an offline first call. Since 0.11.0, xMart reference
  caches expire after ten minutes and are scoped to backend and origin.
  Legacy indicator discovery now falls back to a dated bundled catalog after
  request or parsing failures. Snapshot results carry `catalog_snapshot`
  metadata and must not be cached as live results. Successful empty searches
  do not trigger fallback. Rebuild through `data-raw/gho_indicators.R`.
- **Backend selection:** GHO defaults to `auto`. Since 1.0.0 the public
  country path first checks the dated policy in `R/who_auto.R`. The
  2026-12-19 comparisons covered TB incidence against GTB 2026, MCV2
  and DTP3 against the 2025 WUENIC revision, and infant, under-five
  and neonatal mortality against UN IGME (both sexes, total wealth).
  Legacy matched those comparisons. Retest estimates and comparable
  strata at each new edition before changing the policy ID. Timestamps
  alone are insufficient. No general preference extends to HPV or PCV.
  Custom origins, dimension filters and non-member areas skip this rule.
  Otherwise, when no rule applies, start with xMart.
  A shared selector checks the directory and whole-indicator availability before
  user filters. Only a missing directory code or a verified zero-row indicator
  permits legacy fallback. Failed/malformed requests, invalid routes/schemas,
  filtered emptiness and partial coverage do not. Geography/year restrictions
  are preserved; native/M49 geography and named/positional dimensions block
  fallback. No cross-provider combination or inferred dimension translation occurs.
  Standalone timestamps and dimension lookups lack country scope. Auto keyword
  discovery searches xMart only. Since 0.18.0, an explicit `"both"` in
  `gho_indicators()` searches both directories and returns provider-labelled
  rows with xMart first for shared codes. Downloads retain the single-provider
  policy. Explicit backends stay fixed and override the
  session option. Selection is not cached; results record the actual backend,
  requested mode and fallback reason. Cleaner lookups follow recorded origins.
  GHE always uses xMart; the bundled catalog stays limited to legacy discovery
  and labels. Snapshot identity records the actual backend, never `auto`.
- **Programme releases:** explicit observation requests only. Keep each
  series mapping, edition, source URL and digest together. Fixed files
  must match their recorded SHA-256, even on rolling endpoints. Review
  schema, units, keys, coverage and uncertainty bounds before adding pins.
  Separate moving and fixed cache identities. Require fixed checkpoints.
- **Paging:** since 0.11.0, the optional WHO xMart adapter validates row counts,
  stable identifiers and page consistency; incomplete downloads are discarded.
  The legacy GHO adapter follows OData next links. SDG validates page
  and row counts, combines unlike nested columns with `vctrs::vec_rbind()`, and
  applies local filters only after retrieval is complete. Coverage must preserve
  warnings and genuine missing series codes.
- **HTTP and parsing:** keep timeout/retry policy in `R/http.R`.
  Preserve fail-soft handling for request and JSON errors, and interpolate
  external error messages through variables to avoid interpreting braces
  as cli/glue expressions.
- **Package size and portability:** keep vignette-only data manipulation
  packages in Suggests, use portable font defaults, and avoid hidden network
  or population-data dependencies in new analytical helpers.

## Provenance

The earlier proposal document described 0.7.1 and contained conceptual code
and local file links; the conversation export contained a GHO review plus
tool records. The agent files mixed lasting rules with 0.7.0–0.9.0 session
status and machine-specific setup. This review reconciled those records
with the implemented 0.10.0 source rather than treating old suggestions as
open work.

The original text remains available in Git history at
[the pre-cleanup commit](https://github.com/shanlong-who/DSIR/tree/634c2bf).
Historical release notes, package source, tests, data, and releases are
unchanged by this documentation cleanup.
