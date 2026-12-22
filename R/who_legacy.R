# Legacy GHO adapter. Automatic selection is handled by the shared dispatcher;
# an explicit legacy request always stays on this provider.
.legacy_gho_last_updated <- function(indicator) {
    out <- .dsi_update_result("gho", "legacy", "indicator", indicator, "Date")
    .dsi_update_note(stage = "timestamp", reason = "lookup_failed",
        http_status = NA_integer_, provider_route = paste0("api/", indicator),
        provider_indicator = indicator)
    url <- .gho_build_url(utils::URLencode(indicator, reserved = TRUE),
                          top = 1L, select = "Date")
    url <- paste0(url, "&$filter=Date%20ne%20null&$orderby=Date%20desc")
    resp <- .legacy_gho_request(url, indicator)
    if (is.null(resp)) return(out)
    parsed <- .dsi_update_json(resp, "GHO")
    if (is.null(parsed)) return(out)
    .dsi_update_row(out, parsed$value)
}

.legacy_gho_indicators <- function(search = NULL) {
    url <- .gho_indicators_build_url(search)
    res <- .gho_get(url)
    if (is.null(res)) return(.gho_bundled_catalog(search))
    if (nrow(res) == 0L) {
        return(.dsi_copy_metadata(tibble::tibble(IndicatorCode = character(), IndicatorName = character(), Language = character()), res))
    }
    if (!all(c("IndicatorCode", "IndicatorName", "Language") %in% names(res))) {
        cli::cli_warn("Malformed GHO indicator catalog received.")
        return(.gho_bundled_catalog(search))
    }
    res[, c("IndicatorCode", "IndicatorName", "Language")]
}

.gho_bundled_catalog <- function(search = NULL) {
    snapshot <- readRDS(system.file("extdata", "gho-indicators.rds", package = "DSIR"))
    date <- substr(snapshot$retrieved, 1L, 10L)
    cli::cli_warn(c(
        "Using the bundled legacy GHO indicator catalog collected on {date} (UTC).",
        "i" = "Names and codes may be outdated. This snapshot does not establish current data availability."
    ))
    out <- .who_search(snapshot$catalog, "IndicatorName", search)
    attr(out, "catalog_snapshot") <- snapshot[c("backend", "source", "retrieved")]
    .dsi_record(out, "gho", "legacy", snapshot$source, kind = "indicators",
      query = list(search = search), retrieved_at = snapshot$retrieved,
      record_count = nrow(snapshot$catalog), retrieval_status = "bundled_snapshot")
}

.legacy_gho_data <- function(indicator, spatial_type = NULL, area = NULL, year_from = NULL, year_to = NULL,
    dim1 = NULL, dim2 = NULL, dim3 = NULL, dimensions = NULL, year = NULL) {
    if (!is.null(dimensions)) cli::cli_abort("Named dimensions require the xMart backend.")
    year_from <- .who_year(year_from, 'year_from')
    year_to <- .who_year(year_to, 'year_to')
    if (length(year_from) > 1L || length(year_to) > 1L ||
        (!is.null(year_from) && !is.null(year_to) && year_from > year_to)) {
      cli::cli_abort('Supply an ordered, scalar year range.')
    }
    url <- .gho_build_url(indicator, spatial_type = spatial_type, area = area, year_from = year_from,
        year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, count = TRUE, year = year)
    res <- .gho_get(url, indicator = indicator, observations = TRUE)
    if (!nrow(res)) {
      if (identical(attr(res, 'dsir_metadata')$result$status, 'empty')) .gho_inform_empty('legacy')
      return(res)
    }
    if (is.null(spatial_type) && !is.null(area)) spatial_type <- 'country'
    filters <- list(IndicatorCode = indicator, SpatialDim = area,
      SpatialDimType = if (!is.null(spatial_type)) toupper(spatial_type),
      Dim1 = dim1, Dim2 = dim2, Dim3 = dim3, TimeDim = year)
    if (!.gho_valid_facts(res, 'Id', 'SpatialDim', 'TimeDim', filters, year_from, year_to) ||
        !any(c('Value', 'NumericValue') %in% names(res))) {
      cli::cli_warn('Invalid legacy GHO observation identifiers, filters or measure schema; download discarded.')
      return(.dsi_result(tibble::tibble(), 'gho', 'observations', origin = res, status = 'invalid'))
    }
    res
}

