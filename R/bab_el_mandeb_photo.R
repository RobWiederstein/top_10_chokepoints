# photo of the strait between Perim Island and Djibouti
# Sentinel-2A, December 17, 2026, 07:32 UTC
source("R/satellite_photo.R")
dir.create("output/bab_el_mandeb", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 07_bab_el_mandeb.R
area <- list(coast = "data-raw/bab_el_mandeb_coast.gpkg",
             frame = c(xmin = 41.9, ymin = 11.5, xmax = 44.85, ymax = 13.385),
             names = read.csv(text = "
label,lon,lat,type
YEMEN,44.1,13.0,land
DJIBOUTI,42.65,12.0,land
Gulf of Aden,44.1,12.1,water
"))

satellite_photo("output/bab_el_mandeb/bab_el_mandeb_photo.png", "Bab el-Mandeb at Perim Island", mid = c(43.38, 12.61), km = 24,
                scene = c("S2A_MSIL2A_20261217T073231_R049_T38PLV_20261217T110713", "S2A_MSIL2A_20261217T073231_R049_T38PLU_20261217T110713"),
                area = area)
