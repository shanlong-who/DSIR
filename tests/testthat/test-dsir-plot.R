plot_test_raw <- function() {
  tibble::tibble(IndicatorCode = "EXAMPLE", IndicatorName = "Illustrative indicator",
    SpatialDim = rep(c("PHL", "LAO"), each = 4),
    TimeDim = rep(2020:2023, 2), TimeDimType = "YEAR",
    NumericValue = c(12, 11, 10, 9, 15, 14, 13, 12),
    Low = c(10, 9, 8, 7, 13, 12, 11, 10),
    High = c(14, 13, 12, 11, 17, 16, 15, 14),
    Unit = "percent", Dim1 = "SEX_BTSX", Dim1Type = "SEX", Provider = "legacy")
}

test_that("country trends return customizable ggplots with constant metadata units", {
  raw <- plot_test_raw()
  x <- gho_clean(raw)
  p <- plot(x, type = "trend", country = "PHL", interval = TRUE)
  expect_s3_class(p, "ggplot")
  expect_identical(p$data$iso3, rep("PHL", 4))
  expect_identical(p$labels$y, "percent")
  expect_match(p$labels$caption, "legacy")
  expect_match(p$labels$subtitle, "SEX_BTSX")
  expect_no_warning(ggplot2::ggplot_build(p + ggplot2::labs(title = "Custom title")))
  all <- plot(x, type = "trend")
  expect_identical(all$labels$colour, "iso3")
  expect_equal(length(unique(all$data$.dsir_segment)), 2L)
  expect_equal(nrow(ggplot2::ggplot_build(all)$data[[1]]), 8L)
  expect_s3_class(ggplot2::ggplot_build(ggplot2::ggplot(x,
    ggplot2::aes(x = year, y = value_num)) + ggplot2::geom_point()), "ggplot_built")
})

test_that("comparisons use one common year with no implicit latest selection", {
  x <- gho_clean(plot_test_raw())
  expect_error(plot(x, type = "compare"), "one common year")
  p <- plot(x, type = "compare", year = 2023, interval = TRUE)
  expect_s3_class(p$coordinates, "CoordFlip")
  expect_equal(p$data$value_num, c(12, 9))
  expect_equal(unique(p$data$year), 2023L)
  expect_match(p$labels$subtitle, "2023")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_no_error(plot(x[x$year == 2023, ], type = "compare"))
  expect_error(plot(x, type = "compare", year = c(2022, 2023)), "one common year")
})

test_that("comparison country order is top to bottom and independent of filtering", {
  raw <- plot_test_raw()[c(4, 8, 8, 8), ]
  raw$SpatialDim <- c("PHL", "LAO", "VNM", "CHN")
  x <- gho_clean(raw)
  axis.labels <- function(p) {
    rev(ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$y$get_labels())
  }
  expected <- c("China (CHN)", "Lao PDR (LAO)", "Philippines (PHL)", "Viet Nam (VNM)")
  expect_identical(axis.labels(plot(x)), expected)
  expect_identical(axis.labels(plot(x, country_order = NULL)), expected)
  expect_identical(axis.labels(plot(x, country_order = c("VNM", "PHL"))),
    expected[c(4, 3, 1, 2)])
  expect_identical(axis.labels(plot(x, country = c("PHL", "CHN", "VNM"))),
    expected[c(1, 3, 4)])
  expect_identical(axis.labels(plot(x, country = c("PHL", "CHN", "VNM"),
    country_order = "VNM")), expected[c(4, 1, 3)])

  expect_error(plot(x, country_order = c("VNM", "VNM")), "Duplicate ISO3 codes.*VNM")
  expect_error(plot(x, country_order = "JPN"), "absent from the selected comparison data.*JPN")
  expect_error(plot(x, country = c("LAO", "PHL"), country_order = "VNM"),
    "absent from the selected comparison data.*VNM")
  raw$TimeDim[raw$SpatialDim == "VNM"] <- 2022L
  expect_error(plot(gho_clean(raw), year = 2023L, country_order = "VNM"),
    "absent from the selected comparison data.*VNM")
  expect_error(plot(x, country_order = NA_character_), "non-empty character vector")
  expect_error(plot(x, type = "trend", country_order = "VNM"), "requires a comparison")
})

