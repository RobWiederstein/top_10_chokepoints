# bottom profiles of the two ways into the Baltic: the Oresund, past Copenhagen, and the Great Belt
# needs the ETOPO tile and data-raw/density_danish_straits.tif, which 09_danish_straits.R downloads
library(terra)
library(igraph)
source("R/map_style.R")   # colors, theme and saving, shared with the maps

deepest_ship <- 15.4   # the deepest ship that fits into the Baltic: https://en.wikipedia.org/wiki/Baltimax
belt_depth <- 17       # least depth of the marked Great Belt lanes for deep ships: IMO resolution MSC.332(90)/Rev.1, section 6

# each route: the easiest path over water, where the ship beacons are thickest; depths are NOAA ETOPO 2022, about 450 m
floor <- crop(rast("data-raw/ETOPO_2022_v1_15s_N60E000_surface.tif"), ext(9.8, 14.2, 54.2, 56.55))
beacons <- resample(rast("data-raw/density_danish_straits.tif"), floor, method = "bilinear")
beacons <- log10(clamp(ifel(is.na(beacons), 1, beacons), 1))
beacons <- clamp(beacons / quantile(values(beacons), 0.999), 0, 1)
cost <- values(ifel(floor < -4, 1, 60) * (1.1 - beacons)^3)[, 1]
cell_xy <- xyFromCell(floor, seq_along(cost))
pairs <- adjacent(floor, seq_along(cost), "queen", pairs = TRUE)
pairs <- pairs[pairs[, 1] < pairs[, 2], ]
squeeze <- cos(55.5 * pi / 180)   # a degree east is shorter than a degree north
apart <- sqrt(((cell_xy[pairs[, 1], 1] - cell_xy[pairs[, 2], 1]) * squeeze)^2 + (cell_xy[pairs[, 1], 2] - cell_xy[pairs[, 2], 2])^2)
grid <- graph_from_edgelist(pairs, directed = FALSE)
lane <- function(route, lon, lat) {
  stops <- cellFromXY(floor, cbind(lon, lat))
  cells <- unique(unlist(lapply(seq_len(length(stops) - 1), function(i)
    as.integer(shortest_paths(grid, stops[i], stops[i + 1], weights = (cost[pairs[, 1]] + cost[pairs[, 2]]) * apart)$vpath[[1]]))))
  line <- cell_xy[cells, ]
  data.frame(route = route, km = c(0, cumsum(distance(line, lonlat = TRUE, sequential = TRUE)[-1])) / 1000,
             depth = -channel[cells], lon = line[, 1], lat = line[, 2])
}
channel <- values(focal(floor, 5, "min"))[, 1]   # the deepest water within about 1 km, since deep ships keep to the channel
names_of <- c("Oresund: about 250 km", "Great Belt: about 450 km")
sound <- lane(names_of[1], c(11.8, 12.67, 12.72, 13.4), c(56.45, 56.05, 55.55, 54.8))
belt <- lane(names_of[2], c(11.8, 11.03, 13.4), c(56.45, 55.34, 54.8))
for (d in list(sound, belt)) cat(d$route[1], round(max(d$km)), "km; shallowest", round(min(d$depth), 1), "m;", sum(d$depth < belt_depth), "of", nrow(d), "points under 17 m\n")
belt$depth <- pmax(belt$depth, belt_depth)   # the world map misses parts of the marked channel, so the official least depth is used there

bottom <- 45
outline <- do.call(rbind, lapply(list(sound, belt), function(d)
  data.frame(route = d$route[1], km = c(d$km, max(d$km), 0), y = c(-pmin(d$depth, bottom), -bottom, -bottom))))
in_order <- function(d) { d$route <- factor(d$route, names_of); d }
outline <- in_order(outline)
water <- in_order(data.frame(route = names_of, end = c(max(sound$km), max(belt$km))))
nearest <- function(d, lat, lon) d$km[which.min((d$lat - lat)^2 + ((d$lon - lon) * squeeze)^2)]
marks <- in_order(data.frame(route = names_of, km = c(nearest(sound, 55.58, 12.7), nearest(belt, 55.34, 11.03)), name = c("Copenhagen", "Great Belt Bridge")))
seas <- in_order(data.frame(route = rep(names_of, each = 2), km = c(0, max(sound$km), 0, max(belt$km)), hjust = c(0, 1, 0, 1),
                            name = c("Kattegat", "Baltic Sea")))
note <- in_order(data.frame(route = names_of[1], km = max(sound$km) + 8))

p <- ggplot() +
  geom_rect(data = water, aes(xmin = 0, xmax = end, ymin = -bottom, ymax = 0), fill = "#86b9dd") +
  geom_polygon(data = outline, aes(km, y), fill = "#a8926b") +
  geom_segment(data = water, aes(x = 0, xend = end, y = 0, yend = 0), color = main_blue, linewidth = 1.3) +
  geom_segment(data = water, aes(x = 0, xend = end, y = -deepest_ship, yend = -deepest_ship), color = chokepoint_red, linewidth = 1, linetype = "22") +
  geom_text(data = note, aes(km, -deepest_ship), label = "Deepest ship that fits\ninto the Baltic: 15.4 m", hjust = 0, lineheight = 0.95,
            fontface = "bold", size = 5.2, color = chokepoint_red) +
  geom_text(data = marks, aes(km, 3, label = name), vjust = 0, fontface = "bold", size = 5) +
  geom_text(data = seas, aes(km, 3, label = name, hjust = hjust), vjust = 0, fontface = "bold.italic", size = 5, color = "#1b4a75") +
  facet_wrap(~route, ncol = 1) +
  scale_x_continuous(expand = c(0, 0)) +
  scale_y_continuous(breaks = c(0, -20, -40), labels = abs, limits = c(-bottom, 9), expand = c(0, 0), name = "Water depth (m)") +
  labs(title = "Big ships can't take the short way into the Baltic", x = NULL, subtitle = "The sea floor under the two shipping lanes, to the same scale") +
  chart_theme +
  theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(), axis.line.x = element_blank(), panel.grid.major = element_blank(),
        strip.text = element_text(face = "bold", size = 17, hjust = 0), strip.background = element_blank(), panel.spacing = unit(0.5, "cm"))
save_map("output/danish_straits/danish_straits_side_view.png", p, width = 12, height = 7)
