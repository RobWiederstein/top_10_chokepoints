# Black Sea: where ship traffic fell and rose between November 2025 and November 2026, cargo ships and tankers
# data: EMSA Route Density Map, from EMODnet Human Activities (https://emodnet.ec.europa.eu/en/human-activities), CC BY 4.0;
# each value counts ship crossings of a square of 1 km in the month; one ship can count more than once
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map
months <- c(before = "2025-11", after = "2026-11")

# main map frame, in Web Mercator like the other maps, and the same shape
frame <- st_bbox(c(xmin = 27.2, ymin = 40.45, xmax = 42, ymax = 47.38), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857)
bb <- st_bbox(frame)

# every raster is drawn on this grid, 2200 cells across
grid <- rast(ext(bb[c("xmin", "xmax", "ymin", "ymax")]), crs = "EPSG:3857",
             resolution = unname(bb["xmax"] - bb["xmin"]) / 2200)

# coastline: GSHHG 2.3.7, high resolution, one step below full
gpkg <- "data-raw/black_sea_coast.gpkg"
if (!file.exists(gpkg)) {
  zip <- "data-raw/gshhg-shp-2.3.7.zip"   # downloaded by 01_hormuz.R
  s2 <- sf_use_s2(FALSE)
  box <- st_as_sfc(st_bbox(c(xmin = 26.8, ymin = 40.1, xmax = 42.4, ymax = 47.7), crs = 4326))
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
tif <- "data-raw/black_sea_surface.tif"
if (!file.exists(tif)) {
  tiles <- paste0("/vsicurl/https://www.ngdc.noaa.gov/mgg/global/relief/ETOPO2022/data/15s/15s_surface_elev_gtif/",
                  "ETOPO_2022_v1_15s_", c("N45E015", "N45E030", "N60E015", "N60E030"), "_surface.tif")
  crop(merge(sprc(lapply(tiles, function(t) crop(rast(t), ext(26.8, 42.4, 40.1, 47.7))))),
       ext(26.8, 42.4, 40.1, 47.7), filename = tif)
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
# Natural Earth draws a border between Crimea and the rest of Ukraine; the UN does not recognize one
crimea <- st_transform(st_as_sfc(st_bbox(c(xmin = 32.9, ymin = 45.7, xmax = 35.3, ymax = 46.35), crs = 4326)), 3857)
borders <- st_difference(borders, crimea)

# lon/lat columns to Web Mercator x/y
add_xy <- function(d) {
  xy <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 3857))
  cbind(d, x = xy[, 1], y = xy[, 2])
}


# download the two months, about 6 to 13 MB a file
dir.create("data-raw/eu_route_density", showWarnings = FALSE)
routes <- lapply(months, function(m) {
  Reduce(`+`, lapply(c(cargo = "01", tanker = "04"), function(type) {
    tif <- sprintf("data-raw/eu_route_density/black_sea_%s_%s.tif", m, c("01" = "cargo", "04" = "tanker")[[type]])
    if (!file.exists(tif)) {
      download.file(paste0("https://ows.emodnet-humanactivities.eu/wcs?SERVICE=WCS&VERSION=2.0.1&REQUEST=GetCoverage",
                           "&COVERAGEID=emodnet__routedensity_", type, "&FORMAT=image/tiff&SUBSET=X(2950000,4680000)",
                           "&SUBSET=Y(4830000,6020000)&SUBSET=time(%22", m, "-01T00:00:00.000Z%22)"), tif, mode = "wb")
    }
    subst(rast(tif), NA, 0)
  }))
})
change <- routes$after - routes$before

# how much traffic was far from shore, in the Black Sea north of the Bosporus
sea <- crop(routes$before, project(vect(ext(27.2, 42, 41.25, 47), crs = "EPSG:4326"), "EPSG:3857"))
km <- distance(aggregate(sea, 4), vect(land)) * cos(43.5 * pi / 180) / 1000   # Mercator stretches distance
for (m in names(routes)) {
  v <- aggregate(crop(routes[[m]], sea), 4)
  far <- values(km)[, 1] > 30
  cat(m, months[[m]], "traffic", round(sum(values(v), na.rm = TRUE)), " share more than 30 km from land", round(sum(values(v)[far], na.rm = TRUE) / sum(values(v), na.rm = TRUE), 2), "\n")
}

