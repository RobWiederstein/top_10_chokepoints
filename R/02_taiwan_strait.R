# Taiwan Strait close-up, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/taiwan", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator like the Hormuz map
frame <- st_bbox(c(xmin = 115.7, ymin = 21.65, xmax = 123.7, ymax = 26.45), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, full resolution
gpkg <- "data-raw/taiwan_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 115.4, ymin = 21.4, xmax = 124, ymax = 26.8), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# land height: Copernicus GLO-90, about 90 m; squares with no land have no tile
tif <- "data-raw/taiwan_land.tif"
if (!file.exists(tif)) {
  tiles <- expand.grid(e = 115:123, n = 21:26)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_E%03d_00_DEM", tiles$n, tiles$e)
  exists <- name %in% readLines("https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt")
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)[exists]
  crop(merge(sprc(lapply(url, rast))), ext(115.6, 123.8, 21.55, 26.55), filename = tif)
}
elev <- project(rast(tif), grid, method = "bilinear")
# hill shading, lit from the northwest
shade <- shade(terrain(elev * 2, "slope", unit = "radians"),
               terrain(elev * 2, "aspect", unit = "radians"), angle = 45, direction = 315)
shade <- values(shade)[, 1] / sin(pi / 4)
shade[is.na(shade)] <- 1
shade <- pmin(pmax(0.35 + 0.65 * shade, 0.35), 1.12)

# land colors: classic atlas tints (Wikipedia topographic map colors); Taiwan's peaks reach 3,952 m
land_cols <- colorRamp(c("#acd0a5", "#94bf8b", "#a8c68f", "#bdcc96", "#d1d7ab", "#e1e4b5",
                         "#efebc0", "#e8e1b6", "#ded6a3", "#d3ca9d", "#cab982", "#c3a76b",
                         "#b9985a", "#aa8753"))
height <- pmin(pmax(values(elev)[, 1], 0), 3500) / 3500   # same top on every map
height[is.na(height)] <- 0
land_img <- rgb(pmin(land_cols(sqrt(height)) * shade, 255), maxColorValue = 255)
land_img[!values(is_land)[, 1]] <- NA
land_img <- matrix(land_img, nrow = nrow(grid), byrow = TRUE)

# water depth: NOAA ETOPO 2022, about 450 m, averaged twice over about 2 km to remove grid noise
tif <- "data-raw/taiwan_depth.tif"
if (!file.exists(tif)) {
  etopo <- paste0("/vsicurl/https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                  "15s_surface_elev_gtif/ETOPO_2022_v1_15s_", c("N30E105", "N30E120"), "_surface.tif")
  area <- ext(115.6, 123.8, 21.55, 26.55)
  merge(sprc(lapply(etopo, function(f) crop(rast(f), area))), filename = tif)
}
seabed <- rast(tif)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
depth <- project(seabed, grid, method = "cubicspline")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_taiwan.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  big <- "data-raw/ShipDensity_Commercial1.tif"   # 13 GB, removed again below
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  unzip(zip, basename(big), exdir = "data-raw")
  crop(rast(big), ext(115.6, 123.8, 21.55, 26.55), filename = tif)
  unlink(big)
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

places <- add_xy(read.csv(text = "
name,lon,lat,type
Taipei,121.56,25.04,port
Taichung,120.52,24.26,port
Kaohsiung,120.28,22.61,port
Xiamen,118.07,24.46,port
Fuzhou,119.30,26.07,port
Shantou,116.70,23.36,port
Kinmen,118.38,24.45,island
Pingtan,119.77,25.53,island
Penghu,119.60,23.57,island
"))
land_names <- add_xy(data.frame(name = c("TAIWAN", "CHINA"), lon = c(121.05, 117.3), lat = c(23.55, 25.2)))
water_names <- add_xy(data.frame(name = c("East\nChina Sea", "Pacific\nOcean", "South\nChina Sea"),
                                 lon = c(122.6, 122.7, 119), lat = c(25.95, 23.4, 22.2)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 21.85
bar <- add_xy(data.frame(lon = 121.9, lat = bar_lat))
bar_km <- c(0, 50, 100)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: East Asia
region <- st_bbox(c(xmin = 103, ymin = 12, xmax = 141, ymax = 36.5), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
CHINA,111.5,29.5,land
JAPAN,136.3,34.9,land
PHILIPPINES,132,14.2,land
South|China Sea,113.4,16.2,water
East|China Sea,125.6,29.4,water
Pacific Ocean,132.6,22,water
"))
region_labels$name <- sub("|", "\n", region_labels$name, fixed = TRUE)
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = 95, ymin = 0, xmax = 150, ymax = 48)), 3857),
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
corner <- add_xy(data.frame(lon = c(115.77, 118.05), lat = c(21.71, 23.13)))

port <- places[places$type == "port", ]
island <- places[places$type == "island", ]
rise <- unname(bb["ymax"] - bb["ymin"]) * 0.036   # city names sit a fixed distance above their dots
kinmen <- island$name == "Kinmen"              # its label goes out to sea, clear of Xiamen

sea <- list(
  elevation = list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale()),
  shipping_beacons = list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))))

draw <- function(version, title = "Taiwan Strait") {
  p <- ggplot() +
    sea[[version]] +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    halo(data = port, mapping = aes(x, y + rise, label = name), size = city_size, force = 0, force_pull = 0) +
    halo(data = island[!kinmen, ], mapping = aes(x, y, label = name), size = city_size) +
    halo(data = island[kinmen, ], mapping = aes(x + 0.8 * rise, y - 0.7 * rise, label = name), size = city_size,
         hjust = 0, force = 0, force_pull = 0) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    water_label(water_names) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - 1200, xmax = bar_x[3] + 1200,
             ymin = bar$y - 1200, ymax = bar$y + 6000, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 4800,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 15000, label = c("0", "50", "100 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = title) +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  save_map(sprintf("output/taiwan/taiwan_%s.png", version), p)
}
for (version in names(sea)) draw(version)
