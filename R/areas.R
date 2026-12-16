#' Active WHO Countries and Areas With Three-Letter Codes
#'
#' A crosswalk for 245 active ADMIN_0 records with three-letter identifiers
#' in the WHO xMart geography directory. For Member States only, use
#' [who_countries]. See `attr(who_areas, "retrieved_at")` for the UTC snapshot.
#' @format A tibble with the following columns:
#' \describe{
#'   \item{iso3, m49_code}{WHO three-letter and three-digit geography codes.
#'     These can include provider-specific identifiers.}
#'   \item{name_short}{Short display name.}
#'   \item{who_region}{Region for members and the ten other WPR areas.
#'     Unverified assignments are missing.}
#'   \item{area_type}{WHO directory status at retrieval.}
#'   \item{is_member, is_pic}{Membership in [who_countries] and [pic_cty].}
#'   \item{valid_from, valid_to}{Dates of validity, missing where the source
#'     gives no history. This snapshot describes current geography only.}
#' }
#' @source \url{https://xmart-api-public.who.int/DATA_/REF_GEO} and
#'   \url{https://www.who.int/westernpacific/about/where-we-work}.
#' @examples
#' subset(who_areas, who_region == "WPR")
#' table(who_areas$area_type)
"who_areas"

.dsi_area_iso <- function(code) {
  code <- trimws(as.character(code))
  code[!grepl("^[0-9]{1,3}$", code)] <- NA_character_
  padded <- sprintf("%03d", as.integer(code))
  DSIR::who_areas$iso3[match(padded, DSIR::who_areas$m49_code)]
}

.dsi_area_m49 <- function(code) {
  DSIR::who_areas$m49_code[match(toupper(code), DSIR::who_areas$iso3)]
}
