# Run from the repository root with DSIR installed.
library(DSIR)
library(tibble)

# WHO reference codes include WHO-specific identifiers. Preserve leading zeros.
fields <- c("GEO_CODE_M49", "GEO_NAME_SHORT", "GEO_TYPE", "GEO_ACTIVE",
            "WHO_LEGAL_STATUS", "GEO_CODE_ISO_3")
geo <- DSIR:::.who_odata("DATA_/REF_GEO", select = fields)
stopifnot(isTRUE(dsir_metadata(geo)$result$complete))
active <- geo[geo$GEO_ACTIVE & geo$GEO_TYPE %in% "ADMIN_0" &
              !is.na(geo$GEO_CODE_ISO_3), ]
load("data/who_countries.rda")
index <- match(active$GEO_CODE_ISO_3, who_countries$iso3)
member <- !is.na(index)
region <- who_countries$who_region[index]
# Additional areas listed at https://www.who.int/westernpacific/about/where-we-work
extra <- c("ASM", "PYF", "GUM", "HKG", "MAC", "NCL", "MNP", "PCN", "TKL", "WLF")
region[active$GEO_CODE_ISO_3 %in% extra] <- "WPR"
who_areas <- tibble(
  iso3 = active$GEO_CODE_ISO_3, m49_code = active$GEO_CODE_M49,
  name_short = ifelse(member, who_countries$name_short[index], active$GEO_NAME_SHORT),
  who_region = region, area_type = active$WHO_LEGAL_STATUS,
  is_member = member, is_pic = member & who_countries$is_pic[index],
  valid_from = as.Date(NA_character_), valid_to = as.Date(NA_character_)
)
who_areas <- who_areas[order(who_areas$iso3), ]
stopifnot(!anyNA(who_areas$iso3), !anyDuplicated(who_areas$iso3),
          !anyDuplicated(who_areas$m49_code), all(grepl("^[0-9]{3}$", who_areas$m49_code)),
          setequal(who_countries$iso3, who_areas$iso3[who_areas$is_member]),
          setequal(who_areas$iso3[who_areas$who_region %in% "WPR"], c(wpro_cty, extra)))
attr(who_areas, "retrieved_at") <- dsir_metadata(geo)$sources$retrieved_at[1L]
save(who_areas, file = "data/who_areas.rda", version = 3, compress = "xz")
