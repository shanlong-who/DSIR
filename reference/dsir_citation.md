# Cite the Data Behind a DSIR Analysis

Generate English source citations offline from the original acquisition
records. Use `citation("DSIR")` separately to cite the software.

## Usage

``` r
dsir_citation(x, format = c("text", "table"))
```

## Arguments

- x:

  Raw or cleaned observations from
  [`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
  [`ghe_data()`](https://shanlong-who.github.io/DSIR/reference/ghe_data.md)
  or
  [`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md)
  with acquisition metadata, a batch from
  [`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md),
  [`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
  or
  [`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md),
  or a
  [`data_snapshot()`](https://shanlong-who.github.io/DSIR/reference/data_snapshot.md)
  object or trusted local snapshot file.

- format:

  Return one English string per acquisition (`"text"`) or a tibble
  suitable for a source table (`"table"`).

## Value

A character vector or a tibble. The table reports the source, provider,
dataset, indicator, label, unit, backend, original UTC retrieval time,
public endpoint, query scope and reported release. Unknown fields remain
missing. A missing core citation field sets `status` to `"incomplete"`
and is listed in `missing_fields`. Current row count and processing
state are separate from the original selection. Delivery, refresh
outcome, and any comparison reference and verification time are separate
from the recorded data source.

## Details

This function never refreshes a cache, resolves labels online or uses
the date of a cache read as the retrieval date. API timestamps and
verification editions do not establish the source release. The scope
describes the request, which may include years or areas without
observations. For programme releases, citations identify the edition and
source file retrieved, even when the request did not pin an edition.
Review changes made after retrieval, especially edits to plain tables
where DSIR cannot track modifications.

Pass the whole batch. The combined data table lacks the individual
acquisition records. Failed items are omitted with a warning. A failed
request or a table without acquisition records cannot be cited on its
own. Only recognized public endpoints and non-sensitive filter fields
are shown.

## See also

[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md),
[`compare_snapshots()`](https://shanlong-who.github.io/DSIR/reference/compare_snapshots.md)

## Examples

``` r
if (FALSE) { # interactive() || identical(Sys.getenv("DSIR_RUN_LIVE_TESTS"), "true")
x <- gho_data("MCV2", area = "PHL", year_from = 2022, backend = "xmart")
if (isTRUE(dsir_metadata(x)$result$complete)) {
  dsir_citation(x)
  dsir_citation(x, format = "table")
}
}
```