.legacy_gho_has_data <- function(indicator, spatial_type = NULL, area = NULL, year_from = NULL, year_to = NULL,
    dim1 = NULL, dim2 = NULL, dim3 = NULL, dimensions = NULL, year = NULL) {
    if (!is.null(dimensions)) cli::cli_abort("Named dimensions require the xMart backend.")
    url <- .gho_build_url(indicator, spatial_type = spatial_type, area = area, year_from = year_from,
        year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, top = 1, select = "Id", year = year)
    res <- .gho_get(url, indicator = indicator)
    if (is.null(res))
        return(NA)
    if (!nrow(res)) .gho_inform_empty('legacy')
    nrow(res) > 0L
}

.legacy_gho_count <- function(indicator, spatial_type = NULL, area = NULL, year_from = NULL, year_to = NULL,
    dim1 = NULL, dim2 = NULL, dim3 = NULL, dimensions = NULL, year = NULL) {
    if (!is.null(dimensions)) cli::cli_abort("Named dimensions require the xMart backend.")
    url <- .gho_build_url(indicator, spatial_type = spatial_type, area = area, year_from = year_from,
        year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, top = 0, count = TRUE, year = year)
    resp <- .legacy_gho_request(url, indicator)
    if (is.null(resp))
        return(NA_integer_)
    body <- tryCatch(httr2::resp_body_json(resp, simplifyVector = TRUE), error = function(e) {
        msg <- conditionMessage(e)
        cli::cli_warn(c("GHO response could not be parsed as JSON.", i = "URL: {.url {url}}", x = "{msg}"))
        NULL
    })
    if (is.null(body))
        return(NA_integer_)
    cnt <- if (is.list(body)) body[["@odata.count"]] else NULL
    if (is.null(cnt) || !is.numeric(cnt) || length(cnt) != 1L ||
        !is.finite(cnt) || cnt < 0 || cnt != floor(cnt) || cnt > .Machine$integer.max) {
        cli::cli_warn('GHO response lacks a valid integer row count; availability is unknown.')
        return(NA_integer_)
    }
    if (cnt == 0) .gho_inform_empty('legacy')
    as.integer(cnt)
}

.legacy_gho_coverage <- function(indicator, spatial_type = "country", area = NULL, year_from = NULL,
    year_to = NULL, dim1 = NULL, dim2 = NULL, dim3 = NULL, dimensions = NULL, year = NULL) {
    if (!is.null(dimensions)) cli::cli_abort("Named dimensions require the xMart backend.")
    url <- .gho_build_url(indicator, spatial_type = spatial_type, area = area, year_from = year_from,
        year_to = year_to, dim1 = dim1, dim2 = dim2, dim3 = dim3, select = c("SpatialDim", "TimeDim"),
        year = year)
    res <- .gho_get(url, indicator = indicator, record_failure = TRUE)
    if (!is.null(year) && nrow(res) && (!.gho_valid_codes(res$TimeDim, nrow(res)) ||
                                       !all(res$TimeDim %in% year))) {
      cli::cli_warn('Invalid legacy GHO coverage years. Coverage download discarded.')
      res <- .dsi_result(tibble::tibble(), 'gho', 'coverage', origin = res, status = 'invalid')
    }
    if (identical(attr(res, 'dsir_metadata')$result$status, 'empty')) .gho_inform_empty('legacy')
    .dsi_coverage(res, 'gho', 'legacy', list(), 'SpatialDim', 'TimeDim')
}

