# Snapshot an Expensive Expression to a Local File

Evaluates an expression — typically an API pull such as a
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
/
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
pipeline — and saves the result to an `.rds` file. On later calls, the
saved snapshot is read back instead of re-evaluating the expression, so
analyses re-run reproducibly and offline once the data have been
fetched.

## Usage

``` r
snapshot(expr, file, refresh = FALSE, max_age = Inf)
```

## Arguments

- expr:

  An expression producing the object to snapshot. Evaluated lazily —
  only when no usable snapshot exists (see Details).

- file:

  Path of the snapshot file (conventionally `.rds`). Read with
  [`readRDS()`](https://rdrr.io/r/base/readRDS.html) and written with
  [`saveRDS()`](https://rdrr.io/r/base/readRDS.html).

- refresh:

  Logical. Re-evaluate `expr` even if a snapshot exists? Default
  `FALSE`.

- max_age:

  Numeric. Maximum acceptable snapshot age in **days**; an older
  snapshot triggers re-evaluation as if `refresh = TRUE`. Default `Inf`
  (a snapshot never expires).

## Value

The snapshotted object: either the value of `expr` or the contents of
`file`, per the logic above. A message states which of the two was used.

## Details

The decision logic is:

1.  If `file` exists, `refresh = FALSE`, and the snapshot is younger
    than `max_age` days, the snapshot is read and returned. `expr` is
    **not** evaluated.

2.  Otherwise `expr` is evaluated. A usable result is saved and
    returned. A confirmed, complete empty DSIR response supersedes any
    earlier rows.

3.  For ordinary R objects, `NULL`, a zero-row data frame or an empty
    list triggers a warning. The previous snapshot is returned when
    available, otherwise the empty result is returned. No file is
    written.

A failed, incomplete or fallback-dependent DSIR refresh returns the
attempted result with a warning and leaves the file unchanged. Inspect
[`dsir_metadata()`](https://shanlong-who.github.io/DSIR/reference/dsir_metadata.md)
or the batch status before using it. Pass the entire batch from
[`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md),
[`ghe_download()`](https://shanlong-who.github.io/DSIR/reference/ghe_download.md)
or
[`sdg_download()`](https://shanlong-who.github.io/DSIR/reference/sdg_download.md)
so that pending and failed items can be detected. The combined table
alone has no record of omitted indicators.

`snapshot()` deliberately does **not** invent file names, manage a cache
directory, or hash arguments: you choose the path, so a project can use
a fixed name (`data/indicators.rds`) or a dated one, and the file is
plain [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) output readable
without DSIR.

To force a re-fetch, pass `refresh = TRUE` (or delete the file).

## See also

[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md),
[`sdg_data()`](https://shanlong-who.github.io/DSIR/reference/sdg_data.md),
[`bind_indicators()`](https://shanlong-who.github.io/DSIR/reference/bind_indicators.md)
— the typical producers of snapshotted objects.

## Examples

``` r
path <- tempfile(fileext = ".rds")

# First call evaluates the expression and writes the snapshot
x <- snapshot(gho_catalog[gho_catalog$IndicatorCode == "MCV2", ], path)

# Second call reads the snapshot; the expression is not evaluated
y <- snapshot(stop("not evaluated"), path)
identical(x, y)

# Force a refresh
z <- snapshot(gho_catalog[gho_catalog$IndicatorCode == "MCV2", ],
              path, refresh = TRUE)
unique(z$IndicatorCode)

unlink(path)
```
