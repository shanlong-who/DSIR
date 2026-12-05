# Match the WHO programme's published series, independent of backend timestamps.
.dsi_gho_tb_reference <- function() {
  page <- "https://www.who.int/teams/global-tuberculosis-programme/data"
  html <- .dsi_request(page) %>% httr2::req_headers(Accept = "text/html") %>%
    httr2::req_perform() %>% httr2::resp_body_string()
  # Use the estimates directory linked by WHO and constrain the repository path.
  pattern <- paste0("href=[\"']https://github[.]com/GTB-TME/gtbreport[0-9]{4}",
    "/tree/main/gtb_database/estimates/?[\"']")
  links <- unique(regmatches(html, gregexpr(pattern, html))[[1L]])
  if (length(links) != 1L) stop("Could not identify one WHO TB estimates release.", call. = FALSE)
  repo <- sub(".*/GTB-TME/(gtbreport[0-9]{4})/.*", "\\1", links)
  directory <- "gtb_database/estimates"
  index <- .dsi_request(paste0("https://api.github.com/repos/GTB-TME/", repo, "/contents/", directory)) %>%
    httr2::req_perform() %>% httr2::resp_body_json(simplifyVector = TRUE)
  files <- if (is.data.frame(index)) index$name
  matches <- grep("^TB_burden_estimates_countries_[0-9]{4}-[0-9]{2}-[0-9]{2}[.]csv$", files, value = TRUE)
  if (length(matches) != 1L) stop("Could not identify one official TB country estimates CSV.", call. = FALSE)
  url <- paste0("https://raw.githubusercontent.com/GTB-TME/", repo, "/main/", directory, "/", matches)
  csv <- .dsi_request(url) %>% httr2::req_headers(Accept = "text/csv") %>%
    httr2::req_perform() %>% httr2::resp_body_string()
  table <- utils::read.csv(text = csv, check.names = FALSE, stringsAsFactors = FALSE)
  fields <- c("iso3", "year", "e_inc_100k", "e_inc_100k_lo", "e_inc_100k_hi")
  if (anyDuplicated(names(table)) || !all(fields %in% names(table)) || !nrow(table)) {
    stop("The official TB CSV does not have the expected country estimates schema.", call. = FALSE)
  }
  data <- stats::setNames(table[fields], c("iso3", "year", "estimate", "low", "high"))
  list(edition = paste("WHO Global tuberculosis report", sub("^gtbreport", "", repo)),
    dataset = matches, url = url, data = data)
}

.dsi_gho_freshness_keys <- function(data) {
  if (anyNA(data$iso3) || any(!grepl("^[A-Z]{3}$", data$iso3)) ||
      !is.numeric(data$year) || any(!is.finite(data$year) | data$year != trunc(data$year)) ||
      anyDuplicated(data[c("iso3", "year")])) {
    stop("Country-year identifiers are missing, invalid, or ambiguous.", call. = FALSE)
  }
  paste(data$iso3, data$year)
}

.dsi_gho_freshness_observations <- function(data, indicator) {
  if (!nrow(data)) {
    return(data.frame(iso3 = character(), year = integer(),
      estimate = numeric(), low = numeric(), high = numeric()))
  }
  fields <- c("IndicatorCode", "SpatialDim", "SpatialDimType", "TimeDim", "TimeDimType",
    "NumericValue", "Low", "High")
  dimensions <- grep("^(Dim[123]$|DIM_)", names(data), value = TRUE)
  stratified <- any(vapply(data[dimensions], function(x) any(!is.na(x) & nzchar(x)), logical(1)))
  if (!all(fields %in% names(data)) || stratified ||
      !isTRUE(all(data$IndicatorCode == indicator & data$SpatialDimType == "COUNTRY" &
        data$TimeDimType == "YEAR"))) {
    stop("GHO did not return the expected annual, unstratified country series.", call. = FALSE)
  }
  values <- data[c("NumericValue", "Low", "High")]
  if (!all(vapply(values, function(x) is.numeric(x) || all(is.na(x)), logical(1)))) {
    stop("GHO returned a non-numeric estimate or bound.", call. = FALSE)
  }
  data.frame(iso3 = data$SpatialDim, year = data$TimeDim, estimate = data$NumericValue,
    low = data$Low, high = data$High)
}