test_that("custom country order aligns grouped points, intervals and labels in each facet", {
  skip_if_not_installed("ggrepel")
  rows <- expand.grid(country = c("LAO", "PHL", "VNM"), sex = c("SEX_MLE", "SEX_FMLE"),
    age = c("Y0T4", "Y5T9"), stringsAsFactors = FALSE)
  rows <- rows[!(rows$country == "PHL" & rows$age == "Y5T9"), ]
  raw <- plot_test_raw()[rep(4L, nrow(rows)), ]
  raw$SpatialDim <- rows$country
  raw$Dim1 <- rows$sex
  raw$Dim2 <- rows$age
  raw$Dim2Type <- "AGEGROUP"
  raw$NumericValue <- seq_len(nrow(raw)) + 10
  raw$Low <- raw$NumericValue - 2
  raw$High <- raw$NumericValue + 3
  p <- plot(gho_clean(raw), group = "dim1", facet = "dim2", country_order = c("VNM", "LAO"),
    interval = TRUE, repel = TRUE)
  built <- ggplot2::ggplot_build(p)
  for (panel in built$layout$panel_params) {
    expect_identical(rev(panel$y$get_labels()),
      c("Viet Nam (VNM)", "Lao PDR (LAO)", "Philippines (PHL)"))
  }
  points <- built$data[[2L]]
  ranges <- built$data[[1L]][match(points$y, built$data[[1L]]$ymin + 2), ]
  labels <- built$data[[3L]][match(points$y, built$data[[3L]]$label), ]
  area <- rows$country[match(points$y, raw$NumericValue)]
  expect_equal(round(points$x), unname(c(PHL = 1, LAO = 2, VNM = 3)[area]))
  expect_true(all(points$x != round(points$x)))
  expect_equal(ranges$ymax, points$y + 3)
  expect_equal(labels$y, points$y)
  for (field in c("x", "PANEL", "group")) {
    expect_identical(as.vector(ranges[[field]]), as.vector(points[[field]]))
    expect_identical(as.vector(labels[[field]]), as.vector(points[[field]]))
  }
})

test_that("trend axes show whole years for short and long ranges", {
  raw <- plot_test_raw()[1:4, ]
  raw$TimeDim <- 2021:2024
  x <- gho_clean(raw)
  p <- plot(x, type = "trend", year = 2022:2024)
  axis <- ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$x
  expect_equal(axis$get_breaks(), 2022:2024)
  expect_identical(axis$get_labels(), as.character(2022:2024))

  p <- plot(x, type = "trend", year = 2024)
  axis <- ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$x
  expect_identical(axis$get_labels(), "2024")

  raw$TimeDim <- c(1950L, 1970L, 2000L, 2024L)
  p <- plot(gho_clean(raw), type = "trend")
  axis <- ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$x
  breaks <- stats::na.omit(axis$get_breaks())
  expect_gt(length(breaks), 1L)
  expect_lt(length(breaks), 10L)
  expect_true(all(breaks == trunc(breaks)))
})

test_that("repel is an opt-in logical argument", {
  x <- gho_clean(plot_test_raw())
  p <- plot(x, year = 2023)
  plain <- plot(x, year = 2023, repel = FALSE)
  expect_length(p$layers, 1L)
  expect_identical(ggplot2::layer_data(plain), ggplot2::layer_data(p))
  expect_error(plot(x, repel = NA), "repel")
  expect_error(plot(x, repel = "TRUE"), "repel")
})

test_that("repelled values are attached to the plotted points and panels", {
  skip_if_not_installed("ggrepel")
  raw <- plot_test_raw()
  raw$NumericValue[[2L]] <- NA_real_
  x <- gho_clean(raw)
  expect_warning(trend <- plot(x, facet = "iso3", repel = TRUE), "Omitting 1")
  comparison <- plot(x, year = 2023, interval = TRUE, repel = TRUE)

  for (p in list(trend, comparison)) {
    n <- length(p$layers)
    expect_s3_class(p$layers[[n]]$geom, "GeomTextRepel")
    expect_false(p$layers[[n]]$show.legend)
    built <- ggplot2::ggplot_build(p)$data
    values <- built[[n]]
    points <- built[[n - 1L]]
    expect_equal(values$label, points$y)
    expect_equal(values$x, points$x)
    expect_identical(values$PANEL, points$PANEL)
  }
})

