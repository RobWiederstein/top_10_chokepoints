# photos of the Panama Canal: ships waiting in the Pacific, and ships in Gatun Lake
# Sentinel-2B, December 24, 2026, 15:45 UTC; needs the coastline file made by 05_panama_canal.R
source("R/satellite_photo.R")
dir.create("output/panama", showWarnings = FALSE, recursive = TRUE)

area <- list(coast = "data-raw/panama_coast.gpkg",
             frame = c(xmin = -81.25, ymin = 8.03, xmax = -78.1, ymax = 10.068),
             names = read.csv(text = "
label,lon,lat,type
Caribbean Sea,-80.4,9.75,water
Pacific Ocean,-79.7,8.4,water
PANAMA,-78.75,9.2,land
"))
scene <- c("S2B_MSIL2A_20261224T154549_R111_T17PPK_20261224T191327",
           "S2B_MSIL2A_20261224T154549_R111_T17PPL_20261224T191327")

satellite_photo("output/panama/panama_photo_anchorage.png", "Ships off Panama City", mid = c(-79.52, 8.87), km = 26,
                scene = scene, area = area, corner = "top right")
satellite_photo("output/panama/panama_photo_lake.png", "Gatun Lake and Locks", mid = c(-79.87, 9.225), km = 24,
                scene = scene, area = area)
