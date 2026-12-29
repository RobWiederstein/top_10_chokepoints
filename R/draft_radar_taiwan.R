# draft: ships in the Taiwan Strait by radar, December 18 and 21, 2026, with fixed objects marked separately
# no single pass covers the strait, so this joins two (tracks 142 and 105, VH polarization);
# where they overlap, only the first is used, so no place is counted twice
# fixed objects, mostly wind turbines: in the same place on at least two of three earlier passes, 24 days apart
passes <- list(
  "2026-12-18" = c("S1D_IW_GRDH_1SDV_20261218T100855_20261218T100924_005958_00B81F",
                   "S1D_IW_GRDH_1SDV_20261218T100924_20261218T100949_005958_00B81F"),
  "2026-11-24" = c("S1D_IW_GRDH_1SDV_20261124T100856_20261124T100925_005608_00ABFF",
                   "S1D_IW_GRDH_1SDV_20261124T100925_20261124T100950_005608_00ABFF"),
  "2026-10-31" = c("S1D_IW_GRDH_1SDV_20261031T100857_20261031T100926_005258_009FE6",
                   "S1D_IW_GRDH_1SDV_20261031T100926_20261031T100951_005258_009FE6"),
  "2026-10-07" = c("S1D_IW_GRDH_1SDV_20261007T100857_20261007T100926_004908_0093D9",
                   "S1D_IW_GRDH_1SDV_20261007T100926_20261007T100951_004908_0093D9"),
  "2026-12-21" = c("S1C_IW_GRDH_1SDV_20261221T215121_20261221T215151_010878_015C81",
                   "S1C_IW_GRDH_1SDV_20261221T215151_20261221T215216_010878_015C81",
                   "S1C_IW_GRDH_1SDV_20261221T215216_20261221T215230_010878_015C81"),
  "2026-11-27" = c("S1C_IW_GRDH_1SDV_20261127T215122_20261127T215152_010528_0150C1",
                   "S1C_IW_GRDH_1SDV_20261127T215152_20261127T215217_010528_0150C1",
                   "S1C_IW_GRDH_1SDV_20261127T215217_20261127T215231_010528_0150C1"),
  "2026-11-03" = c("S1C_IW_GRDH_1SDV_20261103T215123_20261103T215153_010178_01450F",
                   "S1C_IW_GRDH_1SDV_20261103T215153_20261103T215218_010178_01450F",
                   "S1C_IW_GRDH_1SDV_20261103T215218_20261103T215232_010178_01450F"),
  "2026-10-10" = c("S1C_IW_GRDH_1SDV_20261010T215124_20261010T215153_009828_013950",
                   "S1C_IW_GRDH_1SDV_20261010T215153_20261010T215218_009828_013950",
                   "S1C_IW_GRDH_1SDV_20261010T215218_20261010T215232_009828_013950"))
earlier <- list("2026-12-18" = c("2026-11-24", "2026-10-31", "2026-10-07"),
                "2026-12-21" = c("2026-11-27", "2026-11-03", "2026-10-10"))
source("R/02_taiwan_strait.R")   # frame, land, labels, scale bar and inset, shared with the other maps

stretch <- 1.1   # Mercator stretches distance by about this much here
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
csv <- "data-raw/taiwan_radar_spots.csv"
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
write.csv(spots, "data-raw/taiwan_radar_draft.csv", row.names = FALSE)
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
                    labels = c(paste0("Likely ship (", sum(spots$type == "ship"), ")"),
                               paste0("Same spot on earlier passes (", sum(spots$type == "fixed"), ")"), "Not covered"),
                    guide = guide_legend(override.aes = list(shape = c(21, 21, 22), size = c(3.5, 3.5, 6), alpha = 1, stroke = 0.4),
                                         theme = theme(legend.key.width = unit(0.6, "cm"), legend.key.spacing.x = unit(0.4, "cm"),
                                                       legend.margin = margin(t = 8, b = 16)))))
draw("radar", "Taiwan Strait: December 18 and 21, 2026")
