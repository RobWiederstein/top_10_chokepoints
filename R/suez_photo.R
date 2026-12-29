# photos of ships in the Suez Canal's Great Bitter Lake and off Suez
# Sentinel-2C, December 13, 2026, 08:33 UTC
source("R/satellite_photo.R")
dir.create("output/suez", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 03_suez_canal.R
area <- list(coast = "data-raw/suez_coast.gpkg",
             frame = c(xmin = 30.75, ymin = 29.63, xmax = 34.15, ymax = 31.55),
             names = read.csv(text = "
label,lon,lat,type
Mediterranean Sea,32.95,31.42,water
EGYPT,31.5,30.45,land
SINAI,33.4,30.45,land
"))

satellite_photo("output/suez/suez_photo_lake.png", "Great Bitter Lake, Suez Canal", mid = c(32.392, 30.322), km = 21,
                scene = "S2C_MSIL2A_20261213T083341_R021_T36RVU_20261213T120823", area = area, corner = "top right")
satellite_photo("output/suez/suez_photo_anchorage.png", "Ships off Suez", mid = c(32.575, 29.862), km = 26,
                scene = c("S2C_MSIL2A_20261213T083341_R021_T36RVU_20261213T120823",
                          "S2C_MSIL2A_20261213T083341_R021_T36RVT_20261213T120823"), area = area, corner = "top right")

# the Ever Given stuck in the canal, from the International Space Station, March 27, 2021
# NASA photo ISS064-E-48480, public domain; used as is, with a 1400 px copy for the blog
jpg <- "output/suez/suez_ever_given.jpg"
if (!file.exists(jpg)) {
  download.file("https://upload.wikimedia.org/wikipedia/commons/3/3f/Ever_Given_in_Suez_Canal_viewed_from_ISS.jpg",
                jpg, mode = "wb")
}
gdal_utils("translate", jpg, "output/suez/blog/suez_ever_given.webp", config_options = c(GDAL_PAM_ENABLED = "NO"),
           options = c("-q", "-of", "WEBP", "-outsize", "1400", "0", "-r", "lanczos", "-co", "QUALITY=85"))
