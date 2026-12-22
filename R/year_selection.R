# Match legacy positional arguments against the original signature. The
# ellipsis keeps year named-only and prevents shifting later arguments.
.dsi_legacy_year_call <- function(fun, call, env) {
  args <- formals(fun)
  original <- setdiff(names(args), c("...", "year"))
  legacy <- fun
  formals(legacy) <- args[c(original, "...", "year")]
  matched <- match.call(legacy, call, expand.dots = FALSE, envir = env)
  if (length(matched[["..."]])) cli::cli_abort("Unused arguments. Check the argument names.")
  matched[[1L]] <- fun
  eval(matched, envir = env)
}

# Keep the existing interval representation for equivalent requests, including
# single years. Only non-contiguous selections need a new query field.
.dsi_year_selection <- function(year, year_from, year_to) {
  if (is.null(year)) {
    return(list(year_from = year_from, year_to = year_to, year = NULL))
  }
  if (!is.null(year_from) || !is.null(year_to)) {
    cli::cli_abort("Supply either {.arg year} or {.arg year_from}/{.arg year_to}, not both.")
  }
  if (!is.null(dim(year))) cli::cli_abort("{.arg year} must be a vector of integer years.")
  years <- sort(unique(.who_year(year, "year")))
  if (all(diff(as.double(years)) == 1)) {
    return(list(year_from = years[1L], year_to = years[length(years)], year = NULL))
  }
  list(year_from = NULL, year_to = NULL, year = years)
}

# Preserve the names, order and NULL bounds used by pre-1.1.2 checkpoints.
.gho_year_args <- function(args, year) {
  if (is.null(year)) return(args)
  selection <- .dsi_year_selection(year, args$year_from, args$year_to)
  args[c("year_from", "year_to")] <- selection[c("year_from", "year_to")]
  if (!is.null(selection$year)) args$year <- selection$year
  args
}
