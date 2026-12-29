# 100 containers standing for the world's traded goods by weight, colored by whether they go by sea
# "over 80 per cent" by volume: UN Trade and Development (UNCTAD), Review of Maritime Transport 2023 and 2026
#   https://unctad.org/publication/review-maritime-transport-2026
source("R/map_style.R")   # text sizes, saving, shared by every picture

boxes <- expand.grid(row = 1:10, column = 1:10)
boxes$sea <- seq_len(nrow(boxes)) <= 80      # fills whole columns from the left
ribs <- do.call(rbind, lapply(seq(0.12, 0.88, length.out = 9), function(at) transform(boxes, x = column * 2.5 + at * 2.3)))
p <- ggplot(boxes) +
  geom_rect(aes(xmin = column * 2.5, xmax = column * 2.5 + 2.3, ymin = row, ymax = row + 0.86, fill = sea)) +
  geom_segment(data = ribs, aes(x = x, xend = x, y = row + 0.12, yend = row + 0.74), color = "white", alpha = 0.28, linewidth = 0.5) +
  annotate("text", x = 2.5, y = 11.6, label = "By sea: more than 80", hjust = 0, size = 7.5, fontface = "bold", color = main_blue) +
  annotate("text", x = 22.5, y = 11.6, label = "All other", hjust = 0, size = 7.5, fontface = "bold", color = "grey40") +
  scale_fill_manual(values = c(`TRUE` = main_blue, `FALSE` = "#b4bcc4"), guide = "none") +
  coord_cartesian(xlim = c(2.4, 27.5), ylim = c(0.9, 12.1), expand = FALSE) +
  labs(title = "Most of what the world trades goes by ship", subtitle = "Of every 100 tons of goods traded between countries") +
  chart_theme +
  theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.text = element_blank(), axis.title = element_blank(),
        axis.ticks = element_blank(), axis.line = element_blank(), panel.border = element_blank())
save_map("output/intro/trade_by_sea.png", p, height = 6.2)
