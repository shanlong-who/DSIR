# Download WHO Global Health Estimates in R

For mortality estimates, start with **Discover GHE selections** below.
Choose the cause and population, then check availability before
comparing deaths and rates. The opening sections explain how provider
selection works for related GHO indicators.

## Choose a GHO provider

Use `backend = "xmart"` or `backend = "legacy"` for a reproducible
choice of service. Both can revise historical estimates. A later xMart
system commit or legacy timestamp cannot tell you which edition you
received. GHE always uses xMart. Network examples below are shown
without running during vignette builds.

For annual country estimates, the default `backend = "auto"` selects
legacy for the six indicators below. Use `spatial_type = "country"` or
supply ISO3 country codes. All supplied areas must belong to
`who_countries` and there must be no dimension filters. This rule for
the public service reflects comparisons on 19 December 2026. A selection
message describes the evidence. It does not establish that a later
download matches a release. Inspect `dsir_metadata(x)$query` for
`actual_backend`, `policy_id` and the reason for a legacy preference
(`policy_reason`).

| Indicator | GHO code | Reference used for selection |
|----|----|----|
| TB incidence | `MDG_0000000020` | WHO Global tuberculosis report 2026 |
| Second measles dose, third DTP dose | `MCV2`, `WHS4_100` | WHO/UNICEF WUENIC 2025 revision |
| Infant, under-five and neonatal mortality | `MDG_0000000001`, `MDG_0000000007`, `WHOSIS_000003` | UN IGME via UNICEF SDMX |

Other automatic queries start with xMart. A switch to legacy requires a
verified absence from the directory or a zero count for the whole
indicator and compatible filters. A failed request, empty filtered
result or partial coverage never triggers a switch. DSIR never fills
gaps from another provider.

An unfiltered country request can still return multiple rows per year.
Use `keep_dimensions = TRUE` to inspect sex, age and other breakdowns
before selecting totals. On xMart tables with `DIM_PUBLISH_STATE_CODE`,
DSIR accepts only `PUBLISHED` rows. This field cannot identify the
edition either. Inspect `dsir_metadata(x)$result` to distinguish
retrieval failure from a successful empty selection, even after
filtering a downloaded table.

If DSIR warns that omitted dimensions distinguish otherwise identical
keys, repeat the cleaning step on the original observations with
`keep_dimensions = TRUE`. When a year alone cannot describe the period,
use `keep_metadata = TRUE` to inspect `time_detail` before comparing
years.

Check area coverage even after a successful request. On 19 December
2026, the published xMart series for `NCDMORT3070` had no observations
for `COK`, `MHL`, `NIU`, `NRU`, `PLW` or `TUV`, even with no geography
filter. Keep these gaps visible when comparing countries. A missing
estimate does not imply zero mortality.

## Discover GHO codes and preserve named dimensions

``` r

library(DSIR)

gho_indicators('mortality', backend = 'xmart')
gho_dimensions('NCDMORT3070', 'DIM_SEX', backend = 'xmart')
ncd <- gho_data('NCDMORT3070', area = 'PHL', year_from = 2020,
                year_to = 2021, dimensions = list(DIM_SEX = 'TOTAL'),
                backend = 'xmart', clean = FALSE)
gho_clean(ncd, keep_dimensions = TRUE, keep_metadata = TRUE)
```

