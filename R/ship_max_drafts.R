# the four ship sizes named after chokepoints, and how deep each may sit in the water
# Malaccamax and Baltimax: Wikipedia, https://en.wikipedia.org/wiki/Malaccamax and /Baltimax
# Suezmax: Suez Canal Authority, Rules of Navigation 2020, table 2, for ships up to about 50 m wide; wider ships are allowed less
# Neopanamax: Panama Canal notice N-1-2026, newer locks at normal lake level
source("R/map_style.R")   # colors, theme and saving, shared with the maps

ships <- data.frame(name = c("Malaccamax", "Suezmax", "Baltimax", "Neopanamax"),
                    place = c("Strait of Malacca", "Suez Canal", "Danish Straits", "Panama Canal"),
                    draft = c(20.5, 20.1, 15.4, 15.24), x = 1:4)
p <- ggplot(ships) +
  annotate("rect", xmin = 0.45, xmax = 4.55, ymin = -25, ymax = 0, fill = "#b9d9ee", alpha = 0.45) +
  annotate("segment", x = 0.45, xend = 4.55, y = 0, yend = 0, color = main_blue, linewidth = 1.3) +
  geom_segment(aes(x = x, xend = x, y = 0, yend = -draft), color = quiet_grey, linewidth = 1.6) +
  geom_point(aes(x, -draft), color = main_blue, size = 8) +
  geom_text(aes(x + 0.09, -draft, label = paste(round(draft, 1), "m")), hjust = 0, fontface = "bold", size = 6.6) +
  geom_text(aes(x, 3, label = name), fontface = "bold", size = 7, vjust = 0) +
  geom_text(aes(x, 1, label = place), size = 5.6, color = "grey30", vjust = 0) +
  scale_x_continuous(limits = c(0.45, 4.55), expand = c(0, 0)) +
  scale_y_continuous(breaks = c(0, -10, -20), labels = abs, limits = c(-25, 5.5), expand = c(0, 0), name = "Meters below the water line") +
  labs(title = "Ships are built to just fit a chokepoint", x = NULL, subtitle = "The deepest each size can sit in the water, fully loaded") +
  chart_theme +
  theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(), axis.line.x = element_blank(), panel.grid.major = element_blank())
save_map("output/intro/ship_max_drafts.png", p, width = 12, height = 7)
