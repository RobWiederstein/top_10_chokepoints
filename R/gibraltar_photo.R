# photo of the narrowest part of the Strait of Gibraltar, with Spain and Morocco in one picture
# Sentinel-2B, December 26, 2026, 11:14 UTC
source("R/satellite_photo.R")
dir.create("output/gibraltar", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 08_gibraltar.R
area <- list(coast = "data-raw/gibraltar_coast.gpkg",
             frame = c(xmin = -7.4, ymin = 35, xmax = -3.85, ymax = 36.885),
             names = read.csv(text = "
label,lon,lat,type
SPAIN,-5.2,36.6,land
MOROCCO,-5.4,35.35,land
"))

# 32 km across, wider than the other photos, so that both shores fit
satellite_photo("output/gibraltar/gibraltar_photo.png", "Spain and Morocco across the strait", mid = c(-5.49, 35.957), km = 32,
                scene = "S2B_MSIL2A_20261226T111409_R137_T30STE_20261226T132721", area = area, corner = "bottom left")
