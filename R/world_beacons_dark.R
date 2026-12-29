# opening slide: the world's ship signals, glowing on dark blue like the close-ups, with the ten places
# data: World Bank and IMF, commercial ships, 2015 to early 2021; lane_maps.R makes the small file
library(sf)
library(terra)
source("R/map_style.R")   # saving, shared with the other maps
sf_use_s2(FALSE)
view <- c(-97, 143, -47, 75)   # leaves out the middle of the Pacific, to fill the slide

d <- as.data.frame(crop(rast("data-raw/density_world.tif"), ext(view)), xy = TRUE)
names(d)[3] <- "n"
d <- d[d$n > 0, ]
d$n <- log10(d$n)   # log scale, with the ends capped so anchorages do not drown out the lanes
cap <- quantile(d$n, c(0.30, 0.995))
d$n <- pmin(pmax(d$n, cap[1]), cap[2])
# degrees, with east-west distances shrunk to be true at 35.7 degrees north; the map is then the shape of the slide
shrink <- cos(35.7 * pi / 180)
land <- st_geometry(st_read("/vsizip/data-raw/ne_10m_admin_0_countries.zip", quiet = TRUE))
land <- st_set_crs(land, NA) * matrix(c(shrink, 0, 0, 1), 2)
d$x <- d$x * shrink

# label positions are set by hand, on land or quiet water
places <- read.csv(text = "
name,x,y,lx,ly,hjust
Panama Canal,-79.7,9.1,-76,3,0
Gibraltar,-5.6,35.95,-9,31.5,1
Danish Straits,11,55.8,15,60.5,0
Turkish Straits,29,41.1,33,45.5,0
Suez Canal,32.4,30.5,28.5,26,1
Bab el-Mandeb,43.4,12.6,40,7.5,1
Hormuz,56.4,26.5,59,31.5,0
Malacca,101.5,2.7,97,-3,1
Dover,1.5,51,-13,50.5,1
Taiwan Strait,119.5,24.5,115.5,29.5,1
")
places$x <- places$x * shrink
places$lx <- places$lx * shrink
p <- ggplot() +
  geom_raster(data = d, aes(x, y, fill = n)) +
  scale_fill_gradientn(colors = c("#071a2f", "#0f3d66", "#1c7fa6", "#5fd0c5", "#fdf6b2"), guide = "none") +
  geom_sf(data = st_sf(geometry = land), fill = "#16293d", color = "#2c435b", linewidth = 0.15) +
  geom_segment(data = places, aes(x, y, xend = lx, yend = ly), color = "#f6cf4f", linewidth = 0.6) +
  geom_point(data = places, aes(x, y), shape = 21, fill = "#f6cf4f", color = "#071a2f", size = 4.2, stroke = 1) +
  ggrepel::geom_text_repel(data = places, aes(lx, ly, label = name, hjust = hjust), color = "white", fontface = "bold", size = 6.4,
                           bg.color = "#071a2f", bg.r = 0.18, force = 0, force_pull = 0, seed = 1) +
  coord_sf(xlim = view[1:2] * shrink, ylim = view[3:4], expand = FALSE, default_crs = NULL) +
  theme_void(base_family = font) +
  theme(panel.background = element_rect(fill = "#071a2f", color = NA), plot.background = element_rect(fill = "#071a2f", color = NA))
save_map("output/intro/world_beacons_dark.png", p, width = 12, height = 7.5)
