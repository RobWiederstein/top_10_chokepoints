# Strait of Gibraltar close-up, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/gibraltar", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = -7.4, ymin = 35, xmax = -3.85, ymax = 36.885), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, full resolution
gpkg <- "data-raw/gibraltar_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = -7.7, ymin = 34.7, xmax = -3.5, ymax = 37.2), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# land height: Copernicus GLO-90, about 90 m; squares with no land have no tile
tif <- "data-raw/gibraltar_land.tif"
if (!file.exists(tif)) {
  tiles <- expand.grid(w = 4:8, n = 34:37)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_W%03d_00_DEM", tiles$n, tiles$w)
  exists <- name %in% readLines("https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt")
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)[exists]
  crop(merge(sprc(lapply(url, rast))), ext(-7.55, -3.7, 34.85, 37.05), filename = tif)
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
tif <- "data-raw/gibraltar_depth.tif"
if (!file.exists(tif)) {
  # the whole tile; reading part of it over the web fails when NOAA's server is busy
  tile <- "data-raw/ETOPO_2022_v1_15s_N45W015_surface.tif"
  if (!file.exists(tile)) {
    options(timeout = 900)
    download.file(paste0("https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                         "15s_surface_elev_gtif/", basename(tile)), tile, mode = "wb")
  }
  crop(rast(tile), ext(-7.55, -3.7, 34.85, 37.05), filename = tif)
}
seabed <- rast(tif)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
depth <- project(seabed, grid, method = "cubicspline")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_gibraltar.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  # read straight from the zip, which takes about two minutes
  crop(rast(paste0("/vsizip/", zip, "/ShipDensity_Commercial1.tif")), ext(-7.55, -3.7, 34.85, 37.05), filename = tif)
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

# names go beside their dots: dx and dy are shares of the map's height
places <- add_xy(read.csv(text = "
name,lon,lat,type,hjust,dx,dy
Gibraltar,-5.35,36.14,port,0,0.018,0.012
Ceuta,-5.31,35.89,port,0,0.018,-0.012
Tangier,-5.81,35.78,port,1,-0.018,-0.015
Cádiz,-6.29,36.53,port,1,-0.018,0
Málaga,-4.42,36.72,port,1,-0.018,0.012
"))
high <- unname(bb["ymax"] - bb["ymin"])
places$label_x <- places$x + places$dx * high
places$label_y <- places$y + places$dy * high
water_names <- add_xy(data.frame(name = c("Atlantic\nOcean", "Strait of\nGibraltar", "Alboran\nSea"),   # the strait's name is on land beside it
                                 lon = c(-6.85, -5.72, -4.4), lat = c(35.6, 36.3, 35.95)))
land_names <- add_xy(data.frame(name = c("SPAIN", "MOROCCO"), lon = c(-5.15, -5.6), lat = c(36.62, 35.3)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 35.08
bar <- add_xy(data.frame(lon = -7.28, lat = bar_lat))
bar_km <- c(0, 25, 50)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# the ends of the strait: International Hydrographic Organization, Limits of Oceans and Seas, 1953
# (https://epic.awi.de/id/eprint/29772/1/IHO1953a.pdf, page 16): Cape Trafalgar to Cape Spartel,
# and Europa Point (Gibraltar) to Punta Almina (Ceuta)
limits <- add_xy(data.frame(line = c("west", "west", "east", "east"), lon = c(-6.035, -5.923, -5.345, -5.279),
                            lat = c(36.183, 35.792, 36.109, 35.900)))

# inset: the Mediterranean, with the Suez Canal at its other end
region <- st_bbox(c(xmin = -14, ymin = 26.5, xmax = 41, ymax = 47.5), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
SPAIN,-3.8,40.2,land
MOROCCO,-6.2,31.7,land
ALGERIA,6,29,land
ITALY,12.4,43.3,land
EGYPT,27.6,28.6,land
TURKEY,33,39.2,land
Mediterranean Sea,17.5,34.9,water
Suez|Canal,36.8,30.6,water
"))
region_labels$name <- sub("|", "\n", region_labels$name, fixed = TRUE)
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = -25, ymin = 15, xmax = 50, ymax = 60)), 3857),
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
corner <- add_xy(data.frame(lon = c(-5.14, -3.87), lat = c(35.02, 35.51)))

port <- places[places$type == "port", ]

sea <- list(
  elevation = list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale()),
  shipping_beacons = list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))))

draw <- function(version, title = "Strait of Gibraltar") {
  p <- ggplot() +
    sea[[version]] +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_path(data = limits, aes(x, y, group = line), color = "white", linewidth = 1.6) +
    geom_path(data = limits, aes(x, y, group = line), color = "#c0392b", linewidth = 0.9, linetype = "22") +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    halo(data = places, mapping = aes(label_x, label_y, label = name, hjust = hjust), size = city_size,
         force = 0, force_pull = 0) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    ggrepel::geom_text_repel(data = water_names, aes(x, y, label = name), size = land_size, color = "#1b4a75",
                             fontface = "bold.italic", bg.color = "white", bg.r = 0.15, lineheight = 0.9,
                             force = 0, force_pull = 0, seed = 1) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500,
             ymin = bar$y - 500, ymax = bar$y + 2700, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2200,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 7000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = title) +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  save_map(sprintf("output/gibraltar/gibraltar_%s.png", version), p)
}
for (version in names(sea)) draw(version)
