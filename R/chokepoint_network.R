# network graph of who depends on which chokepoint: chokepoints on the left, the 15 biggest
# importers by sea on the right, and a line for the imports that pass through
# data: Verschuur, Lumma & Hall (2025), 2022 trade, downloaded by country_dependency.R
# the Danish Straits are the Oresund only
source("R/map_style.R")   # saving, shared with the maps
dir.create("output/intro", showWarnings = FALSE, recursive = TRUE)

imports <- read.csv("data-raw/country_import_dependency.csv")
places <- c("Strait of Hormuz" = "Hormuz", "Taiwan Strait" = "Taiwan Strait", "Suez canal" = "Suez Canal",
            "Bosporus Strait" = "Turkish Straits", "Panama Canal" = "Panama Canal", "Malacca Strait" = "Malacca",
            "Bab el-Mandeb Strait" = "Bab el-Mandeb", "Gibraltar Strait" = "Gibraltar",
            "Oresund Strait" = "Danish Straits", "Dover Strait" = "Dover")
smallest <- 25     # billion dollars; thinner lines are left out
depends <- 0.30    # share of a country's sea imports that gets the strong color

# nodes: the biggest importers by sea, with names from Natural Earth
totals <- unique(imports[c("iso3", "v_sea_predict")])
totals <- head(totals[order(-totals$v_sea_predict), ], 15)
world <- sf::st_drop_geometry(sf::st_read("/vsizip/data-raw/ne_10m_admin_0_countries.zip", quiet = TRUE))
totals$name <- world$NAME[match(totals$iso3, world$ADM0_A3)]
totals$name[totals$iso3 == "USA"] <- "United States"

# edges: chokepoint to country, weighted by dollars of imports
edges <- imports[imports$canal %in% names(places) & imports$iso3 %in% totals$iso3, ]
edges <- data.frame(from = unname(places[edges$canal]), to = totals$name[match(edges$iso3, totals$iso3)],
                    value = edges$v_canal / 1e9, share = edges$share_canal_v_mar)

# order each side by where its lines go, back and forth until settled, so fewer lines cross
left <- tapply(edges$value, edges$from, sum)
left[] <- rank(-left)
for (i in 1:50) {
  right <- tapply(edges$value * left[edges$from], edges$to, sum) / tapply(edges$value, edges$to, sum)
  right[] <- rank(right)
  left <- tapply(edges$value * right[edges$to], edges$from, sum) / tapply(edges$value, edges$from, sum)
  left[] <- rank(left)
}
spread <- function(r) 1 - (r - 1) / (length(r) - 1)   # first at the top
nodes <- rbind(data.frame(name = names(left), x = 0, y = spread(left)),
               data.frame(name = names(right), x = 1, y = spread(right)))

# each line is an S-curve between its two nodes
edges <- edges[edges$value >= smallest, ]
edges <- edges[order(edges$share >= depends, edges$value), ]   # strong ones drawn last, on top
t <- seq(0, 1, length.out = 60)
lines <- do.call(rbind, lapply(seq_len(nrow(edges)), function(i) {
  y <- nodes$y[match(c(edges$from[i], edges$to[i]), nodes$name)]
  data.frame(id = i, x = t, y = y[1] + (y[2] - y[1]) * (3 * t^2 - 2 * t^3),
             value = edges$value[i], strong = edges$share[i] >= depends)
}))

p <- ggplot() +
  geom_path(data = lines, aes(x, y, group = id, linewidth = value, color = strong), alpha = 0.8, lineend = "butt") +
  geom_point(data = nodes, aes(x, y), size = 5, shape = 21, fill = ifelse(nodes$x == 0, chokepoint_red, "grey15"), color = "white", stroke = 1.2) +
  geom_text(data = nodes, aes(x + ifelse(x == 0, -0.03, 0.03), y, label = name, hjust = ifelse(x == 0, 1, 0)),
            size = city_size, fontface = "bold", color = "grey15") +
  annotate("text", x = c(0, 1), y = 1.075, label = c("Chokepoint", "Importing country"), hjust = c(1, 0),
           size = city_size, color = "grey40") +
  scale_linewidth(name = "Imports a year", limits = c(0, 800), range = c(0, 7), breaks = c(50, 200, 800),
                  labels = c("$50 billion", "$200 billion", "$800 billion"),
                  guide = guide_legend(override.aes = list(color = "grey55"), order = 1)) +
  scale_color_manual(name = NULL, values = c("FALSE" = background_grey, "TRUE" = main_blue), breaks = "TRUE",
                     labels = "30% or more of the country's sea imports",
                     guide = guide_legend(override.aes = list(linewidth = 4), order = 2)) +
  coord_cartesian(xlim = c(-0.42, 1.42), ylim = c(-0.02, 1.09), clip = "off") +
  labs(title = "Chokepoint Trade Dependencies") +
  map_theme +
  theme(panel.border = element_blank(), legend.box = "vertical", legend.key.width = unit(1.4, "cm"),
        legend.spacing.y = unit(0, "cm"))
save_map("output/intro/chokepoint_network.png", p, height = 9)
write.csv(edges[order(-edges$value), ], "output/intro/chokepoint_network.csv", row.names = FALSE)
