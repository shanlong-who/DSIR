# Cleaning records describe the input at cleaning time, not a hidden copy of it.

.dsi_check_clean_options <- function(clean, keep_dimensions, keep_metadata) {
  .dsi_check_flag(clean, "clean")
  .dsi_check_flag(keep_dimensions, "keep_dimensions")
  .dsi_check_flag(keep_metadata, "keep_metadata")
  if (!clean && (keep_dimensions || keep_metadata)) {
    cli::cli_abort("Retention options require {.code clean = TRUE}. Raw observations already contain the source fields.")
  }
}

# Preserve precision for numeric columns and read factor labels, never their indices.
.dsi_factor_labels <- function(x) {
  if (is.factor(x)) as.character(x) else x
}

.dsi_is_clean_table <- function(x) {
  inherits(x, "dsir_data") || !is.null(attr(x, "dsir_metadata", exact = TRUE)$cleaning) ||
    all(names(.dsi_clean_schema()) %in% names(x))
}

.dsi_reclean <- function(x, source, keep_dimensions, keep_metadata, output) {
  problem <- .dsi_data_problem(x)
  if (!is.null(problem)) cli::cli_abort("{problem}")
  metadata <- attr(x, "dsir_metadata", exact = TRUE)
  record <- metadata$cleaning
  known <- unique(c(x$source, metadata$source))
  if (length(setdiff(known, source)) ||
      (!is.null(record) && !identical(record$function_name, paste0(source, "_clean")))) {
    cli::cli_abort("This cleaned table does not contain only {.val {source}} observations.")
  }
  extras <- setdiff(record$output_columns, names(.dsi_clean_schema()))
  dimensions <- if (source == "ghe") extras else grep("^dim[123]_type$|^dim_", extras, value = TRUE)
  requested <- c(keep_dimensions = keep_dimensions, keep_metadata = keep_metadata)
  for (flag in names(requested)[requested]) {
    needed <- if (flag == "keep_dimensions") dimensions else setdiff(extras, dimensions)
    if (!isTRUE(record$options[[flag]]) || !all(needed %in% names(x))) {
      hint <- if (source == "ghe") {
        "Clean the original raw observations with {.arg {flag}} set to TRUE."
      } else {
        "Set {.arg {flag}} to TRUE in {.fn {paste0(source, '_data')}} or clean the original raw observations."
      }
      cli::cli_abort(c("The requested fields cannot be recovered from this cleaned table.",
        "i" = hint))
    }
  }
  if (output == "dsir_data") return(as_dsir_data(x))
  if (!inherits(x, "dsir_data")) return(x)
  out <- .dsi_data_plain(x)
  # Plain cleaner results keep acquisition and cleaning records.
  kept <- intersect(c("schema_version", .dsi_acquisition_fields), names(metadata))
  plain <- metadata[kept]
  plain$layout <- "cleaning"
  attr(out, "dsir_metadata") <- plain
  if (length(metadata$provenance$retrieval)) attr(out, "who_provenance") <- metadata$provenance$retrieval
  out
}

.dsi_clean_context <- function(df, source) {
  empty <- tibble::new_tibble(list(), nrow = nrow(df))
  aliases <- character()
  if (source == "gho") {
    context <- .gho_append_dimensions(empty, df)
    mapping <- c(unit = "Unit", measure_field = "MeasureField",
                 spatial_type = "SpatialDimType", time_type = "TimeDimType")
    for (nm in names(mapping)) context[[nm]] <- .dsi_pick_chr(df, mapping[[nm]])
    context$provider <- .gho_provider(df)
    # Native xMart dimensions may duplicate a normalized core position.
    # Establish aliases from the recorded type and values, never code spelling.
    for (i in seq_len(3L)) {
      type <- unique(.dsi_pick_chr(df, paste0("Dim", i, "Type")))
      if (length(type) != 1L || is.na(type)) next
      fields <- grep("^DIM_", names(df), value = TRUE)
      fields <- fields[.xmart_dimension_type(fields) == .xmart_dimension_type(type)]
      for (field in fields) {
        value <- .dsi_pick_chr(df, field)
        normalized <- switch(.xmart_dimension_type(type),
          SEX = .xmart_legacy_sex(value, inverse = TRUE),
          AGEGROUP = .xmart_age_code(value, inverse = TRUE), value)
        if (identical(normalized, .dsi_pick_chr(df, paste0("Dim", i)))) {
          aliases[[paste0("dim_", tolower(sub("^DIM_", "", field)))]] <- paste0("dim", i)
        }
      }
    }
  } else if (source == "sdg") {
    context <- .sdg_append_dimensions(empty, df)
    attrs <- .sdg_nested_frame(df, "attributes")
    names(attrs) <- .sdg_field_names(names(attrs), "attr_")
    for (nm in names(attrs)) context[[nm]] <- attrs[[nm]]
    context$base_period <- .dsi_pick_chr(df, "basePeriod")
  } else {
    context <- tibble::tibble(dim_sex = .dsi_pick_chr(df, "sex"),
                             dim_age = .dsi_pick_chr(df, "age"),
                             unit = .dsi_pick_chr(df, "unit"))
    aliases <- c(dim_sex = "dim1", dim_age = "dim2")
  }
  list(data = context, aliases = aliases)
}

