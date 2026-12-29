# ships at Bab el-Mandeb by radar: before the attacks on shipping, just after they began, and now
# Sentinel-1, always track 116, about 15:18 UTC, VH polarization; ships reflect radar strongly
# every pass is counted, to check that the three on the maps are typical days
# not in main.R: the 27 downloads take about 15 minutes
source("R/07_bab_el_mandeb.R")   # frame, land, labels, scale bar and inset, shared with the other maps

passes <- read.csv(text = "
period,day,id
before,2023-10-14,S1A_IW_GRDH_1SDV_20231014T151845_20231014T151914_050763_061E13
before,2023-10-14,S1A_IW_GRDH_1SDV_20231014T151914_20231014T151939_050763_061E13
before,2023-10-14,S1A_IW_GRDH_1SDV_20231014T151939_20231014T152005_050763_061E13
before,2023-11-07,S1A_IW_GRDH_1SDV_20231107T151845_20231107T151914_051113_062A09
before,2023-11-07,S1A_IW_GRDH_1SDV_20231107T151914_20231107T151939_051113_062A09
before,2023-11-07,S1A_IW_GRDH_1SDV_20231107T151939_20231107T152004_051113_062A09
during,2024-01-18,S1A_IW_GRDH_1SDV_20240118T151842_20240118T151911_052163_064E2F
during,2024-01-18,S1A_IW_GRDH_1SDV_20240118T151911_20240118T151936_052163_064E2F
during,2024-01-18,S1A_IW_GRDH_1SDV_20240118T151936_20240118T152001_052163_064E2F
during,2024-01-30,S1A_IW_GRDH_1SDV_20240130T151842_20240130T151911_052338_06541C
during,2024-01-30,S1A_IW_GRDH_1SDV_20240130T151911_20240130T151936_052338_06541C
during,2024-01-30,S1A_IW_GRDH_1SDV_20240130T151936_20240130T152001_052338_06541C
during,2024-02-23,S1A_IW_GRDH_1SDV_20240223T151841_20240223T151910_052688_065FF3
during,2024-02-23,S1A_IW_GRDH_1SDV_20240223T151910_20240223T151935_052688_065FF3
during,2024-02-23,S1A_IW_GRDH_1SDV_20240223T151935_20240223T152000_052688_065FF3
now,2026-12-04,S1D_IW_GRDH_1SDV_20261204T151756_20261204T151821_005757_00B126
now,2026-12-04,S1D_IW_GRDH_1SDV_20261204T151821_20261204T151846_005757_00B126
now,2026-12-04,S1D_IW_GRDH_1SDV_20261204T151846_20261204T151905_005757_00B126
now,2026-12-10,S1C_IW_GRDH_1SDV_20261210T151743_20261210T151808_010714_0156F8
now,2026-12-10,S1C_IW_GRDH_1SDV_20261210T151808_20261210T151833_010714_0156F8
now,2026-12-10,S1C_IW_GRDH_1SDV_20261210T151833_20261210T151858_010714_0156F8
now,2026-12-16,S1D_IW_GRDH_1SDV_20261216T151756_20261216T151821_005932_00B73A
now,2026-12-16,S1D_IW_GRDH_1SDV_20261216T151821_20261216T151846_005932_00B73A
now,2026-12-16,S1D_IW_GRDH_1SDV_20261216T151846_20261216T151905_005932_00B73A
now,2026-12-22,S1C_IW_GRDH_1SDV_20261222T151742_20261222T151807_010889_015CE1
now,2026-12-22,S1C_IW_GRDH_1SDV_20261222T151807_20261222T151832_010889_015CE1
now,2026-12-22,S1C_IW_GRDH_1SDV_20261222T151832_20261222T151857_010889_015CE1
")

stretch <- 1.025   # Mercator stretches distance by about this much here
# cut each image to the map frame, on one shared 22 m grid
tif <- function(id) paste0("data-raw/radar_", id, ".tif")
todo <- passes$id[!file.exists(tif(passes$id))]
if (length(todo)) {
  api <- "https://planetarycomputer.microsoft.com/api/"
  token <- jsonlite::fromJSON(paste0(api, "sas/v1/token/sentinel-1-grd"))$token
  parallel::mclapply(todo, mc.cores = 2, mc.preschedule = FALSE, function(id) {
    item <- jsonlite::fromJSON(paste0(api, "stac/v1/collections/sentinel-1-grd/items/", id))
    b <- st_bbox(c(xmin = item$bbox[1], ymin = item$bbox[2], xmax = item$bbox[3], ymax = item$bbox[4]), crs = 4326) |>
      st_as_sfc() |> st_transform(3857) |> st_bbox()
    te <- c(pmax(b[1:2], bb[1:2]), pmin(b[3:4], bb[3:4]))
    part <- paste0(tif(id), ".part")
    ok <- system2("gdalwarp", c("-q", "-overwrite", "-of", "GTiff", "-tps", "-t_srs", "EPSG:3857",
      "-te", format(te, digits = 12), "-tr", 22, 22, "-tap", "-r", "bilinear",
      "-ovr", "NONE", "-srcnodata", 0, "-dstnodata", 0, "-wm", 800, "-co", "COMPRESS=DEFLATE",
      shQuote(paste0("/vsicurl/", item$assets$vh$href, "?", token)), part))
    if (ok == 0) file.rename(part, tif(id))
  })
}
stopifnot(file.exists(tif(passes$id)))

# likely ships in one tile, by the Hormuz rule: at least 1.5 km from land, much brighter
# than the water around them, and at least 4 cells in size
min_cells <- 4
near_land <- vect(st_buffer(land, 1500 * stretch))
find_ships <- function(id, e) {
  r <- crop(rast(tif(id)), ext(e))
  sea <- mask(r, near_land, inverse = TRUE, touches = FALSE)
  if (is.na(global(sea, "max", na.rm = TRUE)[1, 1])) return(NULL)
  local <- resample(aggregate(sea, 40, fun = "median", na.rm = TRUE), r, method = "bilinear")
  bright <- ifel(sea > 4 * local & sea > 110, 1, NA)
  if (is.na(global(bright, "max", na.rm = TRUE)[1, 1])) return(NULL)
  cells <- as.data.frame(patches(bright, directions = 8), xy = TRUE, na.rm = TRUE)
  names(cells) <- c("x", "y", "id")
  out <- aggregate(cbind(x, y) ~ id, cells, mean)
  out$n <- as.vector(table(cells$id)[as.character(out$id)])
  out[out$n >= min_cells, c("x", "y", "n")]
}
csv <- "data-raw/bab_el_mandeb_radar_spots.csv"
if (!file.exists(csv)) {
  jobs <- do.call(rbind, lapply(seq_len(nrow(passes)), function(p) {
    e <- as.vector(ext(rast(tif(passes$id[p]))))
    xs <- seq(e[1], e[2], length.out = 4)
    ys <- seq(e[3], e[4], length.out = 4)
    k <- expand.grid(i = 1:3, j = 1:3)
    data.frame(passes[p, ], x1 = xs[k$i], x2 = xs[k$i + 1], y1 = ys[k$j], y2 = ys[k$j + 1], row.names = NULL)
  }))
  found <- parallel::mclapply(seq_len(nrow(jobs)), function(k) {
    d <- find_ships(jobs$id[k], unlist(jobs[k, c("x1", "x2", "y1", "y2")]))
    if (NROW(d)) cbind(jobs[k, c("period", "day")], d, row.names = NULL)
  }, mc.cores = 2, mc.preschedule = FALSE)
  stopifnot(!sapply(found, inherits, "try-error"))
  write.csv(do.call(rbind, found), csv, row.names = FALSE)
}
spots <- read.csv(csv)

# each pass on the map's own grid; count only where all nine passes cover
days <- unique(passes[c("period", "day")])
small <- lapply(setNames(days$day, days$day), function(day) {
  Reduce(cover, lapply(passes$id[passes$day == day], function(id) resample(aggregate(rast(tif(id)), 7, fun = "max", na.rm = TRUE), grid, method = "near")))
})
covered <- !Reduce(`|`, lapply(small, is.na))
# bright parts within 500 m of each other are one ship; keep the middle of the group
group <- function(d) {
  g <- if (nrow(d) > 1) cutree(hclust(dist(d[c("x", "y")]), "single"), h = 500 * stretch) else 1
  data.frame(d[1, c("period", "day")], x = as.vector(tapply(d$x, g, mean)), y = as.vector(tapply(d$y, g, mean)), row.names = NULL)
}
ships <- do.call(rbind, lapply(split(spots, spots$day), group))
# leave out anything in the same place (300 m) on another day: rocks, buoys, platforms, ships at anchor for weeks
other <- sapply(seq_len(nrow(ships)), function(i) {
  o <- ships[ships$day != ships$day[i], ]
  length(unique(o$day[(o$x - ships$x[i])^2 + (o$y - ships$y[i])^2 < (300 * stretch)^2]))
})
ships$fixed <- other >= 2
ships$in_all <- extract(covered, ships[c("x", "y")], ID = FALSE)[, 1] == 1
print(table(ships$day, ships$fixed))
counts <- aggregate(x ~ period + day, ships[!ships$fixed & ships$in_all %in% TRUE, ], length)
print(counts[order(counts$day), ])
write.csv(ships, "data-raw/bab_el_mandeb_radar.csv", row.names = FALSE)
# the same count within 15 km of the main shipping lane, which leaves out ships at Djibouti's port
lane <- st_transform(st_sfc(st_linestring(cbind(c(42.93, 43.27, 43.42, 44.85), c(13.385, 12.70, 12.56, 12.02))), crs = 4326), 3857)
in_lane <- as.numeric(st_distance(st_as_sf(ships, coords = c("x", "y"), crs = 3857), lane)) < 15000 * stretch
print(table(ships$day[in_lane & !ships$fixed & ships$in_all %in% TRUE]))

# one map per period; the day is the one closest to its period's average
shown <- c(before = "2023-11-07", during = "2024-01-30", now = "2026-12-22")
when <- c(before = "November 7, 2023", during = "January 30, 2024", now = "December 22, 2026")
for (k in names(shown)) {
  g <- values(small[[shown[k]]])[, 1]
  img <- rgb(colorRamp(c("#071a2f", "#5fd0c5"))(ifelse(is.na(g), 0, pmin(pmax((sqrt(g) - 5) / 22, 0), 1))), maxColorValue = 255)
  img[is.na(g)] <- "#8d99a6"
  img <- matrix(img, nrow = nrow(grid), byrow = TRUE)
  d <- ships[ships$day == shown[k] & !ships$fixed, ]
  version <- paste0("radar_", k)
  sea[[version]] <- list(
    annotation_raster(as.raster(img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]),
    geom_point(data = d, aes(x, y, fill = "ship"), shape = 21, size = 2.6, color = "black", stroke = 0.4),
    geom_point(data = data.frame(x = bb["xmin"], y = bb["ymin"]), aes(x, y, fill = "gap"), alpha = 0),
    scale_fill_manual(name = NULL, breaks = c("ship", "gap"), values = c(ship = "#ffb000", gap = "#8d99a6"),
                      labels = c(paste0("Likely ship (", nrow(d), ")"), "Not covered"),
                      guide = guide_legend(override.aes = list(shape = c(21, 22), size = c(3.5, 6), alpha = 1),
                                           theme = theme(legend.key.width = unit(0.6, "cm"), legend.key.spacing.x = unit(0.4, "cm"),
                                                         legend.margin = margin(t = 8, b = 16)))))
  draw(version, paste0("Bab el-Mandeb: ", when[k]))
}
