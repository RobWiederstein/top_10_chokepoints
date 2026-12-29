# three ships drawn to scale, against the size limits of the Panama and Suez canals
# Panama, newer locks: 370.33 m long, 51.25 m wide, 15.24 m deep (canal notice N-1-2026, at normal lake level)
#   https://pancanal.com/wp-content/uploads/2021/08/N01-2026-Vessel-Requirements_BMV.pdf
# Suez: 77.5 m wide, 20.1 m deep, and width times depth under water no more than 1,006 square meters
#   Suez Canal Authority, Rules of Navigation 2020, table 2 (60 m wide: 16.76 m deep)
#   https://www.suezcanal.gov.eg/FlipPDFFiles/RulesOfNavigation/files/basic-html/page77.html
# ships: Port of Hamburg (Rio Madeira), Wikipedia (Ever Given); the supertanker is a typical 300,000 ton one, not one ship
source("R/map_style.R")   # text sizes, saving, shared by every picture

ships <- data.frame(name = c("Rio Madeira", "Ever Given", "Typical supertanker"),
                    note = c("286 m long, the ship you just saw", "400 m long, blocked Suez in 2021", "333 m long, 2 million barrels of oil"),
                    long = c(286.45, 399.94, 333), wide = c(40, 58.8, 60), deep = c(13.77, 16, 20.8), above = c(10.4, 16.9, 9.2),
                    bow = c(0.2, 0.2, 0.09), row = c(88, 53, 18))
ships$panama <- ships$long <= 370.33 & ships$wide <= 51.25 & ships$deep <= 15.24
ships$suez_deep <- pmin(20.1, 1006 / ships$wide)
ships$suez <- ships$wide <= 77.5 & ships$deep <= ships$suez_deep
ships$panama_says <- c("Fits", "Too long, wide and deep", "Too wide and deep")
ships$suez_says <- c("Fits", "Fits", "Too deep when full")
print(ships[c("name", "panama", "suez", "suez_deep")])
stopifnot(ships$panama == (ships$panama_says == "Fits"), ships$suez == (ships$suez_says == "Fits"))

yes <- main_blue
no <- chokepoint_red
top_scale <- 0.205                       # units a meter, seen from above
front <- 0.5                         # units a meter, seen from the front
left <- 3
at <- c(panama = 122, suez = 172)    # middle of each column

from_above <- do.call(rbind, lapply(seq_len(nrow(ships)), function(i) with(ships[i, ], {
  l <- long * top_scale; h <- wide * top_scale / 2; b <- l * (1 - bow); curve <- sin(seq(0, pi / 2, length.out = 60))
  data.frame(ship = name, x = left + c(0, b + (l - b) * curve, rev(b + (l - b) * curve), 0),
             y = row + c(h, h * sqrt(1 - curve^1.7), -rev(h * sqrt(1 - curve^1.7)), -h))
})))
p <- ggplot()
for (i in seq_len(nrow(ships))) for (canal in names(at)) {
  s <- ships[i, ]; x <- at[[canal]]; water <- s$row + 3; fits <- s[[canal]]
  half <- (if (canal == "panama") 51.25 else 77.5) / 2 * front
  floor <- water - (if (canal == "panama") 15.24 else s$suez_deep) * front
  w <- s$wide / 2 * front
  p <- p + annotate("rect", xmin = x - half, xmax = x + half, ymin = floor, ymax = water, fill = "#b9d9ee") +
    annotate("rect", xmin = x - w, xmax = x + w, ymin = water - s$deep * front, ymax = water + s$above * front,
             fill = if (fits) yes else no, alpha = 0.88) +
    annotate("path", x = x + c(-half, -half, half, half), y = c(water + 2, floor, floor, water + 2), color = "grey15", linewidth = 1.3) +
    annotate("text", x = x, y = water - 13.4, label = s[[paste0(canal, "_says")]], size = 5.6, fontface = "bold", color = if (fits) yes else no)
}
p <- p +
  geom_polygon(data = from_above, aes(x, y, group = ship), fill = "#53677c") +
  annotate("segment", x = left + 370.33 * top_scale, xend = left + 370.33 * top_scale, y = 6, yend = 103, linetype = "22", color = "grey30", linewidth = 0.7) +
  annotate("text", x = left + 370.33 * top_scale, y = 107, label = "Panama's length limit", size = 4.8, color = "grey30") +
  annotate("text", x = left, y = ships$row + 11, label = ships$name, hjust = 0, size = 6.2, fontface = "bold") +
  annotate("text", x = left, y = ships$row - 9.6, label = ships$note, hjust = 0, size = 5, color = "grey30") +
  annotate("text", x = at, y = 109, label = c("Panama Canal", "Suez Canal"), size = 6.6, fontface = "bold") +
  annotate("text", x = at, y = 104, label = "seen from the front", size = 4.8, color = "grey30") +
  coord_fixed(xlim = c(0, 196), ylim = c(1, 112), expand = FALSE) +
  labs(title = "The biggest ships fit through fewer places", subtitle = "Fully loaded ships and the largest size each canal allows, to scale.\nFront views are enlarged") +
  chart_theme +
  theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.text = element_blank(), axis.title = element_blank(),
        axis.ticks = element_blank(), axis.line = element_blank(), panel.border = element_blank())
save_map("output/intro/ship_size_limits.png", p, height = 6.6)
