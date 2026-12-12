# Regional requests use the package roster, including non-member areas.
.dsi_map_scope <- function(iso3, region) {
  if (is.null(iso3) == is.null(region)) {
    cli::cli_abort("Supply exactly one of {.arg iso3} and {.arg region}.")
  }
  if (is.null(region)) return(.dsi_map_codes(iso3))
  areas <- DSIR::who_areas
  if (!is.character(region) || length(region) != 1L || !is.null(dim(region)) ||
      is.na(region) || !toupper(trimws(region)) %in% areas$who_region) {
    cli::cli_abort("Use a single WHO {.arg region} code: AFR, AMR, EMR, EUR, SEAR or WPR.")
  }
  .dsi_map_codes(areas$iso3[areas$who_region %in% toupper(trimws(region))])
}

# Only accept an unambiguous arc shorter than half a circle. Work with
# vertex ranges alone: the raw polygon may have a topology error.
.dsi_map_extent <- function(data) {
  if (nrow(data) != 1L || !as.character(sf::st_geometry_type(data)) %in%
      c("POLYGON", "MULTIPOLYGON") || sf::st_is_empty(data)) return(NULL)
  box <- unname(sf::st_bbox(data))
  if (any(!is.finite(box)) || any(abs(box) > c(180, 90, 180, 90))) return(NULL)
  lon <- box[c(1, 3)]
  if (diff(lon) >= 180) lon <- range(sf::st_coordinates(data)[, 1] %% 360)
  if (!isTRUE(diff(lon) < 180)) return(NULL)
  list(id = data$OBJECTID, west = lon[1], width = diff(lon),
    south = box[2], north = box[4])
}

.dsi_map_screen <- function(points, polygons) {
  stopifnot(identical(points$iso3, polygons$iso3))
  points$spatial_check <- "unverified"
  for (i in which(points$status == "available")) {
    box <- polygons$extent[[i]]
    if (is.null(box) || !isTRUE(box$id == points$object_id[i]) ||
        identical(polygons$issue[i], "duplicate_id")) {
      points$issue[i] <- "unverified"
      reason <- if (is.na(polygons$issue[i])) "ambiguous extent or changed identifier" else polygons$issue[i]
      points$message[i] <- paste0("No comparable boundary extent (", reason, "). Check the polygon result.")
      next
    }
    delta <- (points$longitude[i] - box$west) %% 360
    inside <- (delta <= box$width + 1e-8 || delta >= 360 - 1e-8) &&
      points$latitude[i] >= box$south - 1e-8 && points$latitude[i] <= box$north + 1e-8
    if (inside) {
      points$spatial_check[i] <- "within_extent"
    } else {
      points$status[i] <- "review"
      points$issue[i] <- points$spatial_check[i] <- "outside_extent"
      points$message[i] <- "Reported centre outside the boundary extent. Verify before mapping."
    }
  }
  points
}
