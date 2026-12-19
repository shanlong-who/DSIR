## DSIR 1.0.0

This updates DSIR 0.15.0 on CRAN. It adds local caching, resumable GHO
downloads, source citations and access to selected WHO and WHO/UNICEF
releases. Automatic GHO selection now prefers the legacy service for
unstratified country queries for six indicators. Users can select a
specific backend to reproduce an earlier choice.

## Local checks

Both checks used the same source archive on Windows 11 x64 with R 4.6.2.

* `R CMD check --as-cran --run-donttest` completed with 0 errors,
  0 warnings and 0 notes. This included incoming checks, rebuilding
  all six vignettes and checking the PDF and HTML manuals.
* `R CMD check --no-manual` completed with 0 errors, 0 warnings and 0 notes.

## Network tests and examples

The offline checkout suite passed 4,007 assertions with no unmocked HTTP
requests. The 32 live tests require explicit opt-in and skip on CRAN.
With live tests enabled locally, all 4,117 assertions passed with no
warnings or skips.

Examples that contact public services run interactively or when
`DSIR_RUN_LIVE_TESTS=true`. All 20 such help topics were run separately
against the installed candidate with no warnings or errors.

## Reverse dependencies

Local checks of the CRAN versions of cataScience (3.0.0) and exmort
(0.1.2) both returned OK with DSIR 1.0.0 installed.
