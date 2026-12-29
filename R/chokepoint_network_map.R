# the chokepoint network graph on a world map: the same links as chokepoint_network.R,
# with each chokepoint and country at its real place; the lines are links, not ship routes
library(sf)
source("R/map_style.R")   # saving, shared with the maps

edges <- read.csv("output/intro/chokepoint_network.csv")   # made by chokepoint_network.R
depends <- 0.30    # share of a country's sea imports that gets the strong color
crs <- "+proj=laea +lat_0=20 +lon_0=20"   # a globe tilted 20 degrees, so the north has more room

world <- st_read("/vsizip/data-raw/ne_10m_admin_0_countries.zip", quiet = TRUE)
world$NAME[world$ADM0_A3 == "USA"] <- "United States"
buyers <- st_drop_geometry(world)[match(unique(edges$to), world$NAME), c("NAME", "LABEL_X", "LABEL_Y")]
nodes <- rbind(data.frame(name = buyers$NAME, lon = buyers$LABEL_X, lat = buyers$LABEL_Y, type = "country"),
               cbind(read.csv(text = "
name,lon,lat
Hormuz,56.5,26.5
Taiwan Strait,119.5,24.5
Malacca,101,2.8
Turkish Straits,29.1,41.1
Bab el-Mandeb,43.35,12.6
Suez Canal,32.4,30.6
Gibraltar,-5.6,35.95
Danish Straits,12.7,56
Panama Canal,-79.7,9.1
Dover,1.5,51
"), type = "chokepoint"))
at <- st_as_sf(nodes, coords = c("lon", "lat"), crs = 4326) |> st_transform(crs) |> st_coordinates()
nodes$x <- at[, 1]
nodes$y <- at[, 2]

# each link is a gentle curve, bowed to the north
edges <- edges[order(edges$share >= depends, edges$value), ]   # strong ones drawn last, on top
t <- seq(0, 1, length.out = 60)
lines <- do.call(rbind, lapply(seq_len(nrow(edges)), function(i) {
  n <- nodes[match(c(edges$from[i], edges$to[i]), nodes$name), ]
  bow <- 0.09 * sqrt(diff(n$x)^2 + diff(n$y)^2)
  data.frame(id = i, x = n$x[1] + t * diff(n$x), y = n$y[1] + t * diff(n$y) + 4 * bow * t * (1 - t),
             value = edges$value[i], strong = edges$share[i] >= depends)
}))

# a frame around some nodes; the margins are shares of its width and height
frame_around <- function(n, left, right, bottom, top) {
  w <- diff(range(n$x))
  h <- diff(range(n$y))
  c(xmin = min(n$x) - left * w, xmax = max(n$x) + right * w, ymin = min(n$y) - bottom * h, ymax = max(n$y) + top * h)
}
land <- st_make_valid(st_geometry(world[world$NAME != "Antarctica", ])) |> st_transform(crs)

# land, links, dots and names; the main map and the Europe window share it
network <- function(named, frame) {
  names <- transform(nodes, name = ifelse(name %in% named, name, ""))
  # only dots inside the frame, so names are not pushed around by dots that do not show
  names <- names[names$x > frame["xmin"] & names$x < frame["xmax"] & names$y > frame["ymin"] & names$y < frame["ymax"], ]
  ggplot() +
    geom_sf(data = land, fill = "#e9e6dc", color = "white", linewidth = 0.2) +
    geom_path(data = lines, aes(x, y, group = id, linewidth = value, color = strong), alpha = 0.75) +
    geom_point(data = nodes, aes(x, y, fill = type), size = 3.6, shape = 21, color = "white", stroke = 0.9) +
    ggrepel::geom_text_repel(data = names, aes(x, y, label = name, size = type),
                             color = ifelse(names$type == "country", "grey20", "#a32a1c"), fontface = "bold",
                             bg.color = "white", bg.r = 0.15, lineheight = 0.9, seed = 1, box.padding = 0.35, point.padding = 0.2,
                             max.overlaps = Inf, min.segment.length = 0.5, segment.color = "grey40", force = 2, max.iter = 50000) +
    scale_size_manual(values = c(chokepoint = 4.8, country = 4), guide = "none") +
    scale_fill_manual(name = NULL, values = c(chokepoint = chokepoint_red, country = "grey15"),
                      labels = c("Chokepoint", "Importing country"),
                      guide = guide_legend(override.aes = list(size = 5), order = 1)) +
    scale_linewidth(name = "Imports a year", limits = c(0, 800), range = c(0, 7), breaks = c(50, 200, 800),
                    labels = c("$50 billion", "$200 billion", "$800 billion"),
                    guide = guide_legend(override.aes = list(color = "grey55"), order = 2)) +
    scale_color_manual(name = NULL, values = c("FALSE" = "#9fb0bd", "TRUE" = "#2567a3"), breaks = "TRUE",
                       labels = "30% or more of the country's sea imports",
                       guide = guide_legend(override.aes = list(linewidth = 4), order = 3)) +
    coord_sf(crs = crs, xlim = frame[c("xmin", "xmax")], ylim = frame[c("ymin", "ymax")], expand = FALSE) +
    map_theme +
    theme(panel.background = element_rect(fill = "#f4f8fb", color = NA), legend.box = "vertical",
          legend.key = element_rect(fill = "white", color = NA), legend.key.width = unit(1.2, "cm"),
          legend.spacing.y = unit(0, "cm"))
}

# Europe is crowded, so its countries and straits are named in a window at the lower left
europe <- c("United Kingdom", "Netherlands", "Germany", "France", "Italy")
near <- c(europe, "Dover", "Gibraltar", "Danish Straits", "Turkish Straits")
zoom <- frame_around(nodes[nodes$name %in% near, ], 0.2, 0.12, 0.13, 0.3)
window <- network(near, zoom) + theme(legend.position = "none", plot.margin = margin(), plot.background = element_blank())

frame <- frame_around(nodes, 0.09, 0.1, 0.17, 0.1)
wide <- 0.35 * diff(frame[c("xmin", "xmax")])
high <- wide * diff(zoom[c("ymin", "ymax")]) / diff(zoom[c("xmin", "xmax")])
gap <- 0.01 * diff(frame[c("xmin", "xmax")])
p <- network(c("Gibraltar", setdiff(nodes$name, near)), frame) +
  annotate("rect", xmin = zoom["xmin"], xmax = zoom["xmax"], ymin = zoom["ymin"], ymax = zoom["ymax"],
           fill = NA, color = "grey20", linewidth = 0.6) +
  annotation_custom(ggplotGrob(window), frame["xmin"] + gap, frame["xmin"] + gap + wide,
                    frame["ymin"] + gap, frame["ymin"] + gap + high) +
  labs(title = "Chokepoint Trade Dependencies")
save_map("output/intro/chokepoint_network_map.png", p, height = 8)
