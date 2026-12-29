# find likely ships in every Sentinel-1 pass over Hormuz (track 166) for the six months
# before and after the Iran war began on February 28, 2026
# writes one small file per pass to data-raw/radar_passes/; run it again to fill any gaps
library(sf)
library(terra)

dir.create("data-raw/radar_passes", showWarnings = FALSE)
api <- "https://planetarycomputer.microsoft.com/api/"
say <- function(...) cat(format(Sys.time(), "%H:%M:%S"), ..., "\n")
Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR", GDAL_HTTP_MAX_RETRY = 5, GDAL_HTTP_RETRY_DELAY = 5)

# same frame as the other Hormuz maps
bb <- st_bbox(c(xmin = 54.75, ymin = 25.6, xmax = 57.9, ymax = 27.45), crs = 4326) |>
  st_as_sfc() |> st_transform(3857) |> st_bbox()

# list the passes, a month at a time
starts <- seq(as.Date("2025-08-28"), as.Date("2026-07-28"), by = "month")
ends <- c(starts[-1] - 1, as.Date("2026-08-27"))
items <- do.call(rbind, lapply(seq_along(starts), function(i) {
  f <- jsonlite::fromJSON(paste0(api, "stac/v1/search?collections=sentinel-1-grd&bbox=54.75,25.6,57.9,27.45&limit=500",
                                 "&datetime=", starts[i], "T00:00:00Z/", ends[i], "T23:59:59Z"))$features
  data.frame(id = f$id, date = substr(f$properties$datetime, 1, 10), track = f$properties$`sat:relative_orbit`)
}))
items <- unique(items[items$track == 166, ])
passes <- split(items$id, items$date)
# take dates from both periods in turn, so an early stop still leaves a fair mix
war <- "2026-02-28"
turn <- ave(seq_along(passes), names(passes) >= war, FUN = seq_along)
passes <- passes[order(turn)]
say(length(passes), "passes:", sum(names(passes) < war), "before,", sum(names(passes) >= war), "after")

tif <- function(id) paste0("data-raw/radar_", id, ".tif")
download <- function(id) {
  if (file.exists(tif(id))) return(invisible())
  token <- jsonlite::fromJSON(paste0(api, "sas/v1/token/sentinel-1-grd"))$token
  href <- jsonlite::fromJSON(paste0(api, "stac/v1/collections/sentinel-1-grd/items/", id))$assets$vh$href
  part <- paste0(tif(id), ".part")
  ok <- system2("timeout", c("900", "gdalwarp", "-q", "-overwrite", "-of", "GTiff", "-tps", "-t_srs", "EPSG:3857",
    "-te", format(bb[c("xmin", "ymin", "xmax", "ymax")], digits = 12), "-tr", 22, 22, "-r", "bilinear",
    "-ovr", "NONE", "-srcnodata", 0, "-dstnodata", 0, "-wm", 800, "-co", "COMPRESS=DEFLATE",
    shQuote(paste0("/vsicurl/", href, "?", token)), part))
  if (ok != 0) stop("download failed: ", id)
  file.rename(part, tif(id))
}

# open water: at least 1.5 km from land (Mercator stretches distance by about 1.12 here)
water <- "data-raw/hormuz_open_water.tif"
if (!file.exists(water)) {
  first <- passes[[1]][1]
  download(first)
  land <- st_transform(st_read("data-raw/hormuz_coast.gpkg", quiet = TRUE), 3857)
  near <- rasterize(vect(st_buffer(land, 1500 * 1.12)), rast(rast(tif(first))), background = 0)
  writeRaster(near == 0, water, datatype = "INT1U", overwrite = TRUE)
}

# likely ships in one tile: much brighter than the water around them, at least 4 cells in size
min_cells <- 4
find_ships <- function(e, ids) {
  r <- Reduce(cover, lapply(ids, function(id) crop(rast(tif(id)), e)))
  sea <- mask(r, crop(rast(water), e), maskvalues = c(0, NA))
  if (is.na(global(sea, "max", na.rm = TRUE)[1, 1])) return(NULL)
  local <- resample(aggregate(sea, 40, fun = "median", na.rm = TRUE), r, method = "bilinear")
  bright <- ifel(sea > 4 * local & sea > 110, 1, NA)
  if (is.na(global(bright, "max", na.rm = TRUE)[1, 1])) return(NULL)
  cells <- as.data.frame(c(patches(bright, directions = 8), sea), xy = TRUE, na.rm = TRUE)
  names(cells) <- c("x", "y", "id", "v")
  out <- aggregate(cbind(x, y) ~ id, cells, mean)
  out$n <- as.vector(table(cells$id)[as.character(out$id)])
  out$peak <- as.vector(tapply(cells$v, cells$id, max)[as.character(out$id)])
  out[out$n >= min_cells, c("x", "y", "n", "peak")]
}
xs <- seq(bb["xmin"], bb["xmax"], length.out = 5)
ys <- seq(bb["ymin"], bb["ymax"], length.out = 5)
tiles <- expand.grid(i = 1:4, j = 1:4)

one_pass <- function(day) {
  csv <- paste0("data-raw/radar_passes/", day, ".csv")
  if (file.exists(csv)) return(invisible())
  tryCatch({
    ids <- passes[[day]]
    for (id in ids) download(id)
    d <- do.call(rbind, lapply(seq_len(nrow(tiles)), function(k) {
      i <- tiles$i[k]; j <- tiles$j[k]
      find_ships(ext(xs[i], xs[i + 1], ys[j], ys[j + 1]), ids)
    }))
    # where the pass has data, on a coarse grid of about 3 km
    seen <- Reduce(cover, lapply(ids, function(id) aggregate(rast(tif(id)), 150, fun = "max", na.rm = TRUE)))
    writeRaster(!is.na(seen), sub("csv$", "tif", csv), datatype = "INT1U", overwrite = TRUE)
    # bright parts within 500 m of each other are one ship; keep the middle of the group
    g <- cutree(hclust(dist(d[c("x", "y")]), "single"), h = 500 * 1.12)
    d <- data.frame(date = day, satellite = substr(ids[1], 1, 3), x = tapply(d$x, g, mean), y = tapply(d$y, g, mean),
                    n = tapply(d$n, g, sum), peak = tapply(d$peak, g, max))
    write.csv(d, csv, row.names = FALSE)
    say(day, nrow(d), "likely ships")
  }, error = function(e) say(day, "FAILED:", conditionMessage(e)))
}
for (try in 1:3) invisible(parallel::mclapply(names(passes), one_pass, mc.cores = 2, mc.preschedule = FALSE))
done <- file.exists(paste0("data-raw/radar_passes/", names(passes), ".csv"))
say("finished:", sum(done), "of", length(passes), "passes; missing:", names(passes)[!done])