test_that("trend endpoint labels use the last finite estimate per series", {
  raw <- plot_test_raw()
  raw$NumericValue[4L] <- NA_real_
  raw$TimeDim[3L] <- 2025L
  x <- gho_clean(raw)
  expect_warning(p <- plot(x, facet = "iso3", label_last = TRUE), "Omitting 1")
  built <- ggplot2::layer_data(p, length(p$layers))
    expect_equal(sort(built$x), c(2023, 2025))
    limits <- ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$y.range
    expect_gt((limits[2L] - max(built$y)) / diff(limits), 0.10)
  expect_equal(sort(as.numeric(built$label)), c(10, 12))
  expect_warning(formatted <- plot(x, facet = "iso3", label_last = TRUE, label_digits = 2), "Omitting 1")
  labels <- ggplot2::layer_data(formatted, length(formatted$layers))
  expect_identical(sort(labels$label), c("10.00", "12.00"))
  expect_equal(labels$y, built$y)
  expect_error(plot(x, label_digits = -1), "label_digits")
  expect_equal(length(unique(built$PANEL)), 2L)
  expect_error(plot(x, year = 2023, label_last = TRUE), "requires a trend")
  skip_if_not_installed("ggrepel")
  expect_warning(p <- plot(x, facet = "iso3", label_last = TRUE, repel = TRUE), "Omitting 1")
  built <- ggplot2::layer_data(p, length(p$layers))
  expect_equal(sum(nzchar(built$label)), 2L)
  expect_equal(nrow(built), sum(is.finite(raw$NumericValue)))
})

test_that("identified strata are mapped and ambiguous choices are reported", {
  raw <- plot_test_raw()
  raw$Dim1 <- rep(c("SEX_MLE", "SEX_FMLE"), each = 4)
  x <- gho_clean(raw)
  expect_message(p <- plot(x, year = 2023), "group.*dim1")
  expect_identical(p$labels$colour, "dim1")
  raw <- rbind(plot_test_raw(), plot_test_raw())
  raw$Dim1 <- rep(c("SEX_MLE", "SEX_FMLE"), each = 8)
  x <- gho_clean(raw)
  expect_error(plot(x, type = "trend"), "Unresolved.*dim1")
  expect_message(p <- plot(x, group = "dim1"), "facet.*iso3")
  expect_equal(length(unique(p$data$.dsir_panel)), 2L)
  expect_message(plot(x, facet = "iso3"), "group.*dim1")
  expect_message(plot(x, group = "iso3"), "facet.*dim1")
  expect_message(plot(x, facet = "dim1"), "group.*iso3")
  p <- plot(x, type = "trend", group = "dim1", facet = "iso3")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(length(unique(p$data$.dsir_segment)), 4L)
  raw$Dim2 <- rep(c("Y0T4", "Y5T9"), each = 8)
  expect_error(plot(gho_clean(raw), type = "trend", group = "dim1", facet = "iso3"), "dim2")
  expect_no_error(plot(gho_clean(raw), type = "trend", country = "PHL", group = "dim1", facet = "dim2"))
})

test_that("automatic trends require repeated years within a comparable stratum", {
  raw <- plot_test_raw()[1:4, ]
  raw$Dim1 <- c("F", "M", "F", "M")
  x <- gho_clean(raw)
  expect_message(p <- plot(x), "group.*dim1")
  expect_equal(length(unique(p$data$.dsir_group)), 2L)
  expect_error(plot(x[1:2, ]), "No series")
  raw$Dim1Type <- NA_character_
  expect_error(plot(gho_clean(raw)), "Unresolved.*dim1")
  expect_s3_class(plot(gho_clean(raw), group = "dim1"), "ggplot")
})

