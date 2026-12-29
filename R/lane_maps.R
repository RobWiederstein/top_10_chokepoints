# the same shipping lanes from two sources: drawn lines and counted ship signals
# lines: Benden (2022), Global Shipping Lanes, from a 2012 CIA map, CC BY 4.0
#   https://github.com/newzealandpaul/Shipping-Lanes
# signals: World Bank / IMF, commercial ships, 2015 to early 2021
#   https://datacatalog.worldbank.org/search/dataset/0037580
library(sf)
library(terra)
source("R/map_style.R")   # saving, shared with the other maps
dir.create("output/intro", showWarnings = FALSE, recursive = TRUE)
sf_use_s2(FALSE)

lanes_file <- "data-raw/Shipping_Lanes_v1.geojson"
if (!file.exists(lanes_file)) {
  download.file("https://raw.githubusercontent.com/newzealandpaul/Shipping-Lanes/HEAD/data/Shipping_Lanes_v1.geojson",
                lanes_file, mode = "wb")
}
lanes <- st_read(lanes_file, quiet = TRUE)
lanes$Type <- factor(lanes$Type, c("Minor", "Middle", "Major"))
lanes <- lanes[order(lanes$Type), ]

# small copies of the 13 GB raster: the world, and Malacca to Taiwan
views <- list(world = c(-180, 180, -60, 75), asia = c(95, 126, -3, 28))
cell <- c(world = 0.16, asia = 0.02)
small <- sprintf("data-raw/density_%s.tif", names(views))
if (!all(file.exists(small))) {
  zip <- "data-raw/shipdensity_commercial.zip"
  big <- "data-raw/ShipDensity_Commercial1.tif"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  if (!file.exists(big)) unzip(zip, exdir = "data-raw")
  for (i in seq_along(views)) {
    v <- views[[i]]
    gdal_utils("warp", big, small[i], options = c(
      "-te", v[1], v[3], v[2], v[4], "-tr", cell[i], cell[i], "-r", "average",
      "-ovr", "NONE",  # the built-in reduced copies skip pixels and leave false gaps
      "-ot", "Float32", "-co", "COMPRESS=DEFLATE", "-multi", "-wo", "NUM_THREADS=4"))
  }
}

land <- st_read("/vsizip/data-raw/ne_10m_admin_0_countries.zip", quiet = TRUE)

places <- data.frame(
  name = c("Hormuz", "Taiwan Strait", "Suez", "Turkish Straits", "Panama", "Malacca", "Bab el-Mandeb",
           "Gibraltar", "Danish Straits", "Dover"),
  x = c(56.4, 119.5, 32.4, 29, -79.7, 101.5, 43.4, -5.6, 11, 1.5),
  y = c(26.5, 24.5, 30.5, 41.1, 9.1, 2.7, 12.6, 35.95, 55.8, 51))

draw <- function(view, source) {
  v <- views[[view]]
  k <- if (view == "world") 1.5 else 1   # the world map is drawn wider, so its text shrinks more in a post
  p <- ggplot()
  if (source == "signals") {
    d <- as.data.frame(rast(sprintf("data-raw/density_%s.tif", view)), xy = TRUE)
    names(d)[3] <- "n"
    d <- d[d$n > 0, ]
    # log scale, with the ends capped so anchorages don't drown out the lanes
    d$n <- log10(d$n)
    cap <- quantile(d$n, c(0.30, 0.995))
    d$n <- pmin(pmax(d$n, cap[1]), cap[2])
    p <- p + geom_raster(data = d, aes(x, y, fill = n)) +
      scale_fill_gradientn(colours = c("white", "#c6dbef", "#6baed6", "#2171b5", "#08306b"),
                           breaks = cap, labels = c("quiet", "busy"), name = "Ship signals\n(log scale)")
  }
  p <- p + geom_sf(data = land, fill = "grey82", colour = "grey65", linewidth = 0.1)
  if (source == "lines") {
    p <- p + geom_sf(data = lanes, aes(colour = Type, linewidth = Type)) +
      scale_colour_manual(values = c(Minor = "#9ecae1", Middle = "#4292c6", Major = "#08306b"), name = "Lane") +
      scale_linewidth_manual(values = c(Minor = 0.2, Middle = 0.4, Major = 0.9), name = "Lane")
  }
  s <- places[places$x > v[1] & places$x < v[2] & places$y > v[3] & places$y < v[4], ]
  p + geom_point(data = s, aes(x, y), colour = "#d7301f", size = 2.2 * k) +
    ggrepel::geom_text_repel(data = s, aes(x, y, label = name), size = 5 * k, fontface = "bold",
                             bg.color = "white", bg.r = 0.18, box.padding = 0.5, seed = 1) +
    coord_sf(xlim = v[1:2], ylim = v[3:4], expand = FALSE) +
    labs(title = if (source == "lines") "Drawn lanes (from a 2012 CIA map)" else
      "Counted ship signals, commercial ships, 2015 to early 2021") +
    theme_void(base_size = 15 * k, base_family = font) +
    theme(panel.background = element_rect(fill = "white", colour = "grey50"),
          plot.title = element_text(margin = margin(b = 6)), plot.margin = margin(8, 8, 8, 8))
}

for (view in names(views)) {
  for (source in c("lines", "signals")) {
    save_map(sprintf("output/intro/lanes_%s_%s.png", view, source), draw(view, source),
             width = if (view == "world") 14 else 8.5, height = if (view == "world") 5.8 else 7.6, dpi = 180)
  }
}
