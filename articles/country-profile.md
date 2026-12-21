# Creating a country health profile with DSIR and Quarto

## Explore a report

[Open the four
examples](https://shanlong-who.github.io/dsir-country-profile/) and
choose the Philippines. Compare **Latest available** with **Common
year**. The first view shows each indicator’s most recent estimate. The
second aligns the five rows to 2024. Only the overview table changes.

Each English report covers two vaccine doses, under-five and neonatal
mortality, and tuberculosis incidence. No software is needed to view the
HTML.

The four examples use two sources. Keep the [source credits and reuse
terms](https://shanlong-who.github.io/dsir-country-profile/data.html)
with any extracts you share.

- **Vaccination and child mortality** come from the UNICEF Data
  Warehouse. The series use WHO/UNICEF immunization estimates (WUENIC)
  and UN IGME mortality estimates under [CC BY 3.0
  IGO](https://creativecommons.org/licenses/by/3.0/igo/).
- **TB incidence** comes from the World Bank’s World Development
  Indicators (WDI), based on the WHO Global Tuberculosis Report. WDI
  provides point estimates only. See [CC BY
  4.0](https://creativecommons.org/licenses/by/4.0/) and the [World Bank
  dataset
  terms](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets).

## Prepare your project

[Download the Quarto
template](https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip),
extract the ZIP and open `dsir-country-profile.Rproj` in RStudio.
Install R and Quarto first. While connected, run this once in the R
console.

``` r

install.packages(c("rmarkdown", "knitr", "quarto", "htmltools", "yaml",
                   "digest", "base64enc"))
```

## Render offline

Open `country-profile.qmd` and click **Render**. The default Philippines
report uses the included data and needs no DSIR installation. Open
`outputs/country-profile.html`. The next render replaces this file.

## Change the country and years

Replace the parameters at the top of the document and render again. The
included snapshots cover PHL, LAO, VNM and PRK from 2015 to 2025.

``` yaml
params:
  iso3: "LAO"
  data_mode: "offline"
  year_from: 2019
  year_to: 2024
```

For a separately named file, run this command in the RStudio Terminal at
the project root.

``` sh
Rscript render.R LAO offline 2019 2024
```

## Retrieve another country

For live queries, run `install.packages("DSIR")` in the R console to
install or update DSIR from CRAN. This example uses DSIR 1.0.0. Choose a
country code from `DSIR::who_countries$iso3`. With internet access, try
Thailand in the Terminal.

``` sh
Rscript render.R THA live 2019 2024
```

Live mode queries WHO GHO through
[`gho_data()`](https://shanlong-who.github.io/DSIR/reference/gho_data.md)
with `backend = "legacy"` and saves reports in `outputs/live/`.
Estimates can differ from the bundled examples. Compare source
definitions, dates and population groups before interpreting
differences. A failed request stops the render. Check the date of any
existing file.

## Read the gaps

In the full 2015–2025 Lao PDR example, second-dose measles vaccination
coverage (MCV2) is missing in 2015 and 2016. The source records 0% in
2017. The trend starts at zero in 2017 and leaves the earlier years
blank.

For PRK, WDI supplies no TB estimate for the selected period, so the
common-year control is disabled. This gap tells us nothing about the
level of incidence. Shading on the mortality charts shows the bounds
supplied by UN IGME.

## Save a reproducible copy

A live render leaves the bundled examples untouched. The first command
below makes a new request and saves a local snapshot. The second renders
from that copy without a network connection.

``` sh
Rscript save-snapshot.R THA 2019 2024
Rscript render.R THA offline 2019 2024
```

Keep the CSV and its SHA-256 file together in `data/local/`. The script
protects existing snapshots against overwriting. Use **Sources & data**
to record the provider, indicator codes, country, period and retrieval
dates. Cite the software separately.

The example licences cover only the data supplied with the template.
Keep local GHO snapshots and reports generated from them out of public
downloads. Check the terms for those data separately before sharing.

## How did you make your report?

[Share your
experience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml)
and tell us whether you rendered a bundled example or used DSIR to
retrieve data. Keep local snapshots and private reports out of the
issue. Sharing is voluntary. Your GitHub issue and username are public.
We ask for separate permission to list a case.
