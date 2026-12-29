# South China Sea, the whole sea and so a much wider map than the others,, in two versions: elevation (water depth and land height)
# and ship signals
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/south_china_sea", showWarnings = FALSE, recursive = TRUE)

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = 99.7, ymin = 5.4, xmax = 127.34, ymax = 22.9), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, high resolution, one step below full
gpkg <- "data-raw/south_china_sea_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 95.5, ymin = 0.3, xmax = 134, ymax = 25.5), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/h/GSHHS_h_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_collection_extract("POLYGON") |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)
is_land <- !is.na(rasterize(vect(land), grid))

# land height and water depth: NOAA ETOPO 2022, about 450 m, averaged to the map's grid;
# the 90 m land heights used on the other maps would take hundreds of files at this size
tif <- "data-raw/south_china_sea_surface.tif"
if (!file.exists(tif)) {
  tiles <- paste0("data-raw/ETOPO_2022_v1_15s_", c("N15E090", "N15E105", "N15E120", "N30E090", "N30E105", "N30E120"), "_surface.tif")
  options(timeout = 900)
  for (tile in tiles[!file.exists(tiles)]) {
    download.file(paste0("https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                         "15s_surface_elev_gtif/", basename(tile)), tile, mode = "wb")
  }
  crop(vrt(tiles), ext(95.5, 134, 0.3, 25.5), filename = tif)
}
elev <- project(rast(tif), grid, method = "average")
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

depth <- ifel(elev < 0, -elev, NA)
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021;
# log scale, with the ends capped
tif <- "data-raw/density_south_china_sea.tif"
if (!file.exists(tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  # read straight from the zip, which takes about two minutes
  crop(rast(paste0("/vsizip/", zip, "/ShipDensity_Commercial1.tif")), ext(95.5, 134, 0.3, 25.5), filename = tif)
}
signals <- project(rast(tif), grid, method = "average")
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
Hong Kong,114.17,22.3,port,1,-0.018,0.012
Paracel|Islands,112,16.5,reef,1,-0.018,0
Spratly|Islands,114.4,10.4,reef,0.5,0,0.055
Scarborough|Shoal,117.76,15.15,reef,0,0.018,0
Second Thomas|Shoal,115.87,9.75,reef,0,0.018,-0.022
"))
places$name <- sub("|", "\n", places$name, fixed = TRUE)
high <- unname(bb["ymax"] - bb["ymin"])
places$label_x <- places$x + places$dx * high
places$label_y <- places$y + places$dy * high
water_names <- add_xy(data.frame(name = c("South\nChina Sea", "Pacific\nOcean"), lon = c(114.3, 125.2), lat = c(13.9, 19.6)))
land_names <- add_xy(data.frame(name = c("CHINA", "TAIWAN", "PHILIPPINES", "VIETNAM", "THAILAND", "MALAYSIA"),
                                lon = c(108, 122.7, 121.6, 107.5, 102.2, 117), lat = c(22.35, 22.4, 17.5, 13.5, 15.6, 5.95)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 5.9
bar <- add_xy(data.frame(lon = 104.4, lat = bar_lat))
bar_km <- c(0, 250, 500)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: Asia, from India to Japan
region <- st_bbox(c(xmin = 72, ymin = -12, xmax = 148, ymax = 47), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat,type
CHINA,103,34,land
INDIA,82.5,22.5,land
JAPAN,136.5,42,land
INDONESIA,113,-8.3,land
"))
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = 55, ymin = -30, xmax = 165, ymax = 65)), 3857),
          fill = "#efebc0", color = "grey40", linewidth = 0.2) +
  geom_sf(data = frame, fill = NA, color = "#c0392b", linewidth = 0.8) +
  geom_text(data = region_labels, aes(x, y, label = name), color = "grey30", fontface = "bold", size = inset_size) +
  coord_sf(crs = 3857, xlim = region[c("xmin", "xmax")], ylim = region[c("ymin", "ymax")], expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
corner <- add_xy(data.frame(lon = c(100, 106.2), lat = c(17.607, 22.62)))

port <- places[places$type == "port", ]
reef <- places[places$type == "reef", ]   # disputed; open dots, and no country named

sea <- list(
  elevation = list(
    geom_raster(data = depth, aes(x, y, fill = value)),
    depth_scale()),
  shipping_beacons = list(
    geom_raster(data = signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = unname(cap), breaks = unname(cap), labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"))))

draw <- function(version, title = "South China Sea") {
  p <- ggplot() +
    sea[[version]] +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    geom_point(data = reef, aes(x, y), shape = 21, fill = "white", color = "black", size = 2.5, stroke = 1) +
    halo(data = places, mapping = aes(label_x, label_y, label = name, hjust = hjust), size = city_size,
         lineheight = 0.9, force = 0, force_pull = 0) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    ggrepel::geom_text_repel(data = water_names, aes(x, y, label = name), size = land_size, color = "#1b4a75",
                             fontface = "bold.italic", bg.color = "white", bg.r = 0.15, lineheight = 0.9,
                             force = 0, force_pull = 0, seed = 1) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - 3300, xmax = bar_x[3] + 3300,
             ymin = bar$y - 3300, ymax = bar$y + 18000, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 14700,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 47000, label = c("0", "", "500 km"), hjust = c(0.5, 0.5, 0.5)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = title) +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  save_map(sprintf("output/south_china_sea/south_china_sea_%s.png", version), p)
}
for (version in names(sea)) draw(version)
