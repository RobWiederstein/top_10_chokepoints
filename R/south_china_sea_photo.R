# photos of four disputed reefs and islands, one for each place named on the map;
# Mischief Reef stands for the Spratly Islands and Woody Island for the Paracel Islands
source("R/satellite_photo.R")
dir.create("output/south_china_sea", showWarnings = FALSE, recursive = TRUE)

# needs the coastline file made by 10_south_china_sea.R
area <- list(coast = "data-raw/south_china_sea_coast.gpkg",
             frame = c(xmin = 106.5, ymin = 7.3, xmax = 123.5, ymax = 18.2),
             names = read.csv(text = "
label,lon,lat,type
VIETNAM,108.8,13.8,land
PHILIPPINES,120.5,16.9,land
"))
photo <- function(name, ...) satellite_photo(paste0("output/south_china_sea/south_china_sea_photo_", name, ".png"), ..., area = area)

# Sentinel-2C, September 16, 2026, 02:25 UTC
photo("scarborough", "Scarborough Shoal", mid = c(117.745, 15.156), km = 27, corner = "bottom left",
      scene = "S2C_MSIL2A_20260916T022531_R046_T50PNB_20260916T055253")
# Sentinel-2B, July 6, 2026, 02:35 UTC
photo("second_thomas", "Second Thomas Shoal", mid = c(115.88, 9.728), km = 32,
      scene = "S2B_MSIL2A_20260706T023529_R089_T50PLR_20260706T044858")
# Sentinel-2B, July 6, 2026, 02:35 UTC; the reef sits on the seam of two scenes
photo("mischief_reef", "Mischief Reef, Spratly Islands", mid = c(115.55, 9.91), km = 20,
      scene = c("S2B_MSIL2A_20260706T023529_R089_T50PLS_20260706T044858",
                "S2B_MSIL2A_20260706T023529_R089_T50PLR_20260706T044858"))
# Sentinel-2B, August 21, 2026, 02:55 UTC
photo("woody_island", "Woody Island, Paracel Islands", mid = c(112.35, 16.835), km = 10,
      scene = "S2B_MSIL2A_20260821T025519_R032_T49QFU_20260821T064129")
