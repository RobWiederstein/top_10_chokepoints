# draft: ships in the Strait of Hormuz by radar, before the war and in December 2026
# Sentinel-1C, track 166, VH polarization; ships reflect radar strongly and show as bright spots
source("R/01_hormuz.R")   # frame, land, labels, scale bar and inset, shared with the other maps

passes <- list(
  before = c("S1C_IW_GRDH_1SDV_20260222T021404_20260222T021433_006462_00D049",
             "S1C_IW_GRDH_1SDV_20260222T021433_20260222T021458_006462_00D049"),
  after  = c("S1C_IW_GRDH_1SDV_20261214T021409_20261214T021438_010764_0158C1",
             "S1C_IW_GRDH_1SDV_20261214T021438_20261214T021503_010764_0158C1"))

# each pass comes in two pieces; cut both to the map frame on a 22 m grid
# (free copy at Microsoft Planetary Computer, no account needed)
tif <- function(id) paste0("data-raw/radar_", id, ".tif")
todo <- Filter(function(id) !file.exists(tif(id)), unlist(passes))
if (length(todo)) {
  api <- "https://planetarycomputer.microsoft.com/api/"
  token <- jsonlite::fromJSON(paste0(api, "sas/v1/token/sentinel-1-grd"))$token
  parallel::mclapply(todo, mc.cores = 4, function(id) {
    href <- jsonlite::fromJSON(paste0(api, "stac/v1/collections/sentinel-1-grd/items/", id))$assets$vh$href
    part <- paste0(tif(id), ".part")
    ok <- system2("gdalwarp", c("-q", "-overwrite", "-of", "GTiff", "-tps", "-t_srs", "EPSG:3857",
      "-te", format(bb[c("xmin", "ymin", "xmax", "ymax")], digits = 12), "-tr", 22, 22, "-r", "bilinear",
      "-ovr", "NONE", "-srcnodata", 0, "-dstnodata", 0, "-wm", 800, "-co", "COMPRESS=DEFLATE",
      shQuote(paste0("/vsicurl/", href, "?", token)), part))
    if (ok == 0) file.rename(part, tif(id))
  })
}

# a pass's two pieces joined, for one part of the map
piece <- function(id, e) cover(crop(rast(tif(id[1])), e), crop(rast(tif(id[2])), e))
near_land <- vect(st_buffer(land, 1500 * 1.12))         # Mercator stretches distance by about 1.12 here

min_cells <- 4   # smallest bright spot that counts, in 22 m map cells (about 20 m on the ground)

# likely ships in one tile: on water covered on both dates, at least 1.5 km from land,
# much brighter than the water around them, and at least min_cells in size
find_ships <- function(e) {
  e <- ext(e)
  r <- lapply(passes, piece, e = e)
  open <- !is.na(r$before) & !is.na(r$after) & is.na(rasterize(near_land, r$before))
  lapply(r, function(r) {
    sea <- mask(r, open, maskvalues = c(0, NA))
    local <- resample(aggregate(sea, 40, fun = "median", na.rm = TRUE), r, method = "bilinear")
    bright <- ifel(sea > 4 * local & sea > 110, 1, NA)
    if (all(is.na(values(bright)))) return(NULL)
    cells <- as.data.frame(patches(bright, directions = 8), xy = TRUE, na.rm = TRUE)
    names(cells) <- c("x", "y", "id")
    out <- aggregate(cbind(x, y) ~ id, cells, mean)
    out$n <- as.vector(table(cells$id)[as.character(out$id)])
    out[out$n >= min_cells, c("x", "y", "n")]
  })
}
# 16 tiles side by side
xs <- seq(bb["xmin"], bb["xmax"], length.out = 5)
ys <- seq(bb["ymin"], bb["ymax"], length.out = 5)
tiles <- unlist(lapply(1:4, function(i) lapply(1:4, function(j) c(xs[i], xs[i + 1], ys[j], ys[j + 1]))), recursive = FALSE)
found <- parallel::mclapply(tiles, find_ships, mc.cores = 2, mc.preschedule = FALSE)
stopifnot(all(sapply(found, is.list)))
# bright parts within 500 m of each other are one ship; keep the middle of the group
ships <- lapply(c(before = "before", after = "after"), function(k) {
  d <- do.call(rbind, lapply(found, `[[`, k))
  group <- cutree(hclust(dist(d[c("x", "y")]), "single"), h = 500 * 1.12)
  data.frame(x = tapply(d$x, group, mean), y = tapply(d$y, group, mean), n = tapply(d$n, group, sum))
})
# drop anything in the same place (300 m) on both dates: rocks, buoys, platforms
gap <- function(a, b) sapply(seq_len(nrow(a)), function(i) min(sqrt((a$x[i] - b$x)^2 + (a$y[i] - b$y)^2)))
same <- list(before = gap(ships$before, ships$after) < 300 * 1.12,
             after = gap(ships$after, ships$before) < 300 * 1.12)
for (k in names(ships)) ships[[k]] <- ships[[k]][!same[[k]], ]
print(sapply(same, sum))
print(sapply(ships, nrow))

when <- c(before = "February 22, 2026", after = "December 14, 2026")
port <- places[places$type == "port", ]
island <- places[places$type == "island", ]
draw_radar <- function(k) {
  small <- lapply(passes[[k]], function(id) aggregate(rast(tif(id)), 7, fun = "max", na.rm = TRUE))
  small <- resample(cover(small[[1]], small[[2]]), grid, method = "near")
  g <- pmin(pmax((sqrt(values(small)[, 1]) - 5) / 22, 0), 1)
  sea <- colorRamp(c("#071a2f", "#5fd0c5"))(ifelse(is.na(g), 0, g))
  img <- rgb(sea, maxColorValue = 255)
  img[is.na(g)] <- "#8d99a6"
  img <- matrix(img, nrow = nrow(grid), byrow = TRUE)
  p <- ggplot() +
    annotation_raster(as.raster(img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
    geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
    geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
    geom_point(data = ships[[k]], aes(x, y, fill = "ship"), shape = 21, size = 2.6, color = "black", stroke = 0.4) +
    geom_point(data = data.frame(x = bb["xmin"], y = bb["ymin"]), aes(x, y, fill = "gap"), alpha = 0) +
    scale_fill_manual(name = NULL, breaks = c("ship", "gap"), values = c(ship = "#ffb000", gap = "#8d99a6"),
                      labels = c(paste0("Likely ship (", nrow(ships[[k]]), ")"), "Not covered"),
                      guide = guide_legend(override.aes = list(shape = c(21, 22), size = c(3.5, 6), alpha = 1))) +
    geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
    halo(data = port, mapping = aes(x, y + 8300, label = name, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    halo(data = island, mapping = aes(x, y, label = name), size = city_size) +
    halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
    water_label(water_names) +
    annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500,
             ymin = bar$y - 500, ymax = bar$y + 2500, fill = "white") +
    annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2000,
             fill = c("black", "white"), color = "black", linewidth = 0.3) +
    halo(data = data.frame(x = bar_x, y = bar$y + 6000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
         mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
    annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
    coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
    labs(title = paste0("Strait of Hormuz: ", when[k])) +
    map_theme +
    theme(legend.margin = margin(t = 8, b = 16))
  save_map(sprintf("output/hormuz/hormuz_radar_%s.png", k), p)
}
done <- parallel::mclapply(names(passes), draw_radar, mc.cores = 1)
print(unlist(done))
