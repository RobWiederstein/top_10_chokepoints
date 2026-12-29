# photos of the two big crossings: the Great Belt Bridge, which crosses the deep-water lane,
# and the Oresund Bridge, which becomes a tunnel so that ships can pass over it
# Sentinel-2A, September 22, 2026, 10:27 UTC
source("R/satellite_photo.R")
dir.create("output/danish_straits", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 09_danish_straits.R
area <- list(coast = "data-raw/danish_straits_coast.gpkg",
             frame = c(xmin = 9.4, ymin = 54.3, xmax = 14.45, ymax = 56.188),
             names = read.csv(text = "
label,lon,lat,type
DENMARK,11.75,55.5,land
SWEDEN,13.7,55.75,land
"))

satellite_photo("output/danish_straits/danish_straits_photo_great_belt.png", "Great Belt Bridge", mid = c(11.045, 55.335), km = 17,
                scene = "S2A_MSIL2A_20260922T102701_R108_T32UPG_20260922T171012", area = area)

# Sentinel-2A, September 22, 2026, 10:27 UTC
satellite_photo("output/danish_straits/danish_straits_photo_oresund.png", "Oresund Bridge and tunnel", mid = c(12.79, 55.565), km = 24,
                scene = "S2A_MSIL2A_20260922T102701_R108_T33UUB_20260922T171012", area = area)
