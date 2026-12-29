# Bab el-Mandeb close-up, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/bab_el_mandeb", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = 41.9, ymin = 11.5, xmax = 44.85, ymax = 13.385), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, full resolution
gpkg <- "data-raw/bab_el_mandeb_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 41.6, ymin = 11.2, xmax = 45.2, ymax = 13.7), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# land height: Copernicus GLO-90, about 90 m; squares with no land have no tile
tif <- "data-raw/bab_el_mandeb_land.tif"
if (!file.exists(tif)) {
  tiles <- expand.grid(e = 41:44, n = 11:13)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_E%03d_00_DEM", tiles$n, tiles$e)
  exists <- name %in% readLines("https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt")
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)[exists]
  crop(merge(sprc(lapply(url, rast))), ext(41.75, 45, 11.35, 13.55), filename = tif)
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
tif <- "data-raw/bab_el_mandeb_depth.tif"
if (!file.exists(tif)) {
  # the whole tile; reading part of it over the web fails when NOAA's server is busy
  tile <- "data-raw/ETOPO_2022_v1_15s_N15E030_surface.tif"
  if (!file.exists(tile)) {
    options(timeout = 900)
    download.file(paste0("https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                         "15s_surface_elev_gtif/", basename(tile)), tile, mode = "wb")
  }
  crop(rast(tile), ext(41.75, 45, 11.35, 13.55), filename = tif)
}
seabed <- rast(tif)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
depth <- project(seabed, grid, method = "cubicspline")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_bab_el_mandeb.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  # read straight from the zip, which takes about two minutes
  crop(rast(paste0("/vsizip/", zip, "/ShipDensity_Commercial1.tif")), ext(41.75, 45, 11.35, 13.55), filename = tif)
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
Mocha,43.25,13.32,port,0,0.018,-0.005
Assab,42.74,13.01,port,1,-0.018,0
Djibouti City,43.145,11.595,port,0,0.018,-0.005
Perim Island,43.42,12.66,island,0,0.035,0.03
"))
high <- unname(bb["ymax"] - bb["ymin"])
places$label_x <- places$x + places$dx * high
places$label_y <- places$y + places$dy * high
water_names <- add_xy(data.frame(name = c("Red\nSea", "Bab el-Mandeb", "Gulf of\nAden"),   # the strait's name is on land beside it
                                 lon = c(43.0, 42.93, 44.0), lat = c(13.17, 12.47, 11.95)))
land_names <- add_xy(data.frame(name = c("YEMEN", "ERITREA", "DJIBOUTI", "ETHIOPIA"),
                                lon = c(43.75, 42.55, 42.7, 42.15), lat = c(13.02, 12.8, 12.05, 11.85)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 11.57
bar <- add_xy(data.frame(lon = 42.0, lat = bar_lat))
bar_km <- c(0, 25, 50)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# where the Red Sea meets the Gulf of Aden: International Hydrographic Organization, Limits of Oceans
# and Seas, 1953 (https://epic.awi.de/id/eprint/29772/1/IHO1953a.pdf, page 20): Husn Murad to Ras Siyan
limits <- add_xy(data.frame(line = "south", lon = c(43.5, 43.3333), lat = c(12.6667, 12.4833)))

# inset: the Red Sea, from the Suez Canal to the Arabian Sea
region <- st_bbox(c(xmin = 28.5, ymin = 7, xmax = 58, ymax = 32), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
EGYPT,31.8,26.5,land
SAUDI|ARABIA,45,24,land
SUDAN,32.4,16,land
ETHIOPIA,40,9.3,land
YEMEN,47.6,15.7,land
Suez Canal,36.6,30.7,water
Red|Sea,38,20.3,water
Arabian|Sea,54.1,12.4,water
"))
region_labels$name <- sub("|", "\n", region_labels$name, fixed = TRUE)
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = 20, ymin = -5, xmax = 70, ymax = 42)), 3857),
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
corner <- add_xy(data.frame(lon = c(44.05, 44.83), lat = c(12.655, 13.367)))

port <- places[places$type == "port", ]

sea <- list(
  elevation = list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale()),
  shipping_beacons = list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))))

draw <- function(version, title = "Bab el-Mandeb") {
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
  save_map(sprintf("output/bab_el_mandeb/bab_el_mandeb_%s.png", version), p)
}
for (version in names(sea)) draw(version)
