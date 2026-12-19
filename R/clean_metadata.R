#' @noRd
.dsi_check_flag <- function(value, name) {
  if (!isTRUE(value) && !isFALSE(value)) {
    cli::cli_abort("{.arg {name}} must be a single logical value.")
  }
}


#' @noRd
.dsi_pick_chr <- function(df, src) {
  if (!src %in% names(df)) return(rep(NA_character_, nrow(df)))
  as.character(df[[src]])
}


#' Preserve multiple notes or indicator links without concatenating them
#'
#' @noRd
.dsi_pick_list <- function(df, src) {
  if (!src %in% names(df)) return(rep(list(character()), nrow(df)))
  values <- df[[src]]
  # Equal-length JSON arrays may simplify to a matrix. Keep links by row.
  if (is.matrix(values)) {
    return(lapply(seq_len(nrow(values)), function(i) as.character(values[i, ])))
  }
  lapply(values, as.character)
}


#' @noRd
.sdg_append_metadata <- function(out, df) {
  attrs <- .sdg_nested_frame(df, "attributes")
  attr_names <- .sdg_field_names(names(attrs), "attr_")
  for (i in seq_along(attrs)) out[[attr_names[[i]]]] <- attrs[[i]]
  mapping <- c(
    data_source = "source", time_detail = "time_detail",
    time_coverage = "timeCoverage", base_period = "basePeriod",
    value_type = "valueType", geo_info_url = "geoInfoUrl"
  )
  for (nm in names(mapping)) out[[nm]] <- .dsi_pick_chr(df, mapping[[nm]])
  out$footnotes <- .dsi_pick_list(df, "footnotes")
  out$indicator_codes <- .dsi_pick_list(df, "indicator")
  out$goal_codes <- .dsi_pick_list(df, "goal")
  out$target_codes <- .dsi_pick_list(df, "target")
  out
}


#' @noRd
.gho_append_dimensions <- function(out, df) {
  for (i in seq_len(3L)) {
    out[[paste0("dim", i, "_type")]] <- .dsi_pick_chr(df, paste0("Dim", i, "Type"))
  }
  fields <- grep('^DIM_', names(df), value = TRUE)
  for (field in fields) {
    out[[paste0('dim_', tolower(sub('^DIM_', '', field)))]] <- .dsi_pick_chr(df, field)
  }
  out
}


#' @noRd
.gho_provider <- function(df) {
  known <- c('legacy', 'xmart', 'release')
  provider <- .dsi_pick_chr(df, 'Provider')
  if ('Provider' %in% names(df)) {
    provider[!provider %in% known] <- NA_character_
    return(provider)
  }
  provenance <- attr(df, 'who_provenance')
  if (is.list(provenance) && length(provenance$backend) == 1L &&
      is.character(provenance$backend) && provenance$backend %in% known) {
    missing <- is.na(provider)
    provider[missing] <- provenance$backend
  }
  provider
}


#' @noRd
.gho_append_metadata <- function(out, df) {
  # Unknown imported data retain NA: the current option is not its origin.
  out$provider <- .gho_provider(df)
  if ("ReleaseId" %in% names(df)) out$release_id <- .dsi_pick_chr(df, "ReleaseId")
  mapping <- c(
    observation_id = "Id", spatial_type = "SpatialDimType",
    time_type = "TimeDimType", data_source_type = "DataSourceDimType",
    data_source = "DataSourceDim", updated = "Date",
    parent_location = "ParentLocationCode", parent_location_name = "ParentLocation",
    time_detail = "TimeDimensionValue", time_start = "TimeDimensionBegin",
    time_end = "TimeDimensionEnd"
  )
  for (nm in names(mapping)) out[[nm]] <- .dsi_pick_chr(df, mapping[[nm]])
  out$footnotes <- .dsi_pick_list(df, "Comments")
  for (field in intersect(c('Unit', 'MeasureField'), names(df))) {
    out[[if (field == 'Unit') 'unit' else 'measure_field']] <- .dsi_pick_chr(df, field)
  }
  if ('SpatialDimTypeOriginal' %in% names(df)) out$spatial_type_source <- .dsi_pick_chr(df, 'SpatialDimTypeOriginal')
  attr(out, 'who_provenance') <- attr(df, 'who_provenance')
  out
}
