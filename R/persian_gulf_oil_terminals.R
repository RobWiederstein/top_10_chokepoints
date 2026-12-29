# Persian Gulf: elevation map with the ports that have oil terminals, dots sized by tanker visits
# data: UN Global Platform; IMF PortWatch ports database (https://portwatch.imf.org), yearly averages for 2019-2025
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = 46.4, ymin = 23.6, xmax = 58.0, ymax = 30.32), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, high resolution, one step below full
gpkg <- "data-raw/persian_gulf_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"   # downloaded by 01_hormuz.R
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 46, ymin = 23.2, xmax = 58.4, ymax = 30.7), crs = 4326))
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
tif <- "data-raw/persian_gulf_surface.tif"
if (!file.exists(tif)) {
  tiles <- paste0("/vsicurl/https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/15s_surface_elev_gtif/",
                  "ETOPO_2022_v1_15s_", c("N30E045", "N45E045"), "_surface.tif")
  crop(merge(sprc(lapply(tiles, function(t) crop(rast(t), ext(46, 58.4, 23.2, 30.7))))),
       ext(46, 58.4, 23.2, 30.7), filename = tif)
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

depth <- rast(tif)
depth <- ifel(depth < 0, -depth, NA)
for (i in 1:2) depth <- focal(depth, w = 5, fun = "mean", na.rm = TRUE)   # remove grid noise, as on the Hormuz map
depth <- project(depth, grid, method = "bilinear")
depth <- clamp(ifel(is.na(depth), 0, depth), lower = 0)
depth <- setNames(as.data.frame(depth, xy = TRUE), c("x", "y", "value"))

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

# ports with oil terminals, picked by hand from PortWatch's list; dx and dy move a name off its dot, as shares of
# the map's height; ports with no label sit close to one that has it
csv <- "data-raw/portwatch_ports.csv"
if (!file.exists(csv)) {
  download.file("https://portwatch.imf.org/api/download/v1/items/acc668d199d1472abaaf2467133d4ca4/csv?layers=0", csv)
}
ports <- read.csv(text = "
portid,label,hjust,dx,dy
port1341,Umm Qasr,0,0.028,0
port2479,Basrah Oil|Terminal,0,0.018,-0.026
port743,Mina Al Ahmadi,0,0.024,-0.012
port2067,,0,0,0
port2493,,0,0,0
port2217,,0,0,0
fso158,,0,0,0
port24,Jubail,1,-0.038,0.012
port526,,0,0,0
port1091,Juaymah and|Ras Tanura,1,-0.044,-0.012
port1203,Sitrah,1,-0.026,-0.012
port1090,Ras Laffan,0,0.04,0
port1342,Mesaieed,1,-0.026,0
port512,Ruwais,0.5,0,-0.052
port2236,,0,0,0
port2237,Das Island,0.5,0,0.036
port2235,,0,0,0
port744,Jebel Ali,0,0.036,-0.012
port22,Al Hamriyah,0,0.034,0.008
port2164,Kharg Island,0,0.018,0
port2478,,0,0,0
port105,Pars,0.5,0,0.036
port2165,Lavan,0.5,0,0.03
port106,Bandar Abbas,0.5,0,0.036
port107,,0,0,0
")
all_ports <- read.csv(csv, fileEncoding = "UTF-8-BOM")
ports <- merge(ports, all_ports[c("portid", "portname", "lat", "lon", "vessel_count_tanker")], by = "portid")
stopifnot(nrow(ports) == 25)
ports$label <- sub("|", "\n", ports$label, fixed = TRUE)
ports <- add_xy(ports)
high <- unname(bb["ymax"] - bb["ymin"])
ports$label_x <- ports$x + ports$dx * high
ports$label_y <- ports$y + ports$dy * high
# PortWatch shows zero tankers at some working terminals, which means not counted, so they get an open circle
counted <- ports[ports$vessel_count_tanker > 0, ]
counted <- counted[order(-counted$vessel_count_tanker), ]   # small dots on top
uncounted <- ports[ports$vessel_count_tanker == 0, ]

land_names <- add_xy(data.frame(name = c("IRAN", "IRAQ", "KUWAIT", "SAUDI ARABIA", "QATAR", "UAE", "OMAN"),
                                lon = c(54.2, 46.95, 47.3, 48.7, 51.2, 54.6, 56.75), lat = c(29.1, 30.1, 29.42, 25.6, 25.4, 23.95, 23.95)))
water_names <- add_xy(data.frame(name = c("Persian\nGulf", "Strait of\nHormuz", "Gulf of\nOman"), lon = c(51.4, 57.0, 57.35), lat = c(27.35, 26.35, 25.0)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 29.75
bar <- add_xy(data.frame(lon = 55.2, lat = bar_lat))
bar_km <- c(0, 100, 200)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: the Middle East
region <- st_bbox(c(xmin = 30, ymin = 10, xmax = 70, ymax = 42), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat
TURKEY,37.6,39
IRAN,55.5,34.5
YEMEN,47,15.7
"))
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = 20, ymin = 0, xmax = 80, ymax = 50)), 3857),
          fill = "#efebc0", color = "grey40", linewidth = 0.2) +
  geom_sf(data = frame, fill = NA, color = "#c0392b", linewidth = 0.8) +
  geom_text(data = region_labels, aes(x, y, label = name), color = "grey30", fontface = "bold", size = inset_size) +
  coord_sf(crs = 3857, xlim = region[c("xmin", "xmax")], ylim = region[c("ymin", "ymax")], expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
corner <- add_xy(data.frame(lon = c(46.48, 48.55), lat = c(23.69, 25.38)))

p <- ggplot() +
  geom_raster(data = depth, aes(x, y, fill = value)) +
  depth_scale() +
  annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
  geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
  geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
  geom_point(data = counted, aes(x, y, size = vessel_count_tanker), shape = 21, fill = "black", color = "white", stroke = 0.5) +
  scale_size_area(name = "Tanker visits a year", max_size = 11, limits = c(0, max(counted$vessel_count_tanker)),
                  breaks = c(100, 500, 1500, 0), labels = c("100", "500", "1,500", "not counted")) +
  geom_point(data = uncounted, aes(x, y), shape = 21, fill = "white", color = "black", size = 2.5, stroke = 1) +
  halo(data = ports[ports$label != "", ], mapping = aes(label_x, label_y, label = label, hjust = hjust), size = city_size,
       lineheight = 0.9, force = 0, force_pull = 0) +
  halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
  water_label(water_names) +
  # scale bar, with white edges so it reads over dark water
  annotate("rect", xmin = bar_x[1] - 1500, xmax = bar_x[3] + 1500,
           ymin = bar$y - 1500, ymax = bar$y + 7500, fill = "white") +
  annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 6000,
           fill = c("black", "white"), color = "black", linewidth = 0.3) +
  halo(data = data.frame(x = bar_x, y = bar$y + 21000, label = c("0", "", "200 km")),
       mapping = aes(x, y, label = label), size = city_size, force = 0, force_pull = 0) +
  annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
  coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
  labs(title = "Oil terminals in the Persian Gulf") +
  guides(fill = guide_coloursteps(even.steps = TRUE, show.limits = TRUE, order = 1), 
         size = guide_legend(order = 2, override.aes = list(size = c(11 * sqrt(c(100, 500, 1500) / max(counted$vessel_count_tanker)), 2.5),
                                                            fill = c("black", "black", "black", "white"),
                                                            color = c("white", "white", "white", "black"), stroke = c(0.5, 0.5, 0.5, 1)))) +
  map_theme +
  theme(legend.box = "vertical", legend.key.width = unit(2.9, "cm"), legend.key.spacing.x = unit(0, "cm"), legend.title = element_text(size = 15, face = "bold", vjust = 0.5, margin = margin(r = 14)),
        legend.spacing.y = unit(0, "pt"))
save_map("output/hormuz/persian_gulf_oil_terminals.png", p, height = 8.4)