test_that("SDG omitted varying context requires recleaning, not guessed strata", {
  raw <- tibble::tibble(geoAreaCode = c("608", "418"), timePeriodStart = 2023,
    indicator = list("3.4.1", "3.4.1"), series = "EXAMPLE", value = c("10", "20"),
    seriesDescription = "Illustrative SDG series",
    dimensions = data.frame(Sex = c("FEMALE", "MALE"), Age = "ALLAGE"),
    attributes = data.frame(Units = "PERCENT"))
  compact <- sdg_clean(raw)
  expect_error(plot(compact, type = "compare"), "omitted.*dim_sex")
  expect_error(plot(compact, type = "compare", country = "PHL"), "omitted")
  x <- sdg_clean(raw, keep_dimensions = TRUE)
  expect_message(plot(x, type = "compare"), "group.*dim_sex")
  p <- plot(x, type = "compare", group = "dim_sex")
  expect_identical(p$labels$y, "PERCENT")
  expect_match(p$labels$subtitle, "ALLAGE")
  expect_no_warning(ggplot2::ggplot_build(p))
  raw$series <- c("ONE", "TWO")
  expect_error(plot(sdg_clean(raw, keep_dimensions = TRUE), type = "compare", group = "dim_sex"), "series")
})

test_that("GHE and xMart named aliases match their recorded core dimensions", {
  raw <- tibble::tibble(iso3 = "PHL", location_name = "Philippines", year = 2023L,
    sex = c("FEMALE", "MALE"), age = "TOTAL", cause_code = "0", cause_name = "All causes",
    measure = "deaths", value = c(100, 200), low = c(80, 180), high = c(120, 220),
    population = 100000, unit = "deaths", level = 0L, cause_group = "0", rankable = FALSE)
  for (detailed in c(FALSE, TRUE)) {
    x <- ghe_clean(raw, keep_dimensions = detailed)
    p <- plot(x, type = "compare", group = if (detailed) "dim_sex" else "dim1")
    expect_identical(p$labels$y, "deaths")
    expect_no_warning(ggplot2::ggplot_build(p))
  }
  raw <- plot_test_raw()
  raw$Dim1 <- rep(c("SEX_MLE", "SEX_FMLE"), each = 4)
  raw$DIM_SEX <- rep(c("MALE", "FEMALE"), each = 4)
  raw$Provider <- "xmart"
  for (detailed in c(FALSE, TRUE)) {
    x <- gho_clean(raw, keep_dimensions = detailed)
    expect_no_error(plot(x, type = "compare", year = 2023,
      group = if (detailed) "dim_sex" else "dim1"))
  }
})

test_that("SDG measurement bases remain visible without implicit scaling", {
  raw <- tibble::tibble(geoAreaCode = c("608", "418"), timePeriodStart = 2023,
    indicator = "EXAMPLE", series = "EXAMPLE", value = c("10", "20"), basePeriod = "2015",
    attributes = data.frame(Units = "NUMBER", `Unit multiplier` = "6", check.names = FALSE))
  p <- plot(sdg_clean(raw), type = "compare")
  expect_identical(p$labels$y, "NUMBER")
  expect_match(p$labels$subtitle, "attr_unit_multiplier: 6")
  expect_match(p$labels$subtitle, "base_period: 2015")
  expect_equal(sort(p$data$value_num), c(10, 20))
  expect_no_warning(ggplot2::ggplot_build(p))
})

test_that("mixed definitions units origins and duplicates never get aggregated", {
  for (field in c("IndicatorCode", "Unit", "Provider", "MeasureField")) {
    raw <- plot_test_raw()
    raw[[field]] <- rep(c("ONE", "TWO"), each = 4)
    if (field == "Provider") raw[[field]] <- rep(c("xmart", "legacy"), each = 4)
    expect_error(plot(gho_clean(raw, keep_metadata = TRUE), type = "trend"),
      "mixed|Conflicting|backend")
  }
  raw <- plot_test_raw()
  raw$Unit[[1]] <- NA_character_
  expect_error(plot(gho_clean(raw), type = "trend"), "omitted")
  raw$Unit <- NULL
  expect_match(plot(gho_clean(raw), type = "trend")$labels$y, "unit not recorded")
  expect_error(plot(gho_clean(rbind(raw, raw[1, ])), type = "trend"), "Duplicate observations")
  raw$TimeDimType <- "MONTH"
  expect_warning(monthly <- gho_clean(raw), class = "dsir_year_precision_loss")
  expect_error(plot(monthly, type = "trend"), "annual")
  raw$TimeDimType <- "YEAR"
  raw$TimeDim <- as.numeric(raw$TimeDim) + 0.5
  expect_warning(fractional <- gho_clean(raw), class = "dsir_year_precision_loss")
  expect_error(plot(fractional, type = "trend"), "time precision")
})

