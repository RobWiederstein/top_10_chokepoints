# growth in container imports by region in 2025, percent; trade inside each region is left out
# Maersk Annual Report 2025, pages 14 and 15; the last quarter is Maersk's estimate
source("R/map_style.R")   # colors, theme and saving, shared with the maps

imports <- data.frame(region = c("Africa", "Latin America", "Europe", "West Central Asia", "Oceania", "Far East Asia", "North America"),
                      growth = c(16, 12, 9, 9, 1, -1, -1), y = 7:1)
imports$color <- ifelse(imports$growth < 0, attack_red, main_blue)
p <- ggplot(imports) +
  geom_vline(xintercept = 0, color = event_grey, linewidth = 0.6) +
  geom_segment(aes(x = 0, xend = growth, y = y, yend = y), color = quiet_grey, linewidth = 1.4) +
  geom_point(aes(growth, y, color = color), size = 7) +
  geom_text(aes(growth + ifelse(growth < 0, -0.45, 0.45), y, hjust = ifelse(growth < 0, 1, 0),
                label = sprintf("%s%d%%", ifelse(growth < 0, "\u2212", "+"), abs(growth))), fontface = "bold", size = 6.6) +
  scale_color_identity() +
  scale_y_continuous(breaks = imports$y, labels = imports$region, expand = expansion(add = 0.6)) +
  scale_x_continuous(limits = c(-3.4, 18), expand = c(0, 0)) +
  labs(title = "In the year of US tariffs, most of the world imported more", x = NULL, y = NULL,
       subtitle = "Change in container imports, 2024 to 2025. World container trade grew about 5%.") +
  chart_theme +
  theme(axis.text.x = element_blank(), axis.ticks = element_blank(), axis.line = element_blank(),
        axis.text.y = element_text(size = 19, color = "black"), panel.grid.major = element_blank())
save_map("output/intro/container_imports.png", p, width = 12, height = 7)
