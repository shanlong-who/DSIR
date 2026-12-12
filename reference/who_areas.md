# Active WHO Countries and Areas With Three-Letter Codes

A crosswalk for 245 active ADMIN_0 records with three-letter identifiers
in the WHO xMart geography directory. For Member States only, use
[who_countries](https://shanlong-who.github.io/DSIR/reference/who_countries.md).
See `attr(who_areas, "retrieved_at")` for the UTC snapshot.

## Usage

``` r
who_areas
```

## Format

A tibble with the following columns:

- iso3, m49_code:

  WHO three-letter and three-digit geography codes. These can include
  provider-specific identifiers.

- name_short:

  Short display name.

- who_region:

  Region for members and the ten other WPR areas. Unverified assignments
  are missing.

- area_type:

  WHO directory status at retrieval.

- is_member, is_pic:

  Membership in
  [who_countries](https://shanlong-who.github.io/DSIR/reference/who_countries.md)
  and
  [pic_cty](https://shanlong-who.github.io/DSIR/reference/pic_cty.md).

- valid_from, valid_to:

  Dates of validity, missing where the source gives no history. This
  snapshot describes current geography only.

## Source

<https://xmart-api-public.who.int/DATA_/REF_GEO> and
<https://www.who.int/westernpacific/about/where-we-work>.

## Examples

``` r
subset(who_areas, who_region == "WPR")
table(who_areas$area_type)
```
