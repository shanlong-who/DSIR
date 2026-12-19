# Save Global Health Observations as an Auditable Data Snapshot

Wraps an already retrieved GHO, GHE or SDG table with its identity,
query context and creation time. It makes no network requests and never
fills, rounds, aggregates or otherwise changes observations.

## Usage

``` r
data_snapshot(
  data,
  file = NULL,
  source = NULL,
  indicator = NULL,
  backend = NULL,
  scope = NULL,
  key = NULL,
  value_fields = NULL,
  overwrite = FALSE
)
```

## Arguments

- data:

  A data frame returned by
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
  with `clean = FALSE`, or by
  `gho_clean(..., keep_dimensions = TRUE, keep_metadata = TRUE)`. The
  default 15-column GHO output has insufficient identity context. For
  GHE use
  [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md).
  For SDG use
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  with `clean = FALSE`. Each snapshot contains one indicator or GHE
  cause from one backend.

- file:

  Optional local RDS path. Parent directories are created as needed.
  With `NULL`, return an in-memory snapshot without writing a file.

- source:

  Optional source identifier, one of `"gho"`, `"ghe"` or `"sdg"`. It
  must agree with the observation layout and recorded origin.

- indicator:

  Optional indicator or GHE cause code, normally read from the data.
  Supply it for an explicitly declared, empty selection.

- backend:

  Optional backend identifier: `"legacy"`, `"xmart"` or `"release"` for
  GHO, `"xmart"` for GHE and `"unsdg"` for SDG. Session options are
  never used to guess an imported table's origin.

- scope:

  Optional, non-empty named list describing the complete query and any
  local filtering, for example
  `list(area = "PHL", year_from = 2020, year_to = NULL)`. Names and sets
  of values are canonicalized for comparison. With `NULL`, use the
  recorded request identity and selection from a complete DSIR retrieval
  whose recorded observation count still matches `data`. After local
  subsetting, supply an explicit scope; do not infer query limits from
  observed coverage.

- key:

  Optional additional semantic identity columns. Required source
  identity and dimension columns are always included. This argument can
  resolve a genuinely additional dimension, not hide duplicate
  observations.

- value_fields:

  Optional fields classified as values. Defaults to numeric value,
  bounds and the original display value, when present. The primary
  numeric field is always required.

- overwrite:

  Logical. Replace an existing file? Default `FALSE`.

## Value

The snapshot, invisibly when written to `file` and visibly otherwise.

## Details

The result is an ordinary R list, classed `dsir_data_snapshot`, with
`schema_version = 1L`, `created_at` (UTC POSIXct), `source`, `backend`,
`indicator`, `layout`, `origin`, `scope`, `provenance`, `retrieved_at`,
`source_timestamp_fields`, `key`, `value_fields`, `primary_value`,
`context_fields` and the complete, unmodified `data` frame. Read a saved
snapshot with [`readRDS()`](https://rdrr.io/r/base/readRDS.html). This
is distinct from
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md),
which caches an expression and returns its value without this comparison
contract.

Default identity includes indicator, geographical type/code, temporal
type/value, all positional dimension type/code pairs and every named
`DIM_*` (or cleaned `dim_*`) column. Available detailed time
coordinates, unit and measure family also participate. A legacy
data-source dimension is identity; xMart's free-text source provenance
is metadata. Row numbers, service record IDs and modification timestamps
are not matching keys. Duplicate keys, untyped active dimensions and
missing core identifiers are errors. An inactive dimension may have both
type and code missing.

Programme releases require the original acquisition record. The
programme and series identify the source across editions. The requested
and actual releases are retained in the acquisition record and excluded
from the automatically recorded selection so editions can be compared.

GHE identity includes country, year, sex, age, cause and measure, with
the unit required. SDG identity includes indicator, series, M49 area,
native period and all named dimensions. SDG dimensions and attributes
are exposed as `dim_*` and `attr_*` columns for comparison. The original
display value and derived numeric value (`value_num`) are compared
separately. The original SDG table in the snapshot keeps its nested
columns intact. If a source returns an empty table without its
observation schema, the query alone cannot establish keys and the
snapshot is rejected. The observation code must agree with the recorded
query, including when a local scope is supplied. Comparison checks this
agreement again on read. A cached extract retains any recorded delivery
and freshness information. After a failed refresh, use a new file to
archive a fallback extract.

Four different times must remain separate:

- Source modification time: a provider-reported field, if supplied.
  `Date` / `updated` is preserved verbatim. Its presence does not
  establish an authoritative observation revision time; xMart system
  commits can reflect processing.

- Retrieval time: the original DSIR acquisition record (recorded in UTC
  by the clients), or `NA` when unavailable.

- Snapshot creation time: when this wrapper was made, explicitly UTC.

- Latest observation year: a property of the data, never an update time.

Only information present in the supplied frame and declared arguments is
recorded. No credentials, environment variables, session options or HTTP
request objects are collected. Credential-like field names,
authenticated URLs and unsupported objects are rejected. Callers remain
responsible for checking their own free-text observations and metadata
before saving.

A declared scope is an auditable caller assertion, not proof of
completeness. Local edits that preserve the original row count cannot be
detected from provenance alone. Always declare a new scope after
changing selection. Snapshots record what DSIR returned; fields already
discarded upstream or by a cleaner cannot be recovered. No content hash
is used: comparison operates on keys and values rather than R
serialization bytes.

## See also

[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md),
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md),
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
[`gho_last_updated()`](https://shanlong-who.github.io/DSIR/reference/gho_last_updated.md).

## Examples

``` r
x <- data.frame(
  IndicatorCode = "EXAMPLE", SpatialDimType = "COUNTRY",
  SpatialDim = "PHL", TimeDimType = "YEAR", TimeDim = 2020L,
  Dim1Type = "SEX", Dim1 = "SEX_BTSX",
  Dim2Type = NA_character_, Dim2 = NA_character_,
  Dim3Type = NA_character_, Dim3 = NA_character_, NumericValue = 10
)
old <- data_snapshot(x, backend = "legacy",
                     scope = list(area = "PHL", year_from = 2020))
x$NumericValue <- 12
new <- data_snapshot(x, backend = "legacy",
                     scope = list(area = "PHL", year_from = 2020))
compare_snapshots(old, new)$modified

if (FALSE) { # \dontrun{
old_data <- gho_data("WHS4_100", clean = FALSE)
data_snapshot(old_data, file = "snapshots/gho_old.rds")

# Later, repeat exactly the same query using the same backend.
new_data <- gho_data("WHS4_100", clean = FALSE)
data_snapshot(new_data, file = "snapshots/gho_new.rds")
result <- compare_snapshots("snapshots/gho_old.rds",
                            "snapshots/gho_new.rds")
result$summary
result$modified
} # }
```