.legacy_gho_dimensions <- function(indicator, dimension = "SpatialDimType") {
    stopifnot(is.character(indicator), length(indicator) == 1L, nzchar(indicator))
    stopifnot(is.character(dimension), length(dimension) == 1L, nzchar(dimension))
    url <- .gho_build_url(indicator, select = dimension)
    res <- .gho_get(url, indicator = indicator)
    if (is.null(res) || !dimension %in% names(res)) {
        return(.dsi_result(character(), 'gho', 'dimensions', origin = res,
          backend = 'legacy', endpoint = sub('[?].*$', '', url),
          status = if (!is.null(res) && nrow(res)) 'invalid' else NULL))
    }
    vals <- unique(res[[dimension]])
    .dsi_copy_metadata(sort(vals[!is.na(vals)]), res)
}


#' @noRd
.gho_indicators_build_url <- function(search = NULL) {
  base_url <- "https://ghoapi.azureedge.net/api/Indicator"
  if (is.null(search)) return(base_url)

  stopifnot(
    is.character(search),
    length(search) >= 1L,
    !anyNA(search),
    all(nzchar(search))
  )

  terms <- if (length(search) == 1L) {
    strsplit(search, "\\s+")[[1]]
  } else {
    search
  }
  terms <- terms[nzchar(terms)]
  stopifnot(length(terms) >= 1L)

  terms_escaped <- gsub("'", "''", tolower(terms), fixed = TRUE)
  clauses <- paste0("contains(tolower(IndicatorName),'", terms_escaped, "')")
  filter <- paste(clauses, collapse = " and ")
  paste0(base_url, "?$filter=", utils::URLencode(filter, reserved = TRUE))
}

#' @noRd
.gho_build_url <- function(indicator, spatial_type = NULL, area = NULL,
                           year_from = NULL, year_to = NULL,
                           dim1 = NULL, dim2 = NULL, dim3 = NULL,
                           top = NULL, select = NULL, count = FALSE, year = NULL) {
  stopifnot(is.character(indicator), length(indicator) == 1L, nzchar(indicator))
  base_url <- paste0("https://ghoapi.azureedge.net/api/", indicator)

  filters <- character(0)

  if (!is.null(area) && is.null(spatial_type)) {
    cli::cli_inform(c(
      "Assuming {.arg spatial_type} = {.val country} since {.arg area} was given.",
      "i" = "Pass {.arg spatial_type} explicitly to silence this message."
    ))
    spatial_type <- "country"
  }

  if (!is.null(spatial_type)) {
    spatial_type <- tolower(spatial_type)
    st <- switch(spatial_type,
                 country = "COUNTRY",
                 region  = "REGION",
                 global  = "GLOBAL",
                 cli::cli_abort("Unknown {.arg spatial_type}: {.val {spatial_type}}. Use \"country\", \"region\", or \"global\".")
    )
    filters <- c(filters, paste0("SpatialDimType eq '", st, "'"))
  }

  if (!is.null(area)) {
    stopifnot(
      is.character(area),
      length(area) >= 1L,
      !anyNA(area),
      all(nzchar(area))
    )
    area_filter <- paste0(
      "SpatialDim in ('",
      paste(area, collapse = "','"),
      "')"
    )
    filters <- c(filters, area_filter)
  }

  if (!is.null(year_from)) {
    filters <- c(filters, paste0("TimeDim ge ", year_from))
  }
  if (!is.null(year_to)) {
    filters <- c(filters, paste0("TimeDim le ", year_to))
  }
  if (!is.null(year)) {
    filters <- c(filters, .who_in("TimeDim", .who_year(year, "year"), numeric = TRUE))
  }

  dim_args <- list(Dim1 = dim1, Dim2 = dim2, Dim3 = dim3)
  for (col in names(dim_args)) {
    values <- dim_args[[col]]
    if (is.null(values)) next
    stopifnot(
      is.character(values),
      length(values) >= 1L,
      !anyNA(values),
      all(nzchar(values))
    )
    # Escape single quotes for the OData string literal, as
    # .gho_indicators_build_url() does for search terms.
    escaped <- gsub("'", "''", values, fixed = TRUE)
    filters <- c(filters, paste0(
      col, " in ('", paste(escaped, collapse = "','"), "')"
    ))
  }

  query_parts <- character(0)
  if (length(filters) > 0) {
    filter_str <- paste(filters, collapse = " and ")
    query_parts <- c(query_parts,
                     paste0("$filter=", utils::URLencode(filter_str, reserved = TRUE)))
  }
  if (!is.null(top)) {
    query_parts <- c(query_parts, paste0("$top=", top))
  }
  if (!is.null(select)) {
    query_parts <- c(query_parts, paste0("$select=", paste(select, collapse = ",")))
  }
  if (isTRUE(count)) {
    query_parts <- c(query_parts, "$count=true")
  }

  if (length(query_parts) == 0L) return(base_url)
  paste0(base_url, "?", paste(query_parts, collapse = "&"))
}