# Compare rows in source order, while each omitted field still aligns with out.
.gho_warn_dimension_loss <- function(out, fields, profile) {
  omitted <- profile$column[is.na(profile$retained_as) & profile$distinct > 1L &
    grepl("^dim_|^dim[123]_type$", profile$column)]
  if (!length(omitted)) return(invisible(NULL))

  key <- c("id", "location", "year", "dim1", "dim2", "dim3")
  groups <- vctrs::vec_group_id(out[key])
  if (!anyDuplicated(groups)) return(invisible(NULL))
  first <- match(groups, groups)
  differs <- vapply(fields[omitted], function(x) {
    !all(vctrs::vec_equal(x, x[first], na_equal = TRUE))
  }, logical(1))
  if (any(differs)) {
    lost <- omitted[differs]
    cli::cli_warn(c(
      "GHO rows share the same compact key but differ in omitted dimensions {.field {lost}}.",
      "i" = "Use {.code keep_dimensions = TRUE} on the original data to distinguish these rows before aggregation."
    ), class = "dsir_dimension_loss")
  }
}

.dsi_finish_clean <- function(out, df, source, output, options) {
  context <- .dsi_clean_context(df, source)
  fields <- context$data
  retained <- ifelse(names(fields) %in% names(out), names(fields), NA_character_)
  alias <- context$aliases[match(names(fields), names(context$aliases))]
  retained[is.na(retained) & !is.na(alias)] <- alias[is.na(retained) & !is.na(alias)]
  distinct <- vapply(fields, function(x) length(unique(x)), integer(1))
  profile <- tibble::tibble(
    column = names(fields), role = .dsi_data_roles(names(fields)),
    retained_as = unname(retained), distinct = unname(distinct),
    missing = unname(vapply(fields, function(x) sum(is.na(x) | !nzchar(trimws(x))), integer(1))),
    constant = unname(vapply(fields, function(x) {
      if (length(unique(x)) == 1L) x[[1L]] else NA_character_
    }, character(1)))
  )
  time.field <- switch(source, gho = "TimeDim", sdg = "timePeriodStart", ghe = "year")
  time <- .dsi_pick_chr(df, time.field)
  # A compact integer year must not silently legitimize fractional periods.
  number <- suppressWarnings(as.numeric(time))
  lost <- !is.na(time) & (is.na(number) | !is.finite(number) | number != trunc(number))
  if (source == "gho") {
    .gho_warn_dimension_loss(out, fields, profile)
    detail <- .dsi_pick_chr(df, "TimeDimensionValue")
    numeric.detail <- suppressWarnings(as.numeric(detail))
    known <- !is.na(detail) & nzchar(trimws(detail))
    time.type <- toupper(trimws(fields$time_type))
    nonannual <- !is.na(time.type) & nzchar(time.type) & time.type != "YEAR"
    lost <- lost | (known & (is.na(numeric.detail) | !is.finite(numeric.detail) |
      numeric.detail != trunc(numeric.detail) | is.na(number) | numeric.detail != number)) |
      nonannual
    if (any(lost)) {
      if ("time_detail" %in% names(out)) {
        fallback <- lost & !known
        out$time_detail[fallback] <- time[fallback]
      }
      cli::cli_warn(c(
        "The integer {.field year} cannot represent the full GHO time period in {sum(lost)} row{?s}.",
        "i" = "Inspect {.field TimeDim} and {.field TimeDimensionValue} in the raw data or retain time details with {.code keep_metadata = TRUE}."
      ), class = "dsir_year_precision_loss")
    }
  }
  if (source %in% c("gho", "sdg")) out <- out[order(out$location, out$year), , drop = FALSE]
  out <- .dsi_copy_metadata(out, df)
  metadata <- attr(out, "dsir_metadata", exact = TRUE)
  if (is.null(metadata)) metadata <- list(schema_version = 1L)
  metadata$layout <- "cleaning"
  metadata$cleaning <- list(
    function_name = paste0(source, "_clean"), cleaned_at = .dsi_timestamp(),
    package_version = as.character(utils::packageVersion("DSIR")),
    input_rows = nrow(df), output_rows = nrow(out), input_columns = names(df),
    output_columns = names(out), options = options, fields = profile,
    dimension_values = lapply(fields[startsWith(names(fields), "dim_")],
      function(x) sort(unique(x[!is.na(x) & nzchar(trimws(x))]))),
    aliases = context$aliases, year_precision_lost = sum(lost)
  )
  attr(out, "dsir_metadata") <- metadata
  if (output == "dsir_data") as_dsir_data(out) else out
}
