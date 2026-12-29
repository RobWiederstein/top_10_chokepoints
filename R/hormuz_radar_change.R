# where ships were in the six months before and after the Iran war began, and the change
# reads the files made by hormuz_radar_passes.R; values are average ships per radar pass
source("R/01_hormuz.R")   # frame, land, labels, scale bar and inset, shared with the other maps

war <- "2026-02-28"
files <- Sys.glob("data-raw/radar_passes/*.csv")
ships <- do.call(rbind, lapply(files, read.csv))
ships$period <- ifelse(ships$date < war, "before", "after")
days <- unique(ships[c("date", "satellite", "period")])
n_pass <- table(days$period)

# drop permanent objects: anything found within 200 m on at least half the passes of either period
pts <- st_as_sf(ships, coords = c("x", "y"), crs = 3857)
close <- st_is_within_distance(pts, dist = 200 * 1.12)
often <- function(p) sapply(close, function(i) length(unique(ships$date[i][ships$period[i] == p]))) / n_pass[[p]]
fixed <- pmax(often("before"), often("after")) >= 0.5
cat("dropped as permanent:", sum(fixed), "of", nrow(ships), "\n")
ships <- ships[!fixed, ]

# ships per pass, for the whole map and for the narrow part of the strait
narrow <- st_bbox(st_transform(st_as_sfc(st_bbox(c(xmin = 55.95, ymin = 26.12, xmax = 56.95, ymax = 26.9),
                                                 crs = 4326)), 3857))
ships$narrow <- ships$x > narrow["xmin"] & ships$x < narrow["xmax"] & ships$y > narrow["ymin"] & ships$y < narrow["ymax"]
days$whole_map <- as.vector(table(factor(ships$date, days$date)))
days$narrow_part <- as.vector(tapply(ships$narrow, factor(ships$date, days$date), sum, default = 0))
write.csv(days, "output/hormuz/hormuz_radar_counts.csv", row.names = FALSE)
print(aggregate(cbind(whole_map, narrow_part) ~ period, days, function(v) round(c(mean = mean(v), min = min(v), max = max(v)), 1)))
print(aggregate(cbind(whole_map, narrow_part) ~ period + satellite, days, mean))

# where most passes in both periods have data, on a grid of about 3 km
cells <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857", resolution = 3000 * 1.12)
cover_of <- function(p) {
  f <- sub("csv$", "tif", files[basename(files) %in% paste0(days$date[days$period == p], ".csv")])
  Reduce(`+`, lapply(f, function(f) resample(rast(f), cells, method = "near") > 0)) / length(f)
}
seen <- min(cover_of("before"), cover_of("after"), na.rm = TRUE) >= 0.8
# average ships per pass in hexagons of 9 square km, the area of a 3 km square
hex <- st_sf(geometry = st_make_grid(frame, cellsize = 3000 * 1.12 * sqrt(2 / sqrt(3)), square = FALSE))
mid <- st_coordinates(st_centroid(st_geometry(hex)))
# hexagons on the edge can be centered outside the map; test the nearest point inside it
mid[, 1] <- pmin(pmax(mid[, 1], bb["xmin"] + 1), bb["xmax"] - 1)
mid[, 2] <- pmin(pmax(mid[, 2], bb["ymin"] + 1), bb["ymax"] - 1)
hex <- hex[extract(seen, mid)[, 1] %in% TRUE, ]
pts <- st_as_sf(ships, coords = c("x", "y"), crs = 3857)
for (p in c("before", "after")) hex[[p]] <- lengths(st_intersects(hex, pts[pts$period == p, ])) / n_pass[[p]]
hex$change <- hex$after - hex$before
top <- unname(quantile(c(hex$before, hex$after), 0.995))
swing <- unname(quantile(abs(hex$change), 0.99))

port <- places[places$type == "port", ]
island <- places[places$type == "island", ]
draw_hex <- function(column, scale, title, file) {
  p <- ggplot() +
    annotate("rect", xmin = bb["xmin"], xmax = bb["xmax"], ymin = bb["ymin"], ymax = bb["ymax"], fill = "#8d99a6") +
    geom_sf(data = hex, aes(fill = .data[[column]], color = .data[[column]]), linewidth = 0.1) + scale +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    halo(data = port, mapping = aes(x, y + 8300, label = name, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    halo(data = island, mapping = aes(x, y, label = name), size = city_size) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    water_label(water_names) +
    annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500,
             ymin = bar$y - 500, ymax = bar$y + 2500, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2000,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 6000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = title) +
    map_theme +
    theme(legend.key.width = unit(1.8, "cm"))
  save_map(file.path("output/hormuz", file), p)
}
count_scale <- scale_fill_gradientn(name = "Ships per pass, in 9 sq km", aesthetics = c("fill", "color"), limits = c(0, top), oob = scales::squish,
                                    transform = "sqrt", colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))
change_scale <- scale_fill_gradient2(name = "Change in ships per pass", aesthetics = c("fill", "color"), limits = c(-swing, swing), oob = scales::squish,
                                     low = "#b2182b", mid = "#f7f7f7", high = "#2166ac")
draw_hex("before", count_scale, "Strait of Hormuz: ships in the six months before the war", "hormuz_ships_before.png")
draw_hex("after", count_scale, "Strait of Hormuz: ships in the six months after the war began", "hormuz_ships_after.png")
draw_hex("change", change_scale, "Strait of Hormuz: fewer ships (red), more ships (blue)", "hormuz_ships_change.png")
cat("maps done\n")
