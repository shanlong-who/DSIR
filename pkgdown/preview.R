# Rebuild the checked-in illustration from the public dsir-country-profile ZIP.
# Ordinary site builds use the PNG and do not require the template.
library(DSIR)
library(ggplot2)

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) {
  stop("Usage: Rscript pkgdown/preview.R path/to/data/example path/to/output.png")
}

read_mcv2 <- function(code) {
  data <- read.csv(file.path(args[1], paste0(code, ".csv")), fileEncoding = "UTF-8")
  required <- c("iso3", "source_id", "year", "estimate", "provider", "licence_url",
                "accessed_utc")
  stopifnot(all(required %in% names(data)))
  rows <- subset(data, source_id == "IM_MCV2" & year %in% 2022:2024)
  stopifnot(all(rows$iso3 == code), identical(sort(rows$year), 2022:2024),
            all(is.finite(rows$estimate)), all(rows$estimate >= 0 & rows$estimate <= 100),
            all(grepl("UNICEF Data Warehouse.*WUENIC.*2025 revision", rows$provider)),
            all(startsWith(rows$accessed_utc, "2026-12-19")),
            all(rows$licence_url == "https://creativecommons.org/licenses/by/3.0/igo/"))
  rows[, c("iso3", "year", "estimate")]
}

preview <- do.call(rbind, lapply(c("LAO", "PHL", "VNM"), read_mcv2))
latest <- subset(preview, year == 2024)
# The translated alternative text reproduces these labels.
stopifnot(all(latest$estimate == c(54, 71, 95)))
credit <- paste("Adapted from WHO/UNICEF WUENIC, 2025 revision · UNICEF Data Warehouse",
                "IM_MCV2 · 2026-12-19 · CC BY 3.0 IGO · creativecommons.org/licenses/by/3.0/igo/",
                sep = "\n")
chart <- ggplot(preview, aes(year, estimate, colour = iso3)) +
  geom_line(linewidth = 1.1) +
  geom_point(size = 2.6) +
  geom_text(data = latest, aes(label = paste(iso3, estimate)),
            nudge_x = 0.07, hjust = 0, fontface = "bold") +
  scale_x_continuous(breaks = 2022:2024, limits = c(2021.93, 2024.55)) +
  scale_y_continuous(breaks = seq(50, 100, 10), limits = c(45, 100)) +
  scale_colour_brewer(palette = "Dark2") +
  labs(title = "MCV2", x = NULL, y = "%", caption = credit) +
  theme_dsi(grid = "y", legend_position = "none") +
  theme(plot.caption = element_text(size = 8, hjust = 0, colour = "grey30"))
ggsave(args[2], plot = chart, width = 6.5, height = 4,
       dpi = 150, bg = "white")
