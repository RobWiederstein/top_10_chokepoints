# Strait of Hormuz close-up, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/hormuz", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator to match the tiles
frame <- st_bbox(c(xmin = 54.75, ymin = 25.6, xmax = 57.9, ymax = 27.45), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, full resolution
gpkg <- "data-raw/hormuz_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 54.5, ymin = 25.4, xmax = 58.1, ymax = 27.7), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# land height: Copernicus GLO-90, about 90 m
tif <- "data-raw/hormuz_land.tif"
if (!file.exists(tif)) {
  tiles <- expand.grid(e = 54:57, n = 25:27)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_E%03d_00_DEM", tiles$n, tiles$e)
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)
  crop(merge(sprc(lapply(url, rast))), ext(54.7, 57.95, 25.55, 27.5), filename = tif)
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

# water depth: NOAA ETOPO 2022, about 450 m, averaged twice over about 2 km to remove grid noise
tif <- "data-raw/hormuz_depth.tif"
if (!file.exists(tif)) {
  etopo <- paste0("/vsicurl/https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                  "15s_surface_elev_gtif/ETOPO_2022_v1_15s_N30E045_surface.tif")
  crop(rast(etopo), ext(54.7, 57.95, 25.55, 27.5), filename = tif)
}
seabed <- rast(tif)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
depth <- project(seabed, grid, method = "cubicspline")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_hormuz.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  big <- "data-raw/ShipDensity_Commercial1.tif"   # 13 GB, removed again below
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  unzip(zip, basename(big), exdir = "data-raw")
  crop(rast(big), ext(54.7, 57.95, 25.55, 27.5), filename = tif)
  unlink(big)
}
signals <- project(rast(tif), grid, method = "bilinear")
signals <- setNames(as.data.frame(signals, xy = TRUE, na.rm = FALSE), c("x", "y", "value"))
signals$value <- log10(pmax(signals$value, 1, na.rm = TRUE))
cap <- quantile(signals$value[signals$value > 0], c(0.45, 0.998))
signals$value <- pmin(pmax(signals$value, cap[1]), cap[2])

# Natural Earth 1:10m
read_ne <- function(name) {
  zip <- paste0("data-raw/", name, ".zip")
  if (!file.exists(zip)) {
    download.file(paste0("https://naciscdn.org/naturalearth/10m/cultural/", name, ".zip"),
                  zip, mode = "wb")
  }
  st_read(paste0("/vsizip/", zip), quiet = TRUE)
}
countries <- read_ne("ne_10m_admin_0_countries")
borders <- read_ne("ne_10m_admin_0_boundary_lines_land") |>
  st_geometry() |> st_transform(3857) |> st_intersection(frame) |> st_intersection(st_union(land))

# lon/lat columns to Web Mercator x/y
add_xy <- function(d) {
  xy <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 3857))
  cbind(d, x = xy[, 1], y = xy[, 2])
}

places <- add_xy(read.csv(text = "
name,lon,lat,type
Bandar Abbas,56.27,27.18,port
Khasab,56.25,26.18,port
Bandar Lengeh,54.884,26.558,port
Saqr Port,56.055,25.975,port
Qeshm,55.90,26.80,island
Hormuz,56.46,27.06,island
Larak,56.36,26.86,island
Abu Musa,55.03,25.87,island
Greater Tunb,55.30,26.26,island
Lesser Tunb,55.15,26.24,island
"))

# labels are centered over their dots, except one that would run off the left edge
places$hjust <- ifelse(places$name == "Bandar Lengeh", 0.2, 0.5)

land_names <- add_xy(data.frame(name = c("IRAN", "OMAN"), lon = c(55.35, 56.31), lat = c(27.12, 25.89)))
water_names <- add_xy(data.frame(name = c("Persian\nGulf", "Gulf of\nOman"), lon = c(55.55, 56.95), lat = c(26.02, 25.98)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 25.68
bar <- add_xy(data.frame(lon = 56.75, lat = bar_lat))
bar_km <- c(0, 25, 50)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: the whole Persian Gulf
region <- st_bbox(c(xmin = 46, ymin = 22.5, xmax = 61, ymax = 31), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
IRAN,54.5,29.6,land
SAUDI|ARABIA,48.6,24.4,land
UAE,54.3,23.6,land
OMAN,57.3,23.1,land
Persian|Gulf,51.6,27.0,water
Gulf of|Oman,59.3,24.6,water
"))
region_labels$name <- sub("|", "\n", region_labels$name, fixed = TRUE)

inset <- ggplot() +
  geom_sf(data = st_transform(countries, 3857), fill = "#efebc0", color = "grey40",
          linewidth = 0.2) +
  geom_sf(data = frame, fill = NA, color = "#c0392b", linewidth = 0.8) +
  geom_text(data = region_labels, aes(x, y, label = name, color = type,
                                      fontface = ifelse(type == "water", "italic", "bold")),
            size = inset_size, lineheight = 0.9) +
  scale_color_manual(values = c(land = "grey30", water = "#2b5d8a"), guide = "none") +
  coord_sf(crs = 3857, xlim = region[c("xmin", "xmax")], ylim = region[c("ymin", "ymax")],
           expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))

corner <- add_xy(data.frame(lon = c(56.86, 57.87), lat = c(26.85, 27.43)))

draw <- function(version) {
  still <- list(force = 0, force_pull = 0)
  sea <- if (version == "signals") list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))
  ) else list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale())
  port <- places[places$type == "port", ]
  island <- places[places$type == "island", ]

  p <- ggplot() +
    sea +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    # city names sit a fixed 8.3 km above their dots
    do.call(halo, c(list(data = port, mapping = aes(x, y + 8300, label = name, hjust = hjust), size = city_size), still)) +
    halo(data = island, mapping = aes(x, y, label = name), size = city_size) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    water_label(water_names) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500,
             ymin = bar$y - 500, ymax = bar$y + 2500, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2000,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    do.call(halo, c(list(data = data.frame(x = bar_x, y = bar$y + 6000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
                         mapping = aes(x, y, label = label, hjust = hjust), size = city_size), still)) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = "Strait of Hormuz") +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  file <- c(depth = "hormuz_elevation.png", signals = "hormuz_shipping_beacons.png")[version]
  save_map(file.path("output/hormuz", file), p)
}
for (version in c("depth", "signals")) draw(version)
