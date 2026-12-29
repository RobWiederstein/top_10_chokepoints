# Suez Canal close-up, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/suez", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = 30.75, ymin = 29.63, xmax = 34.15, ymax = 31.55), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, full resolution; it includes the canal
gpkg <- "data-raw/suez_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 30.5, ymin = 29.4, xmax = 34.4, ymax = 31.8), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# the canal is about 200 m wide, less than a pixel in a blog post, so it is drawn as a line:
# the water near the canal that is under about 1 km wide
near_canal <- st_bbox(c(xmin = 32.28, ymin = 29.93, xmax = 32.62, ymax = 31.27), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
water <- st_difference(near_canal, st_union(land))
wide <- st_buffer(water, -600)
canal <- st_cast(st_difference(water, st_buffer(wide, 700)), "POLYGON")
tall <- sapply(canal, function(g) diff(st_bbox(g)[c("ymin", "ymax")]))
canal <- canal[tall > 8000]   # leaves out scraps along the lake shores and harbors
# the second channel, opened in 2015, is newer than the coastline file:
# traced from a Sentinel-2 photo of December 13, 2026
channel <- read.csv(text = "
lon,lat
32.340,30.731
32.348,30.719
32.353,30.703
32.352,30.686
32.348,30.669
32.342,30.648
32.337,30.627
32.332,30.607
32.331,30.593
32.333,30.575
32.337,30.558
32.341,30.534
32.345,30.513
32.349,30.493
32.353,30.468
32.356,30.448
32.360,30.427
32.361,30.420
")
channel <- st_transform(st_sfc(st_linestring(as.matrix(channel)), crs = 4326), 3857)

# land height: Copernicus GLO-90, about 90 m; squares with no land have no tile
tif <- "data-raw/suez_land.tif"
if (!file.exists(tif)) {
  tiles <- expand.grid(e = 30:34, n = 29:31)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_E%03d_00_DEM", tiles$n, tiles$e)
  exists <- name %in% readLines("https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt")
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)[exists]
  crop(merge(sprc(lapply(url, rast))), ext(30.7, 34.2, 29.55, 31.65), filename = tif)
}
elev <- project(rast(tif), grid, method = "bilinear")
# hill shading, lit from the northwest
shade <- shade(terrain(elev * 2, "slope", unit = "radians"),
               terrain(elev * 2, "aspect", unit = "radians"), angle = 45, direction = 315)
shade <- values(shade)[, 1] / sin(pi / 4)
shade[is.na(shade)] <- 1
shade <- pmin(pmax(0.35 + 0.65 * shade, 0.35), 1.12)

# land colors: classic atlas tints (Wikipedia topographic map colors)
land_cols <- colorRamp(c("#acd0a5", "#94bf8b", "#a8c68f", "#bdcc96", "#d1d7ab", "#e1e4b5",
                         "#efebc0", "#e8e1b6", "#ded6a3", "#d3ca9d", "#cab982", "#c3a76b",
                         "#b9985a", "#aa8753"))
height <- pmin(pmax(values(elev)[, 1], 0), 3500) / 3500   # same top on every map
height[is.na(height)] <- 0
land_img <- rgb(pmin(land_cols(sqrt(height)) * shade, 255), maxColorValue = 255)
land_img[!values(is_land)[, 1]] <- NA
land_img <- matrix(land_img, nrow = nrow(grid), byrow = TRUE)
# for the ship signals, a strip of land 1 km wide on each side of the canal is left clear, or they would be hidden
strip <- st_buffer(c(st_geometry(canal), channel), 1000)
in_strip <- !is.na(rasterize(vect(strip), grid))
land_open <- land_img
land_open[matrix(values(in_strip)[, 1], nrow = nrow(grid), byrow = TRUE)] <- NA

# water depth: NOAA ETOPO 2022, about 450 m, averaged twice over about 2 km to remove grid noise
tif <- "data-raw/suez_depth.tif"
if (!file.exists(tif)) {
  etopo <- paste0("/vsicurl/https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                  "15s_surface_elev_gtif/ETOPO_2022_v1_15s_", c("N30E030", "N45E030"), "_surface.tif")
  area <- ext(30.7, 34.2, 29.55, 31.65)
  merge(sprc(lapply(etopo, function(f) crop(rast(f), area))), filename = tif)
}
seabed <- rast(tif)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
depth <- project(seabed, grid, method = "cubicspline")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
# ETOPO has false holes, up to 464 m, in the coastal lagoons and the Bitter Lakes. The lagoons are
# a few meters deep and the Great Bitter Lake is 28 m at most, so nothing there is drawn deeper
lakes <- list(c(xmin = 30.7, ymin = 31.38, xmax = 31.2, ymax = 31.56),    # Burullus
              c(xmin = 31.7, ymin = 31.0, xmax = 32.6, ymax = 31.45),     # Manzala, Port Said
              c(xmin = 32.6, ymin = 31.0, xmax = 33.6, ymax = 31.2),      # Bardawil
              c(xmin = 32.2, ymin = 30.15, xmax = 32.65, ymax = 30.65))   # Bitter Lakes, Timsah
lakes <- do.call(c, lapply(lakes, function(b) st_as_sfc(st_bbox(b, crs = 4326))))
in_lake <- !is.na(rasterize(vect(st_transform(lakes, 3857)), grid))
depth <- ifel(in_lake & depth > 28, 28, depth)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_suez.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  # read straight from the zip, which takes about two minutes
  crop(rast(paste0("/vsizip/", zip, "/ShipDensity_Commercial1.tif")), ext(30.7, 34.2, 29.55, 31.65), filename = tif)
}
signals <- project(rast(tif), grid, method = "bilinear")
signals <- setNames(as.data.frame(signals, xy = TRUE, na.rm = FALSE), c("x", "y", "value"))
signals$value <- log10(pmax(signals$value, 1, na.rm = TRUE))
cap <- quantile(signals$value[signals$value > 0], c(0.45, 0.998))
signals$value <- pmin(pmax(signals$value, cap[1]), cap[2])

# Natural Earth 1:10m, for the inset
zip <- "data-raw/ne_10m_admin_0_countries.zip"
if (!file.exists(zip)) {
  download.file("https://naciscdn.org/naturalearth/10m/cultural/ne_10m_admin_0_countries.zip", zip, mode = "wb")
}
countries <- st_read(paste0("/vsizip/", zip), quiet = TRUE)

# lon/lat columns to Web Mercator x/y
add_xy <- function(d) {
  xy <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 3857))
  cbind(d, x = xy[, 1], y = xy[, 2])
}

