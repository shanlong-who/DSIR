# Exercise the installed namespace without library(DSIR) or testthat helpers.
stopifnot(!"package:DSIR" %in% search())
stopifnot(identical(DSIR::iso3_to_m49("PHL"), "608"),
          identical(DSIR::m49_to_iso3("608"), "PHL"),
          identical(DSIR::iso3_to_region("PHL"), "WPR"))

cache <- tempfile("offline-")
body <- paste0('{"@odata.count":1,"value":[{"Id":1,"IndicatorCode":"MCV2",',
  '"SpatialDim":"PHL","SpatialDimType":"COUNTRY","TimeDim":2024,',
  '"TimeDimType":"YEAR","Value":"0","NumericValue":0}]}')
requests <- 0L
mock <- function(req) {
  requests <<- requests + 1L
  httr2::response(status_code = 200L, headers = list("content-type" = "application/json"),
                  body = charToRaw(body))
}
httr2::with_mocked_responses(mock, {
  original <- DSIR::gho_data("MCV2", backend = "legacy", area = "PHL", cache_dir = cache,
                             cache = "prefer", clean = FALSE)
  replay <- DSIR::gho_data("MCV2", backend = "legacy", area = "PHL", cache_dir = cache,
                           cache = "only")
})
stopifnot(requests == 1L, nrow(replay) == 1L, ncol(replay) == 15L,
          identical(replay$iso3, "PHL"), !is.na(replay$location_name),
          !is.na(replay$indicator), DSIR::dsir_metadata(replay)$delivery$mode == "offline",
          identical(DSIR::dsir_citation(replay, "table")$retrieved_at,
                    DSIR::dsir_metadata(original)$sources$retrieved_at),
          !"package:DSIR" %in% search())
