# Panama Canal: elevation (water depth and land height) and ship signals, at the same scale as
# the other places, and an elevation close-up of the canal itself, with its locks
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

dir.create("data-raw", showWarnings = FALSE)
dir.create("output/panama", showWarnings = FALSE, recursive = TRUE)
area <- ext(-81.4, -78, 7.9, 10.2)   # everything is downloaded for this area

# coastline: GSHHG 2.3.7, full resolution; it has the canal and Gatun Lake
gpkg <- "data-raw/panama_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"
  if (!file.exists(zip)) {
    options(timeout = 900)
    download.file("https://www.soest.hawaii.edu/pwessel/gshhg/gshhg-shp-2.3.7.zip", zip, mode = "wb")
  }
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = -81.6, ymin = 7.7, xmax = -77.8, ymax = 10.4), crs = 4326))
  st_read(paste0("/vsizip/", zip, "/GSHHS_shp/f/GSHHS_f_L1.shp"), quiet = TRUE,
          wkt_filter = st_as_text(box)) |>
    st_geometry() |> st_make_valid() |> st_intersection(box) |>
    st_write(gpkg, quiet = TRUE)
  sf_use_s2(s2)
}
land <- st_transform(st_read(gpkg, quiet = TRUE), 3857)

# the narrow parts of the canal, about 200 to 300 m wide, are drawn as a line so they show
to_box <- function(x1, y1, x2, y2) {
  st_transform(st_as_sfc(st_bbox(c(xmin = x1, ymin = y1, xmax = x2, ymax = y2), crs = 4326)), 3857)
}
near_canal <- c(to_box(-79.72, 8.915, -79.555, 9.125), to_box(-79.945, 9.25, -79.905, 9.32))
water <- st_difference(near_canal, st_union(land))
open_water <- st_buffer(water, -330)   # what is left is water over 660 m wide
canal <- st_difference(water, st_union(st_buffer(open_water, 430))) |> st_cast("MULTIPOLYGON") |> st_cast("POLYGON")
canal <- canal[as.numeric(st_area(canal)) > 5e5]   # leaves out scraps

# land height: Copernicus GLO-90, about 90 m; squares with no land have no tile
land_tif <- "data-raw/panama_land.tif"
if (!file.exists(land_tif)) {
  tiles <- expand.grid(w = 79:82, n = 7:10)
  name <- sprintf("Copernicus_DSM_COG_30_N%02d_00_W%03d_00_DEM", tiles$n, tiles$w)
  exists <- name %in% readLines("https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt")
  url <- sprintf("/vsicurl/https://copernicus-dem-90m.s3.amazonaws.com/%s/%s.tif", name, name)[exists]
  crop(merge(sprc(lapply(url, rast))), area, filename = land_tif)
}

# water depth: NOAA ETOPO 2022, about 450 m, averaged twice over about 2 km to remove grid noise
depth_tif <- "data-raw/panama_depth.tif"
if (!file.exists(depth_tif)) {
  # the whole tile, 23 MB; reading part of it over the web fails when NOAA's server is busy
  tile <- "data-raw/ETOPO_2022_v1_15s_N15W090_surface.tif"
  if (!file.exists(tile)) {
    options(timeout = 900)
    download.file(paste0("https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/",
                         "15s_surface_elev_gtif/", basename(tile)), tile, mode = "wb")
  }
  crop(rast(tile), area, filename = depth_tif)
}
seabed <- rast(depth_tif)
# ETOPO has false holes in the Gulf of Panama, up to 929 m where the water is about 9 m deep. On the
# Pacific side the map uses the shallower of ETOPO and GMRT (gmrt.org), a second free depth map
gmrt_tif <- "data-raw/panama_depth_gmrt.tif"
if (!file.exists(gmrt_tif)) {
  download.file(paste0("https://www.gmrt.org/services/GridServer?minlongitude=-81.4&maxlongitude=-78",
                       "&minlatitude=7.9&maxlatitude=10.2&format=geotiff&resolution=med&layer=topo"), gmrt_tif, mode = "wb")
}
gmrt <- project(rast(gmrt_tif), seabed, method = "average")
seabed <- ifel(init(seabed, "y") < 9.1 & seabed < 0, max(seabed, min(gmrt, -1)), seabed)
seabed <- ifel(seabed < 0, -seabed, NA)
for (i in 1:2) seabed <- focal(seabed, w = 5, fun = "mean", na.rm = TRUE)
# Gatun Lake is about 26 m above the sea, so ETOPO has no depth there; it is drawn as 0-50 m
inland <- to_box(-80.12, 8.97, -79.6, 9.29)

# ship signals: World Bank / IMF, commercial ships, 2015 to early 2021
signal_tif <- "data-raw/density_panama.tif"
if (!file.exists(signal_tif)) {
  zip <- "data-raw/shipdensity_commercial.zip"
  if (!file.exists(zip)) {
    options(timeout = 1800)
    download.file("https://datacatalogfiles.worldbank.org/ddh-published/0037580/DR0045405/shipdensity_commercial_.zip",
                  zip, mode = "wb")
  }
  # read straight from the zip, which takes about two minutes
  crop(rast(paste0("/vsizip/", zip, "/ShipDensity_Commercial1.tif")), area, filename = signal_tif)
}
# for the ship signals, a strip of land 1 km wide on each side of the canal is left clear, or they would be hidden
strip <- st_union(st_buffer(canal, 1000))

