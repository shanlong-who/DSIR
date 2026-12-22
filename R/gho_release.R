# Fixed requests identify the exact published file. Moving requests record
# the edition and file digest actually observed on each acquisition.
.gho_release_pins <- c(
  "gtb-2026" = "3c54e1a284b518d177814ac704f97b52a82c43ddf5011d515e52b0feacbc127d",
  "wuenic-2025" = "3b019d9b19cc70524d8ecd8c75c880a562ad05453522fdb556be23c2cbf626f1"
)

.gho_release_gtb_2026 <- function() {
  file <- "TB_burden_estimates_countries_2026-08-25.csv"
  url <- paste0("https://raw.githubusercontent.com/GTB-TME/gtbreport2026/main/",
    "gtb_database/estimates/", file)
  .dsi_gho_tb_parse(.dsi_gho_reference_csv(url), "gtbreport2026", file, url)
}

.gho_release_validate <- function(args, backend, release, check) {
  if (backend != "release") {
    if (!is.null(release)) cli::cli_abort('Supply {.arg release} only with {.code backend = "release"}.')
    return(invisible(NULL))
  }
  .who_auto_validate("data", args)
  if (!rlang::is_string(args$indicator)) cli::cli_abort("Supply one indicator code.")
  mapping <- .dsi_gho_reference_map[[args$indicator]]
  if (is.null(mapping)) cli::cli_abort("No programme release is registered for this indicator.")
  programme <- if (mapping$programme == "tb") "gtb" else "wuenic"
  choices <- c(paste0(programme, "-latest"), names(.gho_release_pins))
  choices <- choices[startsWith(choices, paste0(programme, "-"))]
  if (!rlang::is_string(release) || !release %in% choices)
    cli::cli_abort("Choose {.arg release} from {.val {choices}} for this indicator.")
  if (check) cli::cli_abort("A release cannot independently check its own freshness.")
  if (!identical(tolower(args$spatial_type %||% "country"), "country") ||
      any(!args$area %in% c(DSIR::who_areas$iso3, if (programme == "gtb") c("ANT", "SCG"))) ||
      any(lengths(args[c("dim1", "dim2", "dim3", "dimensions")]) > 0L)) {
    cli::cli_abort("Programme releases require unstratified country data and ISO3 codes.")
  }
  invisible(NULL)
}

.gho_release_rows <- function(data, mapping, args) {
  tb <- mapping$programme == "tb"
  if (!tb) data <- data[data$series %in% mapping$series, , drop = FALSE]
  .dsi_gho_freshness_keys(data)
  valid <- function(x) is.numeric(x) && all((is.na(x) & !is.nan(x)) | (is.finite(x) & x >= 0))
  if (!nrow(data) || !all(vapply(data[mapping$measures], valid, logical(1))) ||
      all(is.na(data$estimate)) || any(data$year < 1000 | data$year > 9999))
    stop("Invalid programme estimates or years.", call. = FALSE)
  if (tb) {
    missing <- is.na(data$estimate)
    if (any(is.na(data$low) != missing | is.na(data$high) != missing) ||
        any(data$low > data$estimate | data$estimate > data$high, na.rm = TRUE))
      stop("Invalid TB uncertainty bounds.", call. = FALSE)
    label <- "Incidence of tuberculosis (per 100 000 population)"
  } else {
    if (anyNA(data$estimate) || any(data$estimate > 100))
      stop("Invalid immunization percentages.", call. = FALSE)
    label <- if (mapping$series == "IM_MCV2") "MCV2 immunization coverage" else "DTP3 immunization coverage"
  }
  keep <- data$year >= (args$year_from %||% -Inf) & data$year <= (args$year_to %||% Inf)
  if (!is.null(args[["year"]])) keep <- keep & data$year %in% args[["year"]]
  if (!is.null(args$area)) keep <- keep & data$iso3 %in% args$area
  d <- data[keep, , drop = FALSE]
  tibble::tibble(SpatialDim = d$iso3, SpatialDimType = "COUNTRY",
    TimeDim = as.integer(d$year), TimeDimType = "YEAR", IndicatorCode = args$indicator,
    IndicatorName = label, Provider = "release", NumericValue = as.numeric(d$estimate),
    Value = as.character(d$estimate), Low = if (tb) as.numeric(d$low) else NA_real_,
    High = if (tb) as.numeric(d$high) else NA_real_, MeasureField = mapping$series,
    Unit = if (tb) "per 100 000 population" else "%")
}

.gho_release_fetch <- function(args) {
  mapping <- .dsi_gho_reference_map[[args$indicator]]
  args$requested_backend <- args$actual_backend <- "release"
  programme <- sub("-.*", "", args$release)
  key <- if (args$release == "gtb-2026") args$release else mapping$programme
  result <- tryCatch({
    ref <- .dsi_gho_reference(key)
    year <- sub(".* ([0-9]{4})( revision)?$", "\\1", ref$edition)
    id <- paste0(programme, "-", year)
    if (!grepl("^[0-9]{4}$", year) ||
        (!endsWith(args$release, "-latest") && (!identical(id, args$release) ||
          !identical(ref$sha256, .gho_release_pins[[args$release]]))))
      stop("The official file does not match the requested edition and SHA-256.", call. = FALSE)
    data <- .gho_release_rows(ref$data, mapping, args)
    data$ReleaseId <- rep(id, nrow(data))
    args$release_id <- id
    out <- .dsi_record(data, "gho", "release", ref$url, "observations", args,
      retrieved_at = ref$retrieved_at, complete = TRUE, source_release = id,
      record_count = nrow(ref$data))
    attr(out, "dsir_metadata")$release <- c(list(release_id = id, programme = programme,
      series = mapping$series), ref[setdiff(names(ref), "data")])
    out
  }, error = function(e) {
    .dsi_gho_http_error(e)
    msg <- conditionMessage(e)
    cli::cli_warn(c("Cannot retrieve programme release {.val {args$release}}.", x = "{msg}"),
      class = "dsir_release_warning")
    .dsi_record(tibble::tibble(Provider = character()), "gho", "release", NA_character_,
      "observations", args, status = "failed", complete = FALSE, record_count = NA_real_,
      retrieval_status = "not_retrieved")
  })
  meta <- attr(result, "dsir_metadata")
  attr(result, "who_provenance") <- list(backend = "release", complete = meta$result$complete,
    release_id = meta$query$release_id, source = meta$sources$endpoint)
  if (meta$result$status == "empty") .gho_inform_empty("release")
  result
}