# averaged over squares of about 5 km, so single tracks do not clutter the map
coarse <- project(aggregate(change, 4), rast(ext(grid), crs = "EPSG:3857", resolution = 1100), method = "bilinear")
coarse <- setNames(as.data.frame(coarse, xy = TRUE), c("x", "y", "value"))

places <- add_xy(read.csv(text = "
name,lon,lat,hjust,dx,dy
Istanbul,28.98,41.02,0,0.018,-0.022
Odesa,30.74,46.48,0,0.018,0.012
Constanta,28.65,44.17,0,0.03,0
Novorossiysk,37.77,44.72,0,0.012,0.026
Samsun,36.33,41.29,0.5,0,-0.036
Batumi,41.64,41.65,1,-0.02,0.03
"))
high <- unname(bb["ymax"] - bb["ymin"])
places$label_x <- places$x + places$dx * high
places$label_y <- places$y + places$dy * high
land_names <- add_xy(data.frame(name = c("TURKEY", "UKRAINE", "RUSSIA", "ROMANIA", "BULGARIA", "GEORGIA", "CRIMEA"),
                                lon = c(33, 33.6, 40.3, 28.35, 28.12, 41.2, 34.2), lat = c(40.85, 47.05, 45.6, 45, 42.85, 43.15, 45.3)))
water_names <- add_xy(data.frame(name = c("Black Sea", "Sea of\nAzov"), lon = c(34.6, 36.7), lat = c(43.4, 46.05)))

# scale bar: Mercator stretches distance by 1/cos(latitude)
bar_lat <- 40.6
bar <- add_xy(data.frame(lon = 38.3, lat = bar_lat))
bar_km <- c(0, 100, 200)
bar_x <- bar$x + bar_km * 1000 / cos(bar_lat * pi / 180)

# inset: Europe and the Middle East
region <- st_bbox(c(xmin = 5, ymin = 28, xmax = 60, ymax = 58), crs = 4326) |>
  st_as_sfc() |>
  st_transform(3857) |>
  st_bbox()
region_labels <- add_xy(read.csv(text = "
name,lon,lat
ITALY,15,42.5
EGYPT,29.5,31
RUSSIA,45,54
"))
inset <- ggplot() +
  geom_sf(data = st_transform(st_crop(st_make_valid(countries), c(xmin = -10, ymin = 15, xmax = 75, ymax = 68)), 3857),
          fill = "#efebc0", color = "grey40", linewidth = 0.2) +
  geom_sf(data = frame, fill = NA, color = "#c0392b", linewidth = 0.8) +
  geom_text(data = region_labels, aes(x, y, label = name), color = "grey30", fontface = "bold", size = inset_size) +
  coord_sf(crs = 3857, xlim = region[c("xmin", "xmax")], ylim = region[c("ymin", "ymax")], expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
        panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
corner <- add_xy(data.frame(lon = c(27.3, 30.05), lat = c(45.85, 47.32)))

p <- ggplot() +
  geom_raster(data = coarse, aes(x, y, fill = value)) +
  scale_fill_gradient2(name = "Change in number of\nship crossings, per month", limits = c(-100, 100), oob = scales::squish, breaks = c(-100, -10, 0, 10, 100),
                       labels = c("-100\nor more", "-10", "0", "+10", "+100\nor more"), transform = scales::pseudo_log_trans(sigma = 2),
                       low = "#b2182b", mid = "#f7f7f7", high = "#2166ac") +
  annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
  geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
  geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
  geom_point(data = places, aes(x, y), color = "black", size = 2.5) +
  halo(data = places, mapping = aes(label_x, label_y, label = name, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
  halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
  water_label(water_names) +
  # scale bar, with white edges so it reads over dark ground
  annotate("rect", xmin = bar_x[1] - 1800, xmax = bar_x[3] + 1800, ymin = bar$y - 1800, ymax = bar$y + 9400, fill = "white") +
  annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 7600,
           fill = c("black", "white"), color = "black", linewidth = 0.3) +
  halo(data = data.frame(x = bar_x, y = bar$y + 27000, label = c("0", "", "200 km")),
       mapping = aes(x, y, label = label), size = city_size, force = 0, force_pull = 0) +
  annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
  coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
  labs(title = "Black Sea, November 2025 to 2026: fewer ships (red), more (blue)") +
  map_theme +
  theme(legend.key.width = unit(2.4, "cm"), legend.title = element_text(margin = margin(r = 45)))
save_map("output/turkish_straits/black_sea_ships_change.png", p)