#' @noRd
.legacy_gho_request <- function(url, indicator = NULL) {
  cli::cli_inform("Fetching: {.url {url}}")
  resp <- tryCatch(
    httr2::req_perform(.dsi_request(url)),
    error = function(e) {
      .dsi_gho_http_error(e)
      # Only a 404 triggers a small directory probe. A service failure must
      # not be reported as an absent indicator, and does not trigger fallback.
      if (!is.null(indicator) && !is.null(e$resp) &&
          httr2::resp_status(e$resp) == 404L) {
        filter <- paste0("IndicatorCode eq '", gsub("'", "''", indicator, fixed = TRUE), "'")
        catalog_url <- paste0('https://ghoapi.azureedge.net/api/Indicator?$filter=',
          utils::URLencode(filter, reserved = TRUE), '&$top=1&$select=IndicatorCode')
        catalog <- .gho_get(catalog_url)
        if (!is.null(catalog) && !nrow(catalog)) {
          .dsi_update_note(stage = 'directory', reason = 'directory_not_listed')
          cli::cli_warn(c('GHO indicator code is absent from the legacy directory: {.val {indicator}}.',
            'i' = 'This is not a valid empty observation selection. Use {.fn gho_indicators} with {.code backend = "legacy"} to inspect current codes.'))
          return(NULL)
        }
      }
      .dsi_update_request_error(e)
      msg <- conditionMessage(e)
      cli::cli_warn(c('GHO request failed.', 'i' = 'URL: {.url {url}}', 'x' = '{msg}'))
      NULL
    }
  )
  if (!is.null(resp)) {
    .dsi_update_note(http_status = as.integer(httr2::resp_status(resp)))
  }
  resp
}


