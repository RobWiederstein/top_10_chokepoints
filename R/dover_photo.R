# photo of the narrowest part of the Strait of Dover, with England and France in one picture
# Sentinel-2B, November 13, 2026, 11:02 UTC
source("R/satellite_photo.R")
dir.create("output/dover", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 10_dover.R
area <- list(coast = "data-raw/dover_coast.gpkg",
             frame = c(xmin = -0.3, ymin = 50.3, xmax = 3.3, ymax = 51.7845),
             names = read.csv(text = "
label,lon,lat,type
ENGLAND,0.4,51.2,land
FRANCE,2.3,50.6,land
"))

# 54 km across, wider than the other photos, so that both shores fit
satellite_photo("output/dover/dover_photo.png", "England and France across the strait", mid = c(1.477, 51.005), km = 54,
                scene = c("S2B_MSIL2A_20261113T110219_R094_T31UCS_20261113T132904",
                          "S2B_MSIL2A_20261113T110219_R094_T31UDS_20261113T132904"), area = area, corner = "bottom left")
