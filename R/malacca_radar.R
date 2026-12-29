# ships in the Straits of Malacca and Singapore by radar, December 20 and 21, 2026, UTC
# no single pass covers the map, so this joins two (Sentinel-1D, tracks 171 and 18, VH polarization);
# where they overlap, only the first is used, so no place is counted twice
# "fixed": in the same place on at least two of three earlier passes, 12 days apart; beacons, new land and
# platforms, but also ships at anchor for weeks, so the map does not call them fixed
# no counts on the map: ships closer than 500 m are merged, and the anchorages are more crowded than that
# not in main.R: the 16 downloads take about 10 minutes and finding the ships about 5 more
passes <- list(
  "2026-12-20" = c("S1D_IW_GRDH_1SDV_20261220T112443_20261220T112508_005987_00B92C",
                     "S1D_IW_GRDH_1SDV_20261220T112508_20261220T112533_005988_00B92C"),
  "2026-12-08" = c("S1D_IW_GRDH_1SDV_20261208T112443_20261208T112508_005812_00B31E",
                     "S1D_IW_GRDH_1SDV_20261208T112508_20261208T112533_005813_00B31E"),
  "2026-11-26" = c("S1D_IW_GRDH_1SDV_20261126T112444_20261126T112509_005637_00AD0F",
                     "S1D_IW_GRDH_1SDV_20261126T112509_20261126T112534_005638_00AD0F"),
  "2026-11-14" = c("S1D_IW_GRDH_1SDV_20261114T112444_20261114T112509_005462_00A6EC",
                     "S1D_IW_GRDH_1SDV_20261114T112509_20261114T112534_005463_00A6EC"),
  "2026-12-21" = c("S1D_IW_GRDH_1SDV_20261221T224718_20261221T224743_006009_00B9F1",
                     "S1D_IW_GRDH_1SDV_20261221T224743_20261221T224808_006009_00B9F1"),
  "2026-12-09" = c("S1D_IW_GRDH_1SDV_20261209T224719_20261209T224744_005834_00B3E3",
                     "S1D_IW_GRDH_1SDV_20261209T224744_20261209T224809_005834_00B3E3"),
  "2026-11-27" = c("S1D_IW_GRDH_1SDV_20261127T224719_20261127T224744_005659_00ADD1",
                     "S1D_IW_GRDH_1SDV_20261127T224744_20261127T224809_005659_00ADD1"),
  "2026-11-15" = c("S1D_IW_GRDH_1SDV_20261115T224720_20261115T224745_005484_00A7B0",
                     "S1D_IW_GRDH_1SDV_20261115T224745_20261115T224810_005484_00A7B0"))
earlier <- list("2026-12-20" = c("2026-12-08", "2026-11-26", "2026-11-14"),
                "2026-12-21" = c("2026-12-09", "2026-11-27", "2026-11-15"))
source("R/06_malacca.R")   # frame, land, labels, scale bar and inset, shared with the other maps

stretch <- 1   # Mercator does not stretch distance near the equator
# cut each image to the map frame, on one shared 22 m grid (about 20 m on the ground)
tif <- function(id) paste0("data-raw/radar_", id, ".tif")
todo <- Filter(function(id) !file.exists(tif(id)), unlist(passes))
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
stopifnot(file.exists(tif(unlist(passes))))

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
jobs <- do.call(rbind, lapply(names(passes), function(day) do.call(rbind, lapply(passes[[day]], function(id) {
  e <- as.vector(ext(rast(tif(id))))
  xs <- seq(e[1], e[2], length.out = 5)
  ys <- seq(e[3], e[4], length.out = 5)
  k <- expand.grid(i = 1:4, j = 1:4)
  data.frame(day, id, x1 = xs[k$i], x2 = xs[k$i + 1], y1 = ys[k$j], y2 = ys[k$j + 1])
}))))
csv <- "data-raw/malacca_radar_spots.csv"
if (!file.exists(csv)) {
found <- parallel::mclapply(seq_len(nrow(jobs)), function(k) {
  d <- find_ships(jobs$id[k], unlist(jobs[k, c("x1", "x2", "y1", "y2")]))
  if (NROW(d)) cbind(day = jobs$day[k], d)
}, mc.cores = 2, mc.preschedule = FALSE)
stopifnot(!sapply(found, inherits, "try-error"))
write.csv(do.call(rbind, found), csv, row.names = FALSE)
}
found <- read.csv(csv)
found <- split(found, found$day)
print(sapply(found, nrow))

