# photos of the two narrows, the Bosporus at Istanbul and the Dardanelles at Çanakkale, at the same scale
# Sentinel-2B, December 17, 2026, 09:03 UTC, both from the same pass
source("R/satellite_photo.R")
dir.create("output/turkish_straits", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 04_turkish_straits.R
area <- list(coast = "data-raw/turkish_straits_coast.gpkg",
             frame = c(xmin = 25.7, ymin = 39.655, xmax = 29.7, ymax = 41.645),
             names = read.csv(text = "
label,lon,lat,type
Black Sea,29.05,41.45,water
Sea of Marmara,28.2,40.75,water
TURKEY,28.1,40.05,land
"))

satellite_photo("output/turkish_straits/turkish_straits_photo_bosporus.png", "Bosporus at Istanbul", mid = c(29.05, 41.075), km = 24,
                scene = "S2B_MSIL2A_20261217T090309_R007_T35TPF_20261217T112554", area = area)
satellite_photo("output/turkish_straits/turkish_straits_photo_dardanelles.png", "Dardanelles at Çanakkale", mid = c(26.39, 40.16), km = 24,
                scene = "S2B_MSIL2A_20261217T090309_R007_T35TME_20261217T112554", area = area)