.dsi_gho_check_freshness <- function(data) {
  metadata <- attr(data, "dsir_metadata", exact = TRUE)
  query <- metadata$query
  report <- list(status = "unverified", checked_at = .dsi_timestamp(),
    backend = query$actual_backend, indicator = query$indicator, observed_rows = nrow(data))

  report <- tryCatch({
    if (!identical(query$indicator, "MDG_0000000020")) {
      stop("No official release comparison is registered for this indicator.", call. = FALSE)
    }
    country <- if (is.null(query$spatial_type)) length(query$area) > 0L else
      identical(tolower(query$spatial_type), "country")
    if (!country || any(!grepl("^[A-Z]{3}$", query$area)) ||
        any(lengths(query[c("dim1", "dim2", "dim3", "dimensions")]) > 0L)) {
      stop("The check requires annual, unstratified country data and ISO3 area codes.", call. = FALSE)
    }
    if (!isTRUE(metadata$result$complete)) stop("The GHO retrieval is incomplete.", call. = FALSE)
    from <- query$year_from %||% -Inf
    to <- query$year_to %||% Inf
    observed <- .dsi_gho_freshness_observations(data, query$indicator)
    observed.keys <- .dsi_gho_freshness_keys(observed)
    in_scope <- function(x) {
      (is.null(query$area) | x$iso3 %in% query$area) & x$year >= from & x$year <= to
    }
    if (!all(in_scope(observed))) stop("GHO returned rows outside the requested scope.", call. = FALSE)

    reference <- .dsi_gho_tb_reference()
    report$reference <- reference[c("edition", "dataset", "url")]
    expected <- reference$data
    keys <- .dsi_gho_freshness_keys(expected)
    selected <- in_scope(expected)
    expected <- expected[selected, , drop = FALSE]
    keys <- keys[selected]
    if (!nrow(expected) || length(setdiff(query$area, expected$iso3))) {
      stop("The official release does not cover all requested countries in the selected years.", call. = FALSE)
    }
    if (is.finite(from) || is.finite(to)) {
      complete <- vapply(split(expected$year, expected$iso3), function(years) {
        lower <- if (is.finite(from)) as.double(from) else min(years)
        upper <- if (is.finite(to)) as.double(to) else max(years)
        length(years) == upper - lower + 1
      }, logical(1))
      if (!all(complete)) {
        absent <- paste(utils::head(names(complete)[!complete], 6L), collapse = ", ")
        stop("The official release does not cover the full requested year range for ", absent, ".", call. = FALSE)
      }
    }
    measures <- c("estimate", "low", "high")
    if (!all(vapply(expected[measures], function(x) is.numeric(x) && all(is.finite(x)), logical(1))) ||
        any(expected$low > expected$estimate | expected$estimate > expected$high)) {
      stop("Official estimates or bounds are incomplete or invalid in the selected scope.", call. = FALSE)
    }
    matched <- match(keys, observed.keys)
    present <- which(!is.na(matched))
    difference <- lapply(measures, function(field) {
      values <- observed[[field]][matched[present]]
      is.na(values) | values != expected[[field]][present]
    })
    different <- Reduce("|", difference)
    id <- c("iso3", "year")
    report$expected_rows <- nrow(expected)
    report$missing <- tibble::as_tibble(expected[is.na(matched), id])
    report$extra <- tibble::as_tibble(observed[!observed.keys %in% keys, id])
    report$changed <- tibble::as_tibble(expected[present[different], id])
    report$changed[paste0(measures, "_changed")] <- lapply(difference, function(x) x[different])
    report$status <- if (nrow(report$missing) + nrow(report$extra) + nrow(report$changed) == 0L) {
      "verified"
    } else "mismatch"
    report
  }, error = function(e) {
    report$reason <- conditionMessage(e)
    report
  })

  if (report$status == "verified") {
    cli::cli_inform("GHO freshness check: {report$backend} matches {report$reference$edition} for {report$expected_rows} requested country-year rows.")
  } else if (report$status == "mismatch") {
    cli::cli_warn(c("GHO freshness check: {report$backend} differs from {report$reference$edition}.",
      "i" = "{nrow(report$missing)} missing, {nrow(report$extra)} extra, and {nrow(report$changed)} changed country-year rows.",
      "i" = "The selected backend's result was returned. See {.code dsir_metadata(x)$freshness} for details."),
      class = "dsir_gho_freshness_warning")
  } else {
    cli::cli_warn(c("GHO freshness could not be verified.",
      "x" = "{report$reason}", "i" = "The selected backend's result was returned."),
      class = "dsir_gho_freshness_warning")
  }
  metadata$freshness <- report
  attr(data, "dsir_metadata") <- metadata
  data
}