# fixed: within 200 m of a bright spot on at least two of the three earlier passes
near <- function(a, b, m) sapply(seq_len(nrow(a)), function(i) min((a$x[i] - b$x)^2 + (a$y[i] - b$y)^2) < (m * stretch)^2)
times_seen <- function(d, days, m = 200) rowSums(sapply(found[days], function(b) near(d, b, m)))
# bright parts close together are one object; keep the middle of the group
group <- function(d, m) {
  g <- if (nrow(d) > 1) cutree(hclust(dist(d[c("x", "y")]), "single"), h = m * stretch) else 1
  data.frame(x = as.vector(tapply(d$x, g, mean)), y = as.vector(tapply(d$y, g, mean)), n = as.vector(tapply(d$n, g, sum)))
}
spots <- do.call(rbind, lapply(names(earlier), function(day) {
  d <- found[[day]]
  seen <- times_seen(d, earlier[[day]])
  cat(day, "bright spots by number of earlier passes with one in the same place:\n")
  print(table(seen))
  # check: how often would a ship match by chance? move the unmatched spots 1.5 km and match again
  # (not the matched ones: turbines stand in rows, so a moved turbine lands on another turbine)
  moved <- transform(d[seen < 2, ], x = x + 1500 * stretch)
  cat("likely ships matched on two or more after moving 1.5 km:", sum(times_seen(moved, earlier[[day]]) >= 2), "of", nrow(moved), "\n")
  for (m in c(100, 150, 300)) cat("  fixed at", m, "m:", sum(times_seen(d, earlier[[day]], m) >= 2), "\n")
  fixed <- seen >= 2
  rbind(cbind(day = day, type = "ship", group(d[!fixed, ], 500)),
        cbind(day = day, type = "fixed", group(d[fixed, ], 200)))
}))

# each December pass on the map's own grid, averaged
small <- lapply(passes[names(earlier)], function(ids) {
  Reduce(cover, lapply(ids, function(id) resample(aggregate(rast(tif(id)), 18, fun = "mean", na.rm = TRUE), grid, method = "near")))
})
in_first <- !is.na(extract(small[[1]], spots[c("x", "y")], ID = FALSE)[, 1])
in_second <- !is.na(extract(small[[2]], spots[c("x", "y")], ID = FALSE)[, 1])
cat("in the overlap, by day:\n")
print(table(spots$day[in_first & in_second], spots$type[in_first & in_second]))
spots <- spots[spots$day == names(earlier)[1] | !in_first, ]
spots <- spots[spots$x > bb["xmin"] & spots$x < bb["xmax"] & spots$y > bb["ymin"] & spots$y < bb["ymax"], ]
write.csv(spots, "data-raw/malacca_radar.csv", row.names = FALSE)
print(table(spots$day, spots$type))
# ships left within 1 km of a fixed object: new turbines, service boats, or ships passing by
s <- spots[spots$type == "ship", ]
cat("ships within 1 km of a fixed object:", sum(near(s, spots[spots$type == "fixed", ], 1000)), "\n")

g <- values(cover(small[[1]], small[[2]]))[, 1]
shade_sea <- pmin(pmax((sqrt(g) - 5) / 22, 0), 1)
img <- rgb(colorRamp(c("#071a2f", "#5fd0c5"))(ifelse(is.na(g), 0, shade_sea)), maxColorValue = 255)
img[is.na(g)] <- "#8d99a6"
img <- matrix(img, nrow = nrow(grid), byrow = TRUE)
sea$radar <- list(
  annotation_raster(as.raster(img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]),
  geom_point(data = spots[order(spots$type), ], aes(x, y, fill = type, size = type, stroke = ifelse(type == "fixed", 0, 0.2)),
             shape = 21, color = "black"),
  geom_point(data = data.frame(x = bb["xmin"], y = bb["ymin"]), aes(x, y, fill = "gap"), alpha = 0),
  scale_size_manual(values = c(ship = 1.6, fixed = 1.1), guide = "none"),
  scale_fill_manual(name = NULL, breaks = c("ship", "fixed", "gap"),
                    values = c(ship = "#ffb000", fixed = "white", gap = "#8d99a6"),
                    labels = c("Likely ship", "Same spot on earlier passes", "Not covered"),
                    guide = guide_legend(override.aes = list(shape = c(21, 21, 22), size = c(3.5, 3.5, 6), alpha = 1, stroke = 0.4),
                                         theme = theme(legend.key.width = unit(0.6, "cm"), legend.key.spacing.x = unit(0.4, "cm"),
                                                       legend.margin = margin(t = 8, b = 16)))))
draw("radar", "Straits of Malacca and Singapore: December 20 and 21, 2026")
