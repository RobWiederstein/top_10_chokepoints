# text sizes, theme and saving shared by every map, set for the blog:
# posts show pictures 749 px wide on a computer and about 339 px on a phone,
# so small text has to be drawn large; sources go in the post's caption, not on the picture
library(ggplot2)

# Atkinson Hyperlegible, made by the Braille Institute for readers with low vision; the files are in fonts/
font <- "Atkinson Hyperlegible"
systemfonts::add_fonts(list.files("fonts", "^Atkinson.*ttf$", full.names = TRUE))
stopifnot(font %in% systemfonts::registry_fonts()$family | grepl("Atkinson", systemfonts::match_fonts(font)$path))
update_geom_defaults("text", list(family = font))
update_geom_defaults("label", list(family = font))
update_geom_defaults(ggrepel::GeomTextRepel, list(family = font))

city_size <- 6       # cities, islands in the strait and the scale bar, in mm
land_size <- 5.8     # country names
inset_size <- 3.9    # names in the inset map

halo <- function(...) ggrepel::geom_text_repel(..., fontface = "bold", bg.color = "white", bg.r = 0.15,
                                               min.segment.length = Inf, seed = 1)

map_theme <- theme_void(base_family = font) +
  theme(plot.title = element_text(face = "bold", size = 20, margin = margin(b = 6)),
        plot.margin = margin(10, 10, 10, 10),
        legend.position = "bottom",
        legend.title = element_text(size = 15, face = "bold", vjust = 1, margin = margin(r = 14)),
        legend.text = element_text(size = 14),
        legend.key.height = unit(0.5, "cm"),
        legend.margin = margin(t = 8),
        plot.background = element_rect(fill = "white", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))

# chart colors: Okabe-Ito, which color-blind readers can tell apart; each color keeps one job on every chart
okabe_ito <- c(blue = "#0072B2", vermillion = "#D55E00", green = "#009E73", orange = "#E69F00",
               purple = "#CC79A7", sky = "#56B4E9", grey = "#999999")   # its yellow is left out: too pale on white
main_blue <- okabe_ito[["blue"]]              # the main line or bars
attack_red <- okabe_ito[["vermillion"]]       # attacks, or a decrease
second_green <- okabe_ito[["green"]]          # a second line
warning_orange <- okabe_ito[["orange"]]       # warnings
extra_purple <- okabe_ito[["purple"]]         # further lines, then extra_sky
extra_sky <- okabe_ito[["sky"]]
quiet_grey <- okabe_ito[["grey"]]             # less important data
background_grey <- "grey80"                   # many thin lines behind the main ones
chokepoint_red <- "#c0392b"                 # the ten places on the two network pictures, the same red as the inset boxes
event_grey <- "grey30"                        # lines marking an event
# charts that name no colors get the same ones, in the order above
options(ggplot2.discrete.colour = unname(okabe_ito), ggplot2.discrete.fill = unname(okabe_ito))

# time series charts: Claus Wilke's theme with horizontal grid lines only (https://clauswilke.com/dataviz)
chart_theme <- cowplot::theme_minimal_hgrid(font_size = 17, font_family = font) +
  theme(plot.title = element_text(size = 20), plot.title.position = "plot",
        plot.subtitle = element_text(size = 15, color = "grey30", margin = margin(b = 10)),
        plot.margin = margin(12, 16, 10, 12), plot.background = element_rect(fill = "white", color = NA))

# saves the original as PNG, and a 1400 px WebP copy for the blog in a blog/ folder beside it
# water depth in steps, the same on every map, so depths can be compared between places; they are uneven
# because most straits are under 100 m, but the sea floor beside some drops to thousands.
# the legend's numbers sit on the lines between colors
depth_scale <- function(breaks = c(50, 100, 200, 1000),
                        colors = c("#b9d9ee", "#86b9dd", "#4f93c6", "#2567a3", "#0d3865")) {
  deepest <- max(breaks)
  binned_scale("fill", palette = function(x) colors, name = "Water depth (m)", breaks = breaks,
               limits = c(0, 2 * deepest), oob = scales::oob_squish,
               labels = function(x) ifelse(x > deepest, "", paste0(format(x, big.mark = ",", trim = TRUE), ifelse(x == deepest, "+", ""))),
               guide = guide_coloursteps(even.steps = TRUE, show.limits = TRUE))
}

# names of seas and straits, in blue italics
water_label <- function(data) {
  ggrepel::geom_text_repel(data = data, aes(x, y, label = name), size = land_size, color = "#1b4a75",
                           fontface = "bold.italic", bg.color = "white", bg.r = 0.15, lineheight = 0.9,
                           force = 0, force_pull = 0, seed = 1)
}

save_map <- function(file, p, width = 10, height = 7.8, dpi = 200) {
  ggsave(file, p, width = width, height = height, dpi = dpi, bg = "white")
  blog <- file.path(dirname(file), "blog", sub("png$", "webp", basename(file)))
  dir.create(dirname(blog), showWarnings = FALSE)
  sf::gdal_utils("translate", file, blog, config_options = c(GDAL_PAM_ENABLED = "NO"),
                 options = c("-q", "-of", "WEBP", "-outsize", "1400", "0", "-r", "lanczos", "-co", "QUALITY=85"))
}
