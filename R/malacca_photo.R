# photo of ships waiting off Singapore, in the Singapore Strait
# Sentinel-2C, December 5, 2025, 03:21 UTC
source("R/satellite_photo.R")
dir.create("output/malacca", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 06_malacca.R
area <- list(coast = "data-raw/malacca_coast.gpkg",
             frame = c(xmin = 102, ymin = 0.4, xmax = 104.9, ymax = 2.3),
             names = read.csv(text = "
label,lon,lat,type
MALAYSIA,103.3,1.95,land
INDONESIA,102.75,0.75,land
"))

satellite_photo("output/malacca/malacca_photo_singapore.png", "Ships waiting off Singapore", mid = c(103.9, 1.235), km = 24,
                scene = "S2C_MSIL2A_20251205T032131_R118_T48NUG_20251205T065815", area = area)