test_that("trends break across absent years and missing estimates without inventing rows", {
  raw <- plot_test_raw()[1:4, ]
  raw$TimeDim <- c(2017L, 2018L, 2020L, 2021L)
  p <- plot(gho_clean(raw), type = "trend")
  expect_equal(nrow(p$data), 4L)
  expect_equal(length(unique(p$data$.dsir_segment)), 2L)
  raw$NumericValue[[2]] <- NA_real_
  expect_warning(p <- plot(gho_clean(raw), type = "trend"), "Omitting 1")
  lines <- ggplot2::ggplot_build(p)$data[[1]]
  expect_identical(as.numeric(lines$x), c(2020, 2021))
  expect_equal(nrow(p$data), 3L)
})

test_that("intervals preserve estimates and align groups with missing bounds", {
  raw <- plot_test_raw()[c(1, 1), ]
  raw$Dim1 <- c("SEX_MLE", "SEX_FMLE")
  raw$Low[[1]] <- NA_real_
  expect_warning(p <- plot(gho_clean(raw), type = "compare", group = "dim1", interval = TRUE), "incomplete")
  built <- ggplot2::ggplot_build(p)$data
  expect_equal(nrow(built[[1]]), 1L)
  expect_equal(nrow(built[[2]]), 2L)
  expect_equal(built[[1]]$x, built[[2]]$x[match(built[[1]]$colour, built[[2]]$colour)])
  for (bad in c(100, Inf)) {
    raw$Low <- bad
    expect_error(plot(gho_clean(raw), type = "compare", group = "dim1", interval = TRUE), "bounds")
  }
  raw$Low <- raw$High <- NA_real_
  expect_error(plot(gho_clean(raw), type = "compare", group = "dim1", interval = TRUE), "No complete")
})

test_that("plotting respects field review but allows unrelated derived flags", {
  skip_if_not_installed("dplyr")
  x <- gho_clean(plot_test_raw(), keep_metadata = TRUE)
  expect_no_error(plot(dplyr::mutate(x, flag = value_num > 10), type = "trend"))
  expect_no_error(plot(dplyr::mutate(x, updated = "new note"), type = "trend"))
  for (changed in list(dplyr::mutate(x, value_num = value_num / 100),
                       dplyr::mutate(x, unit = "number"),
                       dplyr::mutate(x, dim1 = "SEX_MLE"),
                       dplyr::select(x, -unit))) {
    expect_s3_class(changed, "dsir_data")
    expect_error(plot(changed, type = "trend"), "needs review")
  }
  plain <- tibble::as_tibble(x)
  expect_no_error(plot(as_dsir_data(plain), type = "trend"))
})

test_that("plot input errors identify unavailable or unsupported selections", {
  x <- gho_clean(plot_test_raw())
  expect_message(p <- plot(x), "group.*iso3")
  expect_identical(p$labels$x, "Year")
  expect_s3_class(plot(x, type = "auto", year = 2023)$coordinates, "CoordFlip")
  expect_error(plot(x, country = "PHL", year = 2023), "one finite estimate")
  expect_error(plot(x[c(1L, 6L), ]), "No series")
  expect_error(plot(x, type = "trend", year = 2020.5), "integer-valued")
  expect_error(plot(x, type = "trend", year = 1900), "Years absent")
  expect_error(plot(x, type = "trend", country = "ZZZ"), "Country codes absent")
  expect_error(plot(x, type = "trend", group = "absent"), "name one column")
  expect_error(plot(x, type = "trend", interval = NA), "logical")
  expect_error(plot(x, type = "trend", unused = TRUE), "empty")
  expect_error(plot(gho_clean(tibble::tibble()), type = "trend"), "No observations")
  raw <- plot_test_raw()
  raw$SpatialDim <- "WPR"
  expect_error(plot(gho_clean(raw), type = "trend"), "country observations")
})