#' @noRd
.gho_get <- function(url, indicator = NULL, record_failure = FALSE, observations = FALSE) {
  all_data <- list()
  next_url <- url
  visited <- character()
  pages_received <- 0L
  received_rows <- 0L
  expected_rows <- NULL
  failure <- function() {
    if (!record_failure && !observations) return(NULL)
    .dsi_record(tibble::tibble(), 'gho', 'legacy', sub('[?].*$', '', url),
      query = list(url = url, pages_received = pages_received, rows_received = received_rows,
                   expected_rows = expected_rows),
      status = if (pages_received) 'incomplete' else 'failed',
      complete = FALSE, record_count = NA_real_, retrieval_status = 'not_retrieved')
  }

  repeat {
    if (next_url %in% visited || length(visited) >= 10000L) {
      cli::cli_warn('Repeated legacy WHO next link; incomplete download discarded.')
      return(failure())
    }
    visited <- c(visited, next_url)
    resp <- .legacy_gho_request(next_url, indicator)
    if (is.null(resp)) return(failure())

    # Body parse must also fail soft: a truncated response body (premature
    # EOF) would otherwise propagate a jsonlite parse error and break
    # R CMD check examples (CRAN-blocking).
    body <- tryCatch(
      httr2::resp_body_json(resp, simplifyVector = TRUE),
      error = function(e) {
        # Reference the message via a variable: a jsonlite parse error
        # carries literal `{`/`}` from the offending JSON, which cli would
        # otherwise try to interpret as glue expressions and re-error.
        msg <- conditionMessage(e)
        cli::cli_warn(c(
          "GHO response could not be parsed as JSON.",
          "i" = "URL: {.url {next_url}}",
          "x" = "{msg}"
        ))
        NULL
      }
    )
    if (is.null(body)) return(failure())
    if (!is.list(body) || is.null(body$value) ||
        !(is.data.frame(body$value) || identical(body$value, list()))) {
      cli::cli_warn('Malformed GHO response envelope; no observations returned.')
      return(failure())
    }
    # Skip empty `value` chunks. GHO returns `value = []` (an empty list,
    # not an empty data frame) when a filter matches no rows; rbind-ing
    # it would produce a spurious 1x1 result.
    val <- body$value
    if (record_failure && NROW(val) && !all(c('SpatialDim', 'TimeDim') %in% names(val))) {
      cli::cli_warn('Malformed GHO coverage response; required columns are missing.')
      return(failure())
    }
    pages_received <- pages_received + 1L
    received_rows <- received_rows + NROW(val)
    count <- body[['@odata.count']]
    if ((record_failure || observations) && !is.null(count)) {
      if (!is.numeric(count) || length(count) != 1L || !is.finite(count) ||
          count < 0 || count != floor(count) || (!is.null(expected_rows) && expected_rows != count)) {
        cli::cli_warn('Invalid or inconsistent legacy WHO page count; download discarded.')
        return(failure())
      }
      expected_rows <- count
    }
    if (!is.null(expected_rows) && received_rows > expected_rows) {
      cli::cli_warn('Incomplete legacy WHO download; row count differs from the declared total.')
      return(failure())
    }
    if (is.data.frame(val) && nrow(val) > 0L) {
      all_data <- c(all_data, list(val))
    }

    next_url <- body[["@odata.nextLink"]]
    if (is.null(next_url)) break
    if (!is.character(next_url) || length(next_url) != 1L || is.na(next_url) || !nzchar(next_url)) {
      cli::cli_warn('Malformed legacy WHO next link; incomplete download discarded.')
      return(failure())
    }
  }

  if (!is.null(expected_rows) && received_rows != expected_rows) {
    cli::cli_warn('Incomplete legacy WHO download; row count differs from the declared total.')
    return(failure())
  }
  if (length(all_data) == 0L) {
    out <- tibble::tibble()
  } else {
    out <- tryCatch(do.call(rbind, c(all_data, list(make.row.names = FALSE))),
                    error = function(e) NULL)
    if (is.null(out)) {
      cli::cli_warn('Incompatible legacy WHO pages; download discarded.')
      return(failure())
    }
    rownames(out) <- NULL
    out <- tibble::as_tibble(out)
  }
  attr(out, 'who_provenance') <- list(backend = 'legacy',
    base_url = sub('^(https://[^/]+).*', '\\1', url), query_url = url,
    retrieved = format(Sys.time(), tz = 'UTC'), complete = TRUE, rows = nrow(out))
  query <- list(url = url)
  if (observations) {
    query$pages_received <- pages_received
    query$count_verified <- !is.null(expected_rows)
    query$expected_rows <- expected_rows
  }
  .dsi_record(out, 'gho', 'legacy', sub('[?].*$', '', url),
    query = query, retrieved_at = attr(out, 'who_provenance')$retrieved,
    complete = TRUE)
}