# land colors: classic atlas tints (Wikipedia topographic map colors)
land_cols <- colorRamp(c("#acd0a5", "#94bf8b", "#a8c68f", "#bdcc96", "#d1d7ab", "#e1e4b5",
                         "#efebc0", "#e8e1b6", "#ded6a3", "#d3ca9d", "#cab982", "#c3a76b",
                         "#b9985a", "#aa8753"))

# land picture and water depths for one map frame, on a grid 2200 cells across
layers <- function(frame) {
  bb <- st_bbox(frame)
  grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
               resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)
  elev <- project(rast(land_tif), grid, method = "bilinear")
  # hill shading, lit from the northwest
  shade <- shade(terrain(elev * 2, "slope", unit = "radians"),
                 terrain(elev * 2, "aspect", unit = "radians"), angle = 45, direction = 315)
  shade <- values(shade)[, 1] / sin(pi / 4)
  shade[is.na(shade)] <- 1
  shade <- pmin(pmax(0.35 + 0.65 * shade, 0.35), 1.12)
  height <- pmin(pmax(values(elev)[, 1], 0), 3500) / 3500   # same top on every map
  height[is.na(height)] <- 0
  land_img <- rgb(pmin(land_cols(sqrt(height)) * shade, 255), maxColorValue = 255)
  land_img[is.na(values(rasterize(vect(land), grid))[, 1])] <- NA

  depth <- project(seabed, grid, method = "cubicspline")
  depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
  depth <- ifel(!is.na(rasterize(vect(inland), grid)), 0, depth)
  depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))
  # log scale, with the ends capped
  signals <- project(rast(signal_tif), grid, method = "bilinear")
  signals <- setNames(as.data.frame(signals, xy = TRUE, na.rm = FALSE), c("x", "y", "value"))
  signals$value <- log10(pmax(signals$value, 1, na.rm = TRUE))
  cap <- quantile(signals$value[signals$value > 0], c(0.45, 0.998))
  signals$value <- pmin(pmax(signals$value, cap[1]), cap[2])

  land_open <- land_img
  land_open[!is.na(values(rasterize(vect(strip), grid))[, 1])] <- NA
  to_matrix <- function(img) as.raster(matrix(img, nrow = nrow(grid), byrow = TRUE))
  list(bb = bb, land_img = to_matrix(land_img), land_open = to_matrix(land_open), depth = depth,
       signals = signals, cap = unname(cap))
}

# lon/lat columns to Web Mercator x/y
add_xy <- function(d) {
  xy <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 3857))
  cbind(d, x = xy[, 1], y = xy[, 2])
}

# insets: southern Mexico to Colombia for the wide map, and the wide map's area for the close-up
zip <- "data-raw/ne_10m_admin_0_countries.zip"
if (!file.exists(zip)) {
  download.file("https://naciscdn.org/naturalearth/10m/cultural/ne_10m_admin_0_countries.zip", zip, mode = "wb")
}
countries <- st_read(paste0("/vsizip/", zip), quiet = TRUE) |>
  st_make_valid() |> st_crop(c(xmin = -140, ymin = -40, xmax = -20, ymax = 65)) |> st_transform(3857)
make_inset <- function(shapes, view, box, names, edge) {
  view <- st_bbox(view)
  names <- add_xy(names)
  names$name <- sub("|", "\n", names$name, fixed = TRUE)
  ggplot() +
    geom_sf(data = shapes, fill = "#efebc0", color = edge, linewidth = 0.2) +
    geom_sf(data = box, fill = NA, color = "#c0392b", linewidth = 0.9) +
    geom_text(data = names, aes(x, y, label = name, color = type,
                                fontface = ifelse(type == "water", "italic", "bold")), size = inset_size, lineheight = 0.9) +
    scale_color_manual(values = c(land = "grey30", water = "#2b5d8a"), guide = "none") +
    coord_sf(crs = 3857, xlim = view[c("xmin", "xmax")], ylim = view[c("ymin", "ymax")], expand = FALSE) +
    theme_void() +
    theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
          panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
}