The public directory identifies a published route and indicator
identifier. Wide tables store named dimensions and numeric measure
families; long tables store explicit dimension type/member pairs. DSIR
maps both into its familiar raw columns.
[`gho_clean()`](https://shanlong-who.github.io/DSIR/reference/gho_clean.md)
keeps 15 columns by default. Optional named fields preserve category
meaning; optional metadata preserves units and a row-level `provider`
column. Raw GHO observations record `Provider` and a `who_provenance`
attribute. Missing labels are resolved with the recorded backend, even
if the session option has changed. Unknown imported origins remain `NA`.
Positions can differ from legacy `Dim1`-`Dim3`. Prefer named filters.

The xMart directory and old catalog cover different codes and
publication vintages. An unknown code warns; it is never replaced by a
similar code. GHO query functions, including update timestamps, accept
`backend`. An explicit argument overrides `DSIR.who_backend` without
changing that option; an unset option uses auto. Keyword discovery in
auto mode searches xMart only. Use `gho_indicators(backend = 'legacy')`
to inspect legacy-only codes and access the dated bundled legacy catalog
when its online request fails. Use the same backend for code discovery,
dimensions, counts, coverage and data.

Use `gho_indicators("SDGSUICIDE", backend = "both")` to search both
directories. Shared codes appear once per provider, xMart first. Use the
selected row’s backend to download data.

Automatic fallback warns and records `requested_backend`, actual
`backend` and `fallback_reason` in the result’s `who_provenance`
attribute, including scalar counts and availability results. It
preserves known WHO ISO3/region codes and year filters, but does not
translate named or positional dimensions or M49/native area codes. Such
filters block fallback rather than being dropped. Dimension discovery
only permits fallback for `SpatialDim`, `SpatialDimType`, `TimeDim` and
`TimeDimType`. Pin a provider when using its specific conventions.
Missing timestamps do not cause a switch. Selection is checked anew on
each call.

``` r

financial <- gho_data('FINANCIALHARDSHIP_PROPORTIONOFPOP', area = 'PHL',
                       backend = 'legacy', clean = FALSE)
gho_clean(financial, keep_dimensions = TRUE, keep_metadata = TRUE)

# Optional session default; explicit arguments still take precedence.
options(DSIR.who_backend = 'xmart')
gho_indicators('mortality', backend = 'legacy')
```

Successful empty observation selections give an informational message.
[`gho_has_data()`](https://shanlong-who.github.io/DSIR/reference/gho_has_data.md)
returns `FALSE` and
[`gho_count()`](https://shanlong-who.github.io/DSIR/reference/gho_count.md)
returns `0L` in that case. Requests or parsing failures warn and return
empty tables or `NA`. An unknown xMart directory code warns. Legacy HTTP
404 responses trigger a small directory check before an indicator is
reported absent. A failed directory check cannot establish absence.
Request and parsing failures never trigger automatic fallback.

## Discover GHE selections

``` r

library(DSIR)

ghe_dimensions('year')
ghe_dimensions('area')
ghe_dimensions('sex')
ghe_dimensions('age')
ghe_dimensions('measure')
ghe_causes('diabetes')
ghe_causes('stroke')
```

Official year and sex references are small. Geography uses all-cause,
all-age, both-sex observations in the latest year. Age and cause lists
use a small slice for the first available WHO Member State in ISO3
order. This avoids expensive whole-database grouping. These are
discovery lists;
[`ghe_coverage()`](https://shanlong-who.github.io/DSIR/reference/ghe_coverage.md)
verifies the actual selection. Some observed age codes have no label in
the published age reference; their labels remain missing.

Cause `level`, `cause_group`, `rankable` and `single_cause` come from
the provider. It publishes no parent-code field; group codes are not
parents. Do not sum a hierarchy total together with its descendants.

## Download selected measures

``` r

phl_deaths <- ghe_data('PHL', year = 2023, age = 'TOTAL', sex = 'TOTAL',
                       cause = 0, measure = 'deaths')
phl_rates <- ghe_data('PHL', year = 2023, age = 'Y40T44',
                      sex = c('FEMALE', 'MALE'), cause = 0,
                      measure = 'death_rate')
ghe_coverage('PHL', age = 'TOTAL', sex = 'TOTAL', cause = 0)
ghe_clean(phl_rates, keep_dimensions = TRUE)
```

Counts are deaths or years, rates are per 100,000, and shares are
percentages. Counts retain published uncertainty bounds. The API
supplies no rate/share bounds: missing bounds are not filled by
calculation. `TOTAL` age rates are crude; a selected five-year group
gives an age-specific rate. Age aggregates can overlap: do not add every
returned age group to obtain a total.

`measure = NULL` returns all supported measures as separate rows. The
source-row count therefore differs from the length of the long result.
Coverage counts source observations. All-null filters are rejected; more
than one million source rows require narrower filters or an explicit
`DSIR.who_max_rows` setting. Large filters use a text-body POST
internally.

## Reproducible pulls and revised estimates

``` r

phl <- snapshot(
  ghe_data('PHL', year = 2023, age = 'TOTAL', sex = 'TOTAL', cause = 0,
            measure = 'deaths'),
  'data/phl_ghe_2023.rds'
)
attr(phl, 'who_provenance')
```

Reference caches expire after ten minutes and remain in memory.
[`snapshot()`](https://shanlong-who.github.io/DSIR/reference/snapshot.md)
writes only to the path you choose. GHE releases can revise earlier
years; the 2023 estimates published by WHO in 2026 are not automatically
comparable with the older 2021 release. DSIR uses `DEX_CMS/GHE_FULL`,
not the older `GHE_FULL_FOCUS` or `GHE_FULL_DD` views.

## WHO 2026 standard population

Beginning with DSIR 0.11.0, `who_std_pop` uses the WHO 2026 Standard
Population. The official table has 18 groups through `85+`. Its rounded
percentages sum to 100.02, so DSIR normalizes them to 100. `std_million`
is a proportional numeric count scaled to one million, derived without
integer rounding.

``` r

who_std_pop
#> # A tibble: 18 × 4
#>    age_group age_start weight std_million
#>    <chr>         <int>  <dbl>       <dbl>
#>  1 0-4               0   7.21      72086.
#>  2 5-9               5   7.13      71286.
#>  3 10-14            10   7.11      71086.
#>  4 15-19            15   7.12      71186.
#>  5 20-24            20   7.15      71486.
#>  6 25-29            25   7.08      70786.
#>  7 30-34            30   6.89      68886.
#>  8 35-39            35   6.66      66587.
#>  9 40-44            40   6.35      63487.
#> 10 45-49            45   6.04      60388.
#> 11 50-54            50   5.75      57489.
#> 12 55-59            55   5.41      54089.
#> 13 60-64            60   4.97      49690.
#> 14 65-69            65   4.43      44291.
#> 15 70-74            70   3.77      37692.
#> 16 75-79            75   2.98      29794.
#> 17 80-84            80   2.08      20796.
#> 18 85+              85   1.89      18896.
count <- seq_len(nrow(who_std_pop))
population <- rep(10000, nrow(who_std_pop))
age_standardize(count, population, who_std_pop$weight)
#> [1] 79.68206
```

The former object is replaced. Aggregate observed ages to the published
groups before using its weights; no finer split of `0-4` or `85+` is
supplied. Source: [WHO/HSA/DDA/GHE/2026.4, Table 1, page
6](https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/ghe2023_who_standard_population.pdf).

## Check GHO data against an official release

Use `check_freshness = TRUE` when downloading country-level TB incidence
(`"MDG_0000000020"`). DSIR compares the countries, years, estimates and
uncertainty bounds with the [official WHO tuberculosis
estimates](https://www.who.int/teams/global-tuberculosis-programme/data).
It checks the historical years you requested as well as the most recent
year.

``` r

tb <- gho_data("MDG_0000000020", spatial_type = "country",
               area = c("CHN", "MNG", "PHL"), year_from = 2023,
               year_to = 2025, backend = "legacy", check_freshness = TRUE)
check <- dsir_metadata(tb)$freshness
check$status
check$missing
check$changed
```

`verified` means the selected rows match the reference. `mismatch` means
some country-years are missing or extra, or the values differ.
`unverified` means DSIR could not finish the check or the request is
outside the supported scope. The check reports what it found and returns
the data from the selected backend.

For childhood vaccination, compare annual national percentages with the
WHO/UNICEF estimates of national immunization coverage (WUENIC). DSIR
matches GHO `MCV2` to `IM_MCV2` at the nationally recommended age and
GHO `WHS4_100` to `IM_DTP3` at age 12 to 23 months. Use the [WHO/UNICEF
method notes](https://www.who.int/publications/m/item/WUENIC_notes) to
interpret the estimates. These series differ from administrative counts.

``` r

vaccines <- gho_download(
  c("MCV2", "WHS4_100"), area = c("PHL", "LAO", "VNM"),
  year_from = 2022, year_to = 2024, backend = "xmart",
  check_freshness = TRUE
)
vaccines$status
vaccines$metadata[["MCV2"]]$freshness
```

This experimental check applies to unstratified annual country series. A
missing estimate is never a zero. Review the reference edition, the date
of the check and any differences before reporting. When working offline,
see [cache and checkpoint
guidance](https://shanlong-who.github.io/DSIR/articles/data-snapshots.html#offline-gho).

## Read an official release directly

Use the experimental `backend = "release"` in
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
or
[`gho_download()`](https://shanlong-who.github.io/DSIR/reference/gho_download.md)
when you need the programme’s estimates. Automatic selection never uses
it. Only annual country estimates without dimension filters are
supported. Choose one programme per batch. Indicator search and
dimension discovery still use the GHO directories. Omit
`check_freshness = TRUE` here. That option compares GHO downloads with a
reference and cannot be combined with a direct release request.

``` r

tb <- gho_data("MDG_0000000020", area = "PHL", year_from = 2023,
               year_to = 2025, backend = "release", release = "gtb-2026")
dsir_metadata(tb)$result
dsir_metadata(tb)$release

vaccines <- gho_download(
  c("MCV2", "WHS4_100"), area = c("PHL", "LAO", "VNM"),
  year_from = 2022, year_to = 2024, backend = "release",
  release = "wuenic-2025"
)
vaccines$status
vaccines$metadata[["MCV2"]]$release
```

The edition year and observation year serve different purposes. For
fixed editions, DSIR checks the source file against a recorded SHA-256
digest. The UNICEF SDMX endpoint may change when a new revision is
published. If DSIR cannot retrieve the expected file, it reports a
failure without substituting another edition or a GHO service. Use
`"gtb-latest"` or `"wuenic-latest"` only when you want the publisher’s
current series. Save the release metadata and observations together. Use
a fixed edition for a batch with `checkpoint`. An offline cache can
replay a previous download but cannot detect a new publication.
