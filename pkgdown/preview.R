# Rebuild the illustration offline from the GHO xMart MCV2 extract of 2026-12-12.
library(DSIR)
library(ggplot2)
preview <- gho_clean(data.frame(
  IndicatorCode = "MCV2", IndicatorName = "MCV2",
  SpatialDim = rep(c("LAO", "PHL", "VNM"), each = 3),
  TimeDim = rep(2022:2024, 3),
  NumericValue = c(57, 69, 66, 64, 69, 71, 81, 86, 95)
))
chart <- plot(preview, type = "trend", label_last = TRUE, title = "MCV2",
              subtitle = "", ylab = "%", caption = "WHO GHO / xMart") +
  labs(x = NULL, colour = NULL)
ggsave("pkgdown/mcv2-preview.png", plot = chart, width = 6.5, height = 4,
       dpi = 150, bg = "white")
