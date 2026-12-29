# Panama Canal from the side: the water climbs three steps to Gatun Lake, then drops three to the Pacific,
# with the hills beside the canal behind it
# needs data-raw/panama_land.tif and data-raw/density_panama.tif, which 05_panama_canal.R downloads
library(terra)
library(igraph)
source("R/map_style.R")   # colors, theme and saving, shared with the maps

# the route: the easiest path over water, where the ship beacons are thickest, on a 100 m grid
land <- crop(rast("data-raw/panama_land.tif"), ext(-80.02, -79.46, 8.86, 9.42)) |> project("EPSG:32617", res = 100, method = "near")
beacons <- project(rast("data-raw/density_panama.tif"), land, method = "bilinear")
beacons <- log10(clamp(ifel(is.na(beacons), 1, beacons), 1))
beacons <- beacons / global(beacons, "max")[1, 1]
low <- focal(land, 3, "min", na.rm = TRUE)
low <- ifel(is.na(low), 0, low)
is_water <- low <= 0.5 | abs(low - 25) < 0.8 | abs(low - 16) < 0.8   # sea, Gatun Lake, Miraflores Lake in the land data
cost <- values(ifel(is_water, 1, 12) * (1.15 - beacons)^2)[, 1]
cell_xy <- xyFromCell(land, seq_along(cost))
pairs <- adjacent(land, seq_along(cost), "queen", pairs = TRUE)
apart <- sqrt(rowSums((cell_xy[pairs[, 1], ] - cell_xy[pairs[, 2], ])^2))
grid <- graph_from_edgelist(pairs, directed = FALSE)
# Caribbean, Gatun Locks, Pedro Miguel Locks, Miraflores Locks, Pacific; lock positions are from OpenStreetMap
stops <- project(vect(cbind(c(-79.918, -79.9226, -79.6126, -79.5916, -79.53), c(9.395, 9.2737, 9.0166, 8.9965, 8.885)),
                      crs = "EPSG:4326"), land)
stops <- cellFromXY(land, crds(stops))
legs <- lapply(1:4, function(i) as.integer(shortest_paths(grid, stops[i], stops[i + 1],
                                                          weights = (cost[pairs[, 1]] + cost[pairs[, 2]]) / 2 * apart)$vpath[[1]]))
route <- unique(unlist(legs))
km <- c(0, cumsum(sqrt(rowSums(diff(cell_xy[route, ])^2)))) / 1000
lock_km <- km[match(stops[2:4], route)]

# the hills: highest ground within 300 m of the route
nearby <- focalMat(land, 300, "circle")
nearby <- ifelse(nearby > 0, 1, NA)
hills <- values(focal(land, nearby, "max", na.rm = TRUE))[route, 1]
hills[is.na(hills)] <- 0
hills <- pmax(as.vector(stats::filter(c(rep(hills[1], 4), hills, rep(tail(hills, 1), 4)), rep(1 / 9, 9)))[seq_along(hills) + 4], 0)

# lock chambers are 305 m long, about 5 pixels here, so each is drawn 1.7 km long
chambers <- c(3, 1, 2)
real <- chambers * 0.305
drawn <- chambers * 1.7
lock_start <- lock_km - real / 2
stretch <- function(k) {
  for_lock <- function(i) pmin(pmax(k - lock_start[i], 0), real[i]) * (drawn[i] / real[i] - 1)
  k + for_lock(1) + for_lock(2) + for_lock(3)
}
gate <- stretch(lock_start)
from <- 0
to <- 85

# water levels, in meters above the sea. Gatun Lake is 85 feet up and Pedro Miguel lowers ships 31 feet;
# steps within Gatun and within Miraflores are equal
lake <- 85 * 0.3048
small_lake <- lake - 31 * 0.3048
water <- data.frame(
  start = c(stretch(from), gate[1] + 1.7 * 0:2, gate[1] + 5.1, gate[2], gate[2] + 1.7, gate[3] + 1.7 * 0:1, gate[3] + 3.4),
  level = c(0, lake / 3, lake * 2 / 3, lake, lake, lake, small_lake, small_lake, small_lake / 2, 0))
water$end <- c(water$start[-1], stretch(to))
water$bottom <- water$level - 16   # about the channel's depth: ships drawing up to 15.24 m may cross
steps <- data.frame(x = water$start[-1], low = pmin(water$bottom[-1], head(water$bottom, -1)),
                    high = pmax(water$level[-1], head(water$level, -1)))
steps <- steps[abs(diff(water$level)) > 0 | seq_len(nrow(steps)) %in% c(4, 5, 7), ]   # gates, also where the water is level

shown <- km <= to
ground <- data.frame(x = stretch(km[shown]), y = hills[shown])

labels <- data.frame(
  x = c(gate[1] + 2.55, gate[2] + 0.4, gate[3] + 1.7), y = c(88, 128, 101), end = c(29, 29, 20),
  hjust = c(0.5, 0, 0), name = c("Gatun Locks", "Pedro Miguel Locks", "Miraflores Locks"),
  what = c("3 steps up", "1 step down", "2 steps down"))

p <- ggplot() +
  geom_area(data = ground, aes(x, y), fill = "#c5d3a4") +
  geom_rect(data = water, aes(xmin = start, xmax = end, ymin = -26, ymax = bottom), fill = "#a8926b") +
  geom_rect(data = water, aes(xmin = start, xmax = end, ymin = bottom, ymax = level), fill = "#86b9dd") +
  geom_segment(data = water, aes(x = start, xend = end, y = level, yend = level), color = main_blue, linewidth = 1.3) +
  geom_segment(data = steps, aes(x = x, xend = x, y = low, yend = high + 2), color = "grey20", linewidth = 1.1) +
  geom_segment(data = labels, aes(x = x, xend = x, y = end, yend = y - 3), color = event_grey, linewidth = 0.5) +
  geom_text(data = labels, aes(x, y + 7.5, label = name, hjust = hjust), fontface = "bold", size = 5.4, vjust = 0) +
  geom_text(data = labels, aes(x, y, label = what, hjust = hjust), size = 5, vjust = 0, color = "grey30") +
  annotate("text", x = stretch(58), y = 142, label = "Culebra Cut", hjust = 1, fontface = "bold", size = 5.4, vjust = 0) +
  annotate("text", x = stretch(58), y = 134.5, label = "dug through the hills", hjust = 1, size = 5, vjust = 0, color = "grey30") +
  annotate("text", x = stretch(24), y = lake - 8.5, label = "Gatun Lake", fontface = "bold.italic", size = 5.2, color = "#1b4a75") +
  annotate("text", x = c(stretch(from) + 0.6, stretch(to) - 0.6), y = 5, label = c("Caribbean\nSea", "Pacific\nOcean"), hjust = c(0, 1), vjust = 0,
           lineheight = 0.9, fontface = "bold.italic", size = 5.2, color = "#1b4a75") +
  scale_x_continuous(expand = c(0, 0)) +
  scale_y_continuous(breaks = c(0, 26, 50, 100, 150), limits = c(-26, 160), expand = c(0, 0), name = "Meters above the sea") +
  labs(title = "Ships climb 26 m to cross Panama", x = NULL,
       subtitle = "The canal from the side, about 80 km. Heights are stretched, and the locks are drawn longer than they are") +
  chart_theme +
  theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(), axis.line.x = element_blank())
save_map("output/panama/panama_side_view.png", p, width = 12, height = 7)
cat("highest hill", round(max(ground$y)), "m; route", round(max(km)), "km; locks at", round(lock_km, 1), "\n")