# names go beside their dots or lakes: dx and dy are shares of the map's height
places <- add_xy(read.csv(text = "
name,lon,lat,type,hjust,dx,dy
Port Said,32.30,31.26,port,0.5,0,0.036
Ismailia,32.27,30.60,port,1,-0.015,0
Suez,32.55,29.97,port,1,-0.015,0
Cairo,31.24,30.04,port,0.5,0,0.036
Great Bitter Lake,32.40,30.34,lake,1,-0.05,0
"))
high <- unname(bb["ymax"] - bb["ymin"])
places$label_x <- places$x + places$dx * high
places$label_y <- places$y + places$dy * high
land_names <- add_xy(data.frame(name = c("EGYPT", "SINAI"), lon = c(31.3, 33.45), lat = c(30.65, 30.75)))
# the Gulf of Suez is named on land beside it
water_names <- add_xy(data.frame(name = c("Mediterranean Sea", "Gulf of\nSuez"), lon = c(33.4, 32.1), lat = c(31.42, 29.76)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 29.75
bar <- add_xy(data.frame(lon = 30.95, lat = bar_lat))
bar_km <- c(0, 25, 50)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: the eastern Mediterranean and the Red Sea
region <- st_bbox(c(xmin = 20, ymin = 11.5, xmax = 56, ymax = 37), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
EGYPT,28.8,26.5,land
SAUDI|ARABIA,44.5,24.5,land
SUDAN,30.5,16.5,land
Mediterranean|Sea,27.3,34.2,water
Red|Sea,38.3,20.3,water
"))
region_labels$name <- sub("|", "\n", region_labels$name, fixed = TRUE)
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = 10, ymin = 0, xmax = 65, ymax = 48)), 3857),
          fill = "#efebc0", color = "grey40", linewidth = 0.2) +
  geom_sf(data = frame, fill = NA, color = "#c0392b", linewidth = 0.8) +
  geom_text(data = region_labels, aes(x, y, label = name, color = type,
                                      fontface = ifelse(type == "water", "italic", "bold")), size = inset_size,
            lineheight = 0.9) +
  scale_color_manual(values = c(land = "grey30", water = "#2b5d8a"), guide = "none") +
  coord_sf(crs = 3857, xlim = region[c("xmin", "xmax")], ylim = region[c("ymin", "ymax")], expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
corner <- add_xy(data.frame(lon = c(33.03, 34.12), lat = c(29.655, 30.375)))

port <- places[places$type == "port", ]

version_layers <- list(
  elevation = list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale(),
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]),
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15),
    # the canal in the 0-50 m blue (it is about 24 m deep), with a dark edge
    geom_sf(data = canal, fill = "grey20", color = "grey20", linewidth = 1.5),
    geom_sf(data = channel, color = "grey20", linewidth = 1.7),
    geom_sf(data = st_buffer(wide, 580), fill = "#b9d9ee", color = NA),   # open ends where it meets lakes and sea
    geom_sf(data = canal, fill = "#b9d9ee", color = "#b9d9ee", linewidth = 0.6),
    geom_sf(data = channel, color = "#b9d9ee", linewidth = 0.8)),
  shipping_beacons = list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2")),
    annotation_raster(as.raster(land_open), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]),
    geom_sf(data = st_difference(st_union(land), st_union(strip)), fill = NA, color = "grey35", linewidth = 0.15)))

draw <- function(version) {
  p <- ggplot() +
    version_layers[[version]] +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    halo(data = places, mapping = aes(label_x, label_y, label = name, hjust = hjust), size = city_size,
         force = 0, force_pull = 0) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    water_label(water_names) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500,
             ymin = bar$y - 500, ymax = bar$y + 2700, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2200,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 7000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = "Suez Canal") +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  save_map(sprintf("output/suez/suez_%s.png", version), p)
}
for (version in names(version_layers)) draw(version)
