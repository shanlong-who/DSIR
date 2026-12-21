## DSIR 1.0.0

This updates DSIR 0.15.0, published on 23 November 2026. We are submitting
slightly early because two WHO services returned different revisions of
the same indicators. For six indicators, automatic selection now prefers
the service that matched the official estimates in our comparison of
unstratified country data. Users can still select the service explicitly.

The update also detects incomplete downloads and lets users retrieve
specific releases of tuberculosis and immunization estimates. We plan
to space routine updates further apart.

## Checks

We ran R CMD check --as-cran --run-donttest on the same source archive
with R-devel (r91109) on Ubuntu and R 4.6.2 on Ubuntu, macOS (Apple
Silicon) and Windows. All four checks returned 0 errors, 0 warnings
and 0 notes.

The 32 live tests are opt-in and skip on CRAN. With those tests enabled,
the full checkout suite passed 4,117 assertions with no warnings or skips.

## Reverse dependencies

Both CRAN packages that suggest DSIR, cataScience 3.0.0 and exmort
0.1.2, passed R CMD check --no-manual with DSIR 1.0.0 installed on
Windows.
