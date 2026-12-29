# draws a Sentinel-2 photo in natural color, 10 m, in the same shape as the maps, with a scale bar
# mid: center, lon and lat; km: distance across; scene: one or more Sentinel-2 scene names
# area: what the inset map shows, a list of coast (file), frame (lon and lat limits, as on the main map)
# and names (label, lon, lat, type); corner: where the inset goes, clear of the subject; "bottom left" moves the scale bar to the inset's right
# (free copies at Microsoft Planetary Computer, no account needed)
library(sf)
library(terra)
source("R/map_style.R")   # text sizes, theme and saving, shared by every map

# the inset: the main map's area, with a red box around the photo
photo_inset <- function(area, photo) {
  land <- st_transform(st_read(area$coast, quiet = TRUE), 3857)
  view <- st_bbox(st_transform(st_as_sfc(st_bbox(area$frame, crs = 4326)), 3857))
  names <- st_coordinates(st_transform(st_as_sf(area$names, coords = c("lon", "lat"), crs = 4326), 3857))
  names <- cbind(area$names, x = names[, 1], y = names[, 2])
  ggplot() +
    # coast in blue, so a narrow canal shows as a line
    geom_sf(data = land, fill = "#efebc0", color = "#2b5d8a", linewidth = 0.25) +
    geom_text(data = names, aes(x, y, label = label, color = type,
                                fontface = ifelse(type == "water", "italic", "bold")), size = inset_size) +
    scale_color_manual(values = c(land = "grey30", water = "#2b5d8a"), guide = "none") +
    # a dot when the box would be too small to see
    (if (photo[3] - photo[1] > (view["xmax"] - view["xmin"]) / 40) {
      annotate("rect", xmin = photo[1], xmax = photo[3], ymin = photo[2], ymax = photo[4],
               fill = NA, color = "#c0392b", linewidth = 1)
    } else {
      annotate("point", x = mean(photo[c(1, 3)]), y = mean(photo[c(2, 4)]), color = "#c0392b", size = 3)
    }) +
    coord_sf(crs = 3857, xlim = view[c("xmin", "xmax")], ylim = view[c("ymin", "ymax")], expand = FALSE) +
    theme_void() +
    theme(panel.background = element_rect(fill = "#b9d9ee", color = NA),
          panel.border = element_rect(fill = NA, color = "grey20", linewidth = 0.8))
}

satellite_photo <- function(file, title, mid, km, scene, area, corner = "bottom right") {
  stretch <- 1 / cos(mid[2] * pi / 180)   # Mercator stretches distance by this much
  xy <- st_coordinates(st_transform(st_sfc(st_point(mid), crs = 4326), 3857))
  half <- km * 1000 * stretch / 2 * c(1, 1 / 1.526)   # the same shape as the maps
  e <- c(xy[1] - half[1], xy[2] - half[2], xy[1] + half[1], xy[2] + half[2])

  tif <- file.path("data-raw", sub("png$", "tif", basename(file)))
  if (!file.exists(tif)) {
    api <- "https://planetarycomputer.microsoft.com/api/"
    token <- jsonlite::fromJSON(paste0(api, "sas/v1/token/sentinel-2-l2a"))$token
    assets <- lapply(scene, function(id) jsonlite::fromJSON(paste0(api, "stac/v1/collections/sentinel-2-l2a/items/", id))$assets)
    bands <- lapply(c("B04", "B03", "B02"), function(b) {
      out <- tempfile(fileext = ".tif")
      gdal_utils("warp", paste0("/vsicurl/", sapply(assets, function(a) a[[b]]$href), "?", token), out,
                 options = c("-t_srs", "EPSG:3857", "-te", format(e, digits = 12), "-tr", "10", "10", "-r", "bilinear",
                             "-srcnodata", "0", "-dstnodata", "0"))
      rast(out)
    })
    writeRaster(rast(bands), tif, datatype = "INT2U")
  }
  # reflectance, brightened so ships show on dark water without washing out the desert
  r <- (values(rast(tif)) - 1000) / 10000
  r <- pmin(pmax(r / 0.5, 0), 1)^(1 / 1.9)
  r[is.na(r)] <- 0
  img <- matrix(rgb(r[, 1], r[, 2], r[, 3]), nrow = nrow(rast(tif)), byrow = TRUE)

  bar_km <- c(0, 2.5, 5)
  bar_x <- e[1] + diff(e[c(1, 3)]) * (if (corner == "bottom left") 0.4 else 0.05) + bar_km * 1000 * stretch
  bar_y <- e[2] + diff(e[c(2, 4)]) * 0.05
  u <- diff(e[c(2, 4)]) / 100
  # the inset is a third of the photo's width, in from the edge by 1.5% of the height
  wide <- diff(e[c(1, 3)]) / 3
  gap <- 1.5 * u
  right <- if (corner == "bottom left") e[1] + gap + wide else e[3] - gap
  bottom <- if (corner == "top right") e[4] - gap - wide / 1.526 else e[2] + gap
  p <- ggplot() +
    annotation_raster(img, e[1], e[3], e[2], e[4], interpolate = TRUE) +
    annotate("rect", xmin = bar_x[1] - u / 4, xmax = bar_x[3] + u / 4, ymin = bar_y - u / 4, ymax = bar_y + 1.25 * u, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar_y, ymax = bar_y + u,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar_y + 3.3 * u, label = c("0", "2.5", "5 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(photo_inset(area, e)), right - wide, right, bottom, bottom + wide / 1.526) +
    coord_sf(crs = 3857, xlim = e[c(1, 3)], ylim = e[c(2, 4)], expand = FALSE) +
    labs(title = title) +
    map_theme
  save_map(file, p, height = 7.1)
}