# places: dx and dy move a name off its dot, as shares of the map's height
# bar: scale bar start (lon, lat) and its marks in km; inset_wide: share of the map's width
draw <- function(file, title, frame, places, names, bar, bar_km, inset, inset_wide, beacons = FALSE) {
  l <- layers(frame)
  bb <- l$bb
  high <- unname(bb["ymax"] - bb["ymin"])
  wide <- unname(bb["xmax"] - bb["xmin"])
  places <- add_xy(places)
  names <- add_xy(names)
  bar <- add_xy(data.frame(lon = bar[1], lat = bar[2]))
  bar_x <- bar$x + bar_km * 1000 / cos(bar$lat * pi / 180)   # Mercator stretches distance by 1/cos(latitude)
  u <- high / 300
  ratio <- inset$coordinates$limits
  ratio <- diff(ratio$y) / diff(ratio$x)
  picture <- function(img) annotation_raster(img, bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"])
  base <- if (beacons) list(
    geom_raster(data = l$signals, aes(x, y, fill = value)),
    scale_fill_gradientn(name = "Ship signals", limits = l$cap, breaks = l$cap, labels = c("few", "many"),
                         colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2")),
    picture(l$land_open),
    geom_sf(data = st_difference(st_union(land), strip), fill = NA, color = "grey35", linewidth = 0.15)
  ) else list(
    geom_raster(data = l$depth, aes(x, y, fill = value)),
    depth_scale(),
    picture(l$land_img),
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15),
    geom_sf(data = canal, fill = "grey20", color = "grey20", linewidth = 1.3),
    geom_sf(data = st_buffer(open_water, 325), fill = "#b9d9ee", color = NA),   # open ends where it meets lake and sea
    geom_sf(data = canal, fill = "#b9d9ee", color = "#b9d9ee", linewidth = 0.6))
  p <- ggplot() +
    base +
    geom_point(data = places, aes(x, y, shape = type), color = "black", fill = "white", size = 2.6, stroke = 1.2) +
    scale_shape_manual(values = c(city = 16, lock = 22, none = NA), guide = "none") +
    halo(data = places, mapping = aes(x + dx * high, y + dy * high, label = name, hjust = hjust), size = city_size,
         force = 0, force_pull = 0) +
    halo(data = names[names$type == "land", ], mapping = aes(x, y, label = name), size = land_size, color = "grey25",
         force = 0, force_pull = 0) +
    ggrepel::geom_text_repel(data = names[names$type == "water", ], aes(x, y, label = name), size = land_size,
                             color = "#1b4a75", fontface = "bold.italic", bg.color = "white", bg.r = 0.15,
                             force = 0, force_pull = 0, seed = 1) +
    # scale bar, with white edges so it reads over dark water
    annotate("rect", xmin = bar_x[1] - u / 2, xmax = bar_x[3] + u / 2, ymin = bar$y - u / 2, ymax = bar$y + 2.5 * u,
             fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2 * u,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 7.5 * u, label = paste0(bar_km, c("", "", " km")), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), bb["xmin"] + 3 * u, bb["xmin"] + 3 * u + inset_wide * wide,
                      bb["ymin"] + 3 * u, bb["ymin"] + 3 * u + inset_wide * wide * ratio) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = title) +
    map_theme +
    theme(legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"))
  save_map(file, p)
}

wide_frame <- to_box(-81.25, 8.03, -78.1, 10.068)
close_frame <- to_box(-80.24, 8.81, -79.24, 9.458)

for (version in c("elevation", "shipping_beacons")) {
  draw(sprintf("output/panama/panama_%s.png", version), "Panama Canal", wide_frame, beacons = version == "shipping_beacons",
     places = read.csv(text = "
name,lon,lat,type,hjust,dx,dy
Colón,-79.90,9.36,city,0,0.02,0.012
Panama City,-79.53,8.97,city,0,0.02,0.014
Gatun Lake,-79.98,9.12,none,1,-0.03,0
"),
     names = read.csv(text = "
name,lon,lat,type
PANAMA,-78.75,9.2,land
Caribbean Sea,-80.55,9.65,water
Pacific Ocean,-79.75,8.35,water
"),
     bar = c(-78.85, 8.1), bar_km = c(0, 25, 50), inset_wide = 0.3,
     inset = make_inset(countries, to_box(-102.5, -2.5, -65.8, 23.5), wide_frame, read.csv(text = "
name,lon,lat,type
MEXICO,-97.2,18.3,land
COLOMBIA,-72.7,3.8,land
Caribbean|Sea,-77.5,15.2,water
Pacific|Ocean,-91.5,6.5,water
"), "grey40"))
}

# lock positions are from OpenStreetMap
draw("output/panama/panama_canal_closeup.png", "Panama Canal: Locks and Lake", close_frame,
     places = read.csv(text = "
name,lon,lat,type,hjust,dx,dy
Colón,-79.90,9.36,city,0,0.02,0.012
Panama City,-79.53,8.97,city,0,0.02,0.014
Gatun Locks,-79.9226,9.2737,lock,1,-0.03,0.01
Pedro Miguel Locks,-79.6126,9.0166,lock,0,0.03,0.02
Miraflores Locks,-79.5916,8.9965,lock,1,-0.04,-0.025
Culebra Cut,-79.65,9.052,none,0,0.03,0.02
"),
     names = read.csv(text = "
name,lon,lat,type
Gatun Lake,-79.89,9.215,water
Caribbean Sea,-80.08,9.39,water
Pacific Ocean,-79.4,8.86,water
"),
     bar = c(-79.52, 9.41), bar_km = c(0, 10, 20), inset_wide = 0.27,
     inset = make_inset(land, wide_frame, close_frame, read.csv(text = "
name,lon,lat,type
PANAMA,-80.65,8.6,land
Caribbean Sea,-80.4,9.75,water
"), "#2b5d8a"))
