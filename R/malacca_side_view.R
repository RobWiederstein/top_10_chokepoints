# bottom profile of the Strait of Malacca: the sea floor under the shipping lane, and how much water a loaded supertanker needs
# needs the ETOPO tiles that 06_malacca.R and 10_south_china_sea.R download, and data-raw/density_asia.tif from lane_maps.R
library(terra)
library(igraph)
source("R/map_style.R")   # colors, theme and saving, shared with the maps

draft <- 20.5       # a typical supertanker, fully loaded: https://en.wikipedia.org/wiki/Malaccamax
clearance <- 3.5    # water that deep ships must keep under them here: IMO circular SN/Circ.198, rule 1

# the route: the easiest path over water, where the ship beacons are thickest; depths are NOAA ETOPO 2022, about 450 m
floor <- merge(rast("data-raw/ETOPO_2022_v1_15s_N15E090_surface.tif"), rast("data-raw/ETOPO_2022_v1_15s_N15E105_surface.tif")) |>
  crop(ext(97.5, 105.5, 0.3, 6.5))
beacons <- resample(rast("data-raw/density_asia.tif"), floor, method = "bilinear")
beacons <- log10(clamp(ifel(is.na(beacons), 1, beacons), 1))
beacons <- clamp(beacons / quantile(values(beacons), 0.999), 0, 1)
cost <- values(ifel(floor < -5, 1, 60) * (1.1 - beacons)^3)[, 1]
cell_xy <- xyFromCell(floor, seq_along(cost))
pairs <- adjacent(floor, seq_along(cost), "queen", pairs = TRUE)
pairs <- pairs[pairs[, 1] < pairs[, 2], ]
apart <- sqrt(rowSums((cell_xy[pairs[, 1], ] - cell_xy[pairs[, 2], ])^2))
ends <- cellFromXY(floor, cbind(c(98.3, 105.3), c(5.23, 1.7)))
route <- as.integer(shortest_paths(graph_from_edgelist(pairs, directed = FALSE), ends[1], ends[2],
                                   weights = (cost[pairs[, 1]] + cost[pairs[, 2]]) * apart)$vpath[[1]])
line <- cell_xy[route, ]
# the deepest water within about 1 km of the route, since deep ships keep to the deep channel
channel <- values(focal(floor, 5, "min"))[route]
d <- data.frame(km = c(0, cumsum(distance(line, lonlat = TRUE, sequential = TRUE)[-1])) / 1000, depth = -channel, lon = line[, 1], lat = line[, 2])
print(head(d[order(d$depth), ], 12), row.names = FALSE)
cat("length", round(max(d$km)), "km; shallowest", min(d$depth), "m\n")
at_lon <- function(lon) d$km[which.min(abs(d$lon - lon))]
bank <- with(d[d$lon < 102, ], km[which.min(depth)])

bottom <- 110
sea_floor <- data.frame(km = c(d$km, max(d$km), 0), y = c(-pmin(d$depth, bottom), -bottom, -bottom))
p <- ggplot() +
  annotate("rect", xmin = 0, xmax = max(d$km), ymin = -bottom, ymax = 0, fill = "#86b9dd") +
  geom_polygon(data = sea_floor, aes(km, y), fill = "#a8926b") +
  annotate("segment", x = 0, xend = max(d$km), y = 0, yend = 0, color = main_blue, linewidth = 1.3) +
  annotate("segment", x = 0, xend = max(d$km), y = -draft - clearance, yend = -draft - clearance, color = chokepoint_red, linewidth = 1, linetype = "22") +
  annotate("text", x = 12, y = -draft - clearance + 2, label = "Depth a full supertanker needs: 24 m", hjust = 0, vjust = 0,
           fontface = "bold", size = 5.2, color = chokepoint_red) +
  annotate("text", x = c(bank, at_lon(103.86)), y = 5, label = c("One Fathom Bank", "Singapore"), vjust = 0, fontface = "bold", size = 5.4) +
  annotate("text", x = c(0, max(d$km)), y = 5, label = c("Andaman\nSea", "South\nChina Sea"), hjust = c(0, 1), vjust = 0, lineheight = 0.9,
           fontface = "bold.italic", size = 5.2, color = "#1b4a75") +
  scale_x_continuous(expand = c(0, 0)) +
  scale_y_continuous(breaks = c(0, -25, -50, -75, -100), labels = abs, limits = c(-bottom, 16), expand = c(0, 0), name = "Water depth (m)") +
  labs(title = "Full supertankers barely clear the bottom at Malacca", x = NULL,
       subtitle = "The sea floor under the shipping lane, about 1,000 km") +
  chart_theme +
  theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(), axis.line.x = element_blank(), panel.grid.major = element_blank())
save_map("output/malacca/malacca_side_view.png", p, width = 12, height = 7)
