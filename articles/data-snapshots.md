# Cache, resume and compare health data downloads

[`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
records an extract that you already have.
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)
compares two such extracts without calling an API. Each snapshot covers
one GHO or SDG indicator, or one GHE cause, from one backend. The
existing
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
function caches an expression.

The [WHO OData guide](https://www.who.int/data/gho/info/gho-odata-api)
describes dimension and time filters. These helpers retain the supplied
extract rather than fetching another view of the source.

## Start from a complete query

Use raw
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
output so every returned dimension and metadata column is retained.
Repeat the same query with the same backend later. These network
examples are displayed without execution. To practise offline, skip to
**A reproducible offline comparison**.

``` r

library(DSIR)

old_data <- gho_data("WHS4_100", spatial_type = "country", area = "PHL",
                     year_from = 2020, backend = "xmart", clean = FALSE)
data_snapshot(old_data, file = "snapshots/gho_old.rds")

# Later, repeat exactly the same selection.
new_data <- gho_data("WHS4_100", spatial_type = "country", area = "PHL",
                     year_from = 2020, backend = "xmart", clean = FALSE)
data_snapshot(new_data, file = "snapshots/gho_new.rds")

result <- compare_snapshots("snapshots/gho_old.rds", "snapshots/gho_new.rds")
result$summary
result$modified
```

The legacy backend is also supported; choose it explicitly in both
queries. Explicit backends do not switch providers. A failed or
incomplete retrieval cannot silently replace a good file. Existing paths
cause an error unless `overwrite = TRUE` is explicitly requested.

For an [official programme
release](https://shanlong-who.github.io/DSIR/articles/ghe-xmart.md),
keep the original acquisition record. You can compare two editions of
the same programme series with the same selection and observation keys.
Check `old_release` and `new_release` in `result$summary`. Use
[`dsir_citation()`](https://shanlong-who.github.io/DSIR/reference/dsir_citation.md)
to cite the edition and file actually retrieved, even when you requested
the latest.

For cleaned data, use
`gho_clean(data, keep_dimensions = TRUE, keep_metadata = TRUE)`. The
default 15-column cleaned schema does not retain all identity
information and is rejected. Fields discarded before snapshot creation
cannot be recovered. In particular, the snapshot preserves the data
returned by DSIR; it cannot add publication-state or release evidence
absent from the supplied frame.

## A reproducible offline comparison

This synthetic example includes male and female observations for the
same country and year. Matching only country and year would be
ambiguous.

``` r

library(DSIR)

old_data <- data.frame(
  IndicatorCode = "EXAMPLE", SpatialDimType = "COUNTRY",
  SpatialDim = "PHL", TimeDimType = "YEAR",
  TimeDim = c(2020L, 2020L, 2021L, 2021L),
  Dim1Type = "SEX", Dim1 = rep(c("SEX_MLE", "SEX_FMLE"), 2),
  Dim2Type = "AGEGROUP", Dim2 = "AGEGROUP_YEARS15-49",
  Dim3Type = NA_character_, Dim3 = NA_character_,
  NumericValue = c(10, 12, 20, 22),
  Comments = NA_character_
)
scope <- list(spatial_type = "country", area = "PHL",
              year_from = 2020, year_to = NULL)
old_path <- tempfile(fileext = ".rds")
new_path <- tempfile(fileext = ".rds")
data_snapshot(old_data, old_path, backend = "legacy", scope = scope)
```

An imported frame has no recorded request, so this example declares its
complete scope. `year_to = NULL` means the query has no upper year
limit; an additional year can therefore be an addition under the same
selection.

``` r

# Keep three old observations; omit the female observation from 2021.
new_data <- old_data[1:3, ]
new_data$NumericValue[1] <- 11
new_data$Comments[3] <- "Updated explanatory note"

# Add an observation in a later year.
new_row <- old_data[1, ]
new_row$TimeDim <- 2022L
new_row$NumericValue <- 30
new_data <- rbind(new_data, new_row)
data_snapshot(new_data, new_path, backend = "legacy", scope = scope)

result <- compare_snapshots(old_path, new_path)
result$summary[, c("n_old", "n_new", "n_added", "n_removed", "n_modified",
                  "n_unchanged", "n_value_modified", "n_metadata_only")]
#> # A tibble: 1 × 8
#>   n_old n_new n_added n_removed n_modified n_unchanged n_value_modified
#>   <int> <int>   <int>     <int>      <int>       <int>            <int>
#> 1     4     4       1         1          2           1                1
#> # ℹ 1 more variable: n_metadata_only <int>
result$modified[, c("TimeDim", "Dim1", "old_value", "new_value",
                   "absolute_change", "relative_change", "change_type")]
#> # A tibble: 2 × 7
#>   TimeDim Dim1   old_value new_value absolute_change relative_change change_type
#>     <int> <chr>      <dbl>     <dbl>           <dbl>           <dbl> <chr>      
#> 1    2020 SEX_M…        10        11               1             0.1 value      
#> 2    2021 SEX_M…        20        20               0             0   metadata_o…
```

The result has one added observation, one removed observation, one value
modification, one metadata-only modification, and one unchanged
observation. The historical value changes from 10 to 11, an absolute
change of +1 and a relative change of 0.1 (10%). The primary value
remains 20 for the note-only modification. `modified$changed_fields`
names the fields that changed; `modified$old` and `modified$new` are
data-frame columns retaining the complete old/new tables in the same
order as the modified observations. For example, `modified$old[1, ]`
retrieves the first corresponding old row. `added`, `removed` and
`unchanged` also contain complete observations.

``` r

saved <- readRDS(old_path)
saved$schema_version
#> [1] 1
saved$key
#>  [1] "IndicatorCode"  "SpatialDimType" "SpatialDim"     "TimeDimType"   
#>  [5] "TimeDim"        "Dim1Type"       "Dim1"           "Dim2Type"      
#>  [9] "Dim2"           "Dim3Type"       "Dim3"
identical(saved$data, old_data)
#> [1] TRUE
```

## Identity and compatibility

Default matching includes the indicator, geographical type/code,
temporal type/value, positional dimension type/code pairs, all available
named dimensions, detailed temporal coordinates, unit and measure
family. Legacy data-source dimensions also participate. Record IDs and
provider-reported timestamps are metadata. Duplicate keys or a populated
dimension code without its type cause an error. Add a genuinely
additional semantic dimension through `key`; do not add a row number or
record ID merely to hide duplicates.

The two snapshots must have the same source, backend, indicator, layout,
origin, complete query scope and identity specification. Unit and
measure-family context must also agree. A PHL-only query cannot be
compared with a WPR query as though the additional countries were source
revisions. Raw and cleaned representations must not be mixed.

Recorded scope comes from the existing `who_provenance` request
information. After filtering locally, pass a named `scope` covering
**all** filters. The helper rejects stale row counts when scope is
inferred, but cannot detect local edits that leave row count unchanged.
A declared scope is the caller’s auditable assertion; the helper cannot
verify what a manually imported or edited frame originally represented.
Scope strings are compared conservatively: equivalent requests with
differently written filter expressions may be rejected. Equal keys and
scope do not independently establish scientific equivalence.

## Values, metadata and precision

By default, numeric value, uncertainty bounds and the original display
value are value fields. All other non-key columns are metadata fields. A
changed label, note, service ID or provider timestamp can therefore
produce a metadata-only modification. Snapshot and retrieval times do
not.

NA matches NA; NA versus a known value is a change. Integer/double
numeric representation and JSON’s null-only logical columns are handled
without false changes. Missing optional metadata is treated as missing,
with column additions, removals and type changes also reported in
`schema_changes`. List-note order is preserved. Unsupported non-missing
type conversions stop comparison instead of guessing.

The default numerical tolerance is zero. To compare only numeric values
with a chosen absolute tolerance:

``` r

compare_snapshots(old_path, new_path, fields = "NumericValue",
                  tolerance = 1e-8)$summary$n_modified
#> [1] 1
```

Selecting `fields` restricts which changes count; this example
deliberately ignores the note change. Character display strings are
exact even when numeric values are within tolerance. Absolute change
means signed `new - old`. Relative change is `(new - old) / old`, and is
NA for zero/missing old values or non-finite calculations.

## Save GHE and SDG extracts

Request the same selection when creating the next snapshot. GHE keys
include cause, measure, sex and age. SDG keys include the exact series,
M49 area, reported period and named dimensions. The original provider
columns stay in the saved table.

``` r

ghe <- ghe_data("PHL", year = 2021, sex = "TOTAL", age = "TOTAL",
  cause = 0, measure = "deaths")
data_snapshot(ghe, file = "snapshots/ghe-old.rds")

sdg <- sdg_data("3.6.1", area = "PHL", year_from = 2021, year_to = 2021,
  clean = FALSE)
data_snapshot(sdg, file = "snapshots/sdg-old.rds")
```

A complete retrieval with typed observation columns can record an empty
selection. If an empty response has no observation schema, the snapshot
cannot establish matching keys and stops with an error.

## Four different times and decisions about reports

- **Source modification time:** retain a provider-reported field if
  available. Its semantics may be uncertain. Legacy `Date` and xMart
  system commit dates do not by themselves prove an official observation
  revision or publication.
- **Retrieval time:** when DSIR fetched the extract, if recorded in
  provenance. Creating a snapshot from an older in-memory frame does not
  change that time.
- **Snapshot creation time:** when the RDS wrapper was created,
  explicitly UTC.
- **Latest observation year:** the latest period represented in the
  data. It is not a timestamp for retrieval, creation or revision.

Saved extracts demonstrate differences observed in those extracts. They
cannot establish the exact date or reason for a source revision. To
review an existing report, inspect additions, removals and value
modifications within the countries, periods and dimensions that the
report actually used. Also review metadata-only changes if notes, labels
or annotations appear in outputs. The helpers do not track a report’s
dependencies and make no automatic decision to regenerate it.

Snapshots are plain local RDS files, not a cryptographic audit trail. No
hash is based on serialized bytes: reordering rows does not create a
change. No credentials or environment settings are collected. Check your
own free-text data for sensitive information before saving or sharing a
file.

## Reuse GHO observations offline

Suppose you are preparing a vaccination report before a trip. Download
the observations while online and record the provider. This example
requests the second dose of measles vaccine in three countries for three
years. The code below is for an interactive session and does not run
during a package build.

``` r

library(DSIR)
countries <- c("PHL", "LAO", "VNM")
online <- gho_data(
  "MCV2", area = countries, year_from = 2022, year_to = 2024,
  backend = "xmart", cache = "refresh", check_freshness = TRUE
)
dsir_metadata(online)$result
dsir_metadata(online)$freshness
```

A complete download can still lack a country-year. Before leaving, try
the same request in a fresh session. This time retain extra fields to
check the nine expected country-years. The cache holds observations
before cleaning.

``` r

library(DSIR)
countries <- c("PHL", "LAO", "VNM")
saved <- gho_data(
  "MCV2", area = countries, year_from = 2022, year_to = 2024,
  backend = "xmart", cache = "only",
  keep_dimensions = TRUE, keep_metadata = TRUE
)
record <- dsir_metadata(saved)
record$delivery
record$refresh
record$sources
coverage <- dsir_check_coverage(saved, countries, 2022:2024)
print(coverage[, c("iso3", "year", "status")])
if (nrow(coverage) != 9L || any(coverage$status != "observed")) {
  stop("Review coverage and retrieval diagnostics before reporting.")
}
```

| `cache` | When to use it |
|----|----|
| `"off"` | Default online request. No GHO observations are written to disk. |
| `"refresh"` | Try to update the local entry now. |
| `"prefer"` | Reuse the entry for `max_age` days (default 7), then try to refresh it. |
| `"only"` | Work offline. Specify `"xmart"`, `"legacy"` or `"release"` as the backend. Repeat the same `release` for an official edition. An unusable entry produces a failed result with a warning. |

By default, DSIR uses
`file.path(tools::R_user_dir("DSIR", "cache"), "gho", "v1")`. Set
`cache_dir` to use another trusted local directory. Keep it separate
from checkpoints, report snapshots and shared project files. The default
directory allows 256 MiB per provider, including the previous copy of
each entry. If a write would exceed this limit, DSIR returns the
download with a warning and leaves existing entries intact. Choose
another local directory for larger collections.

Keep the same indicator, provider, areas, years, population breakdowns
and cache directory. Reordering the same area codes is fine. A smaller
selection needs its own download. Automatic provider selection can
require an online check even with a populated cache. A historical
reference comparison retains its date. Reading the cache offline cannot
establish the current release. Requesting a new check with
`cache = "only"` returns `unverified`. Any earlier check appears under
`freshness$previous`.

### Decide whether an older copy is acceptable

By default, a failed update reports a failure. Set
`on_failure = "cache"` to allow the same provider’s matching copy after
a temporary outage or for an expired offline read. The default
`max_stale = 30` counts days from the **original download**. For
example, after a time-out on day 10, a 7-day normal limit and a 30-day
recovery limit allow the previous copy. On day 31 the same settings
reject it. A read never resets the clock.

Check `delivery$mode` and `refresh$status` separately. A `fallback`
delivery can contain a complete extract even though the refresh failed.
A valid empty response stays empty. DSIR rejects inconsistent record
counts or indicator identities. It will not patch missing years from
another provider.

### Resume a batch after a restart

Choose a new local folder per job. A checkpoint stores the progress of
that job independently of the ordinary observation cache. Save this
script. For a first run leave `restart` at `FALSE`. If interrupted,
change it to `TRUE` and rerun the same script in a new session.

``` r

library(DSIR)
restart <- FALSE
job <- file.path(tools::R_user_dir("DSIR", "data"), "vaccination-report")
batch <- gho_download(
  c("MCV2", "WHS4_100"), area = c("PHL", "LAO", "VNM"),
  year_from = 2022, year_to = 2024, backend = "xmart",
  checkpoint = job, resume = restart
)
batch$status
```

Keep the codes in their original order and preserve the filters and
cache policy. Completed indicators can be reused. An interrupted
indicator starts again at page one to avoid mixing revisions. Inspect
progress, refresh outcomes and retrieval dates before combining results.
For an in-memory retry, use `gho_download(batch)`. This does not update
the checkpoint. If saving stops midway, check `batch$checkpoint$durable`
and `batch$checkpoint$saved_codes` before resuming from disk.

When using
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
to refresh a saved batch, pass the whole batch. A failed, incomplete or
fallback-dependent batch leaves the previous file intact and returns the
current diagnostics. A confirmed empty DSIR response can replace earlier
records. The combined `batch$data` table alone cannot reveal which
requests failed. Preserve each reviewed report extract separately with
[`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md).

### Cite the observations and software

``` r

dsir_citation(saved)
sources <- dsir_citation(batch, format = "table")
print(sources)
citation("DSIR")
```

Citations use the recorded acquisition date, even after offline replay.
Failed requests in a batch have no observations to cite and are omitted
with a warning. In the source table, review `status` and
`missing_fields`. Check missing fields and distinguish the original
download from a later subset. A release used for comparison is a
separate reference. Cite the software separately from the observations.
