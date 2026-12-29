# how two container lines' forecasts of their 2026 profit changed after the Strait of Hormuz closed, in billions of dollars
# operating profit (EBIT); Maersk's is before restructuring costs
# first forecasts: annual reports for 2025, Maersk page 25 and Hapag-Lloyd page 41
# November forecasts: Maersk interim report Q3 2026, page 6; Hapag-Lloyd quarterly report 9M 2026, page 17
source("R/map_style.R")   # colors, theme and saving, shared with the maps

forecasts <- data.frame(name = rep(c("Maersk", "Hapag-Lloyd"), each = 2), when = rep(c("Early 2026", "November 2026"), 2),
                        y = c(2.18, 1.82, 1.18, 0.82), low = c(-1.5, 8.0, -1.5, 2.0), high = c(1.0, 8.5, 0.5, 2.4))
forecasts$color <- ifelse(forecasts$when == "Early 2026", quiet_grey, main_blue)
forecasts$text <- ifelse(forecasts$when == "Early 2026", "grey30", main_blue)
dollars <- function(x) ifelse(x < 0, sprintf("\u2212$%.1fB", -x), sprintf("$%.1fB", x))
p <- ggplot(forecasts) +
  geom_vline(xintercept = 0, color = event_grey, linewidth = 0.9) +
  geom_segment(aes(x = low, xend = high, y = y, color = color), linewidth = 6) +
  geom_text(aes(high + 0.2, y, label = paste(dollars(low), "to", dollars(high)), color = text,
                fontface = ifelse(when == "Early 2026", "plain", "bold")), hjust = 0, size = 6.6) +
  geom_text(aes(-1.75, y, label = when, color = text), hjust = 1, size = 6) +
  geom_text(data = unique(forecasts["name"]), aes(-6.2, c(2, 1), label = name), hjust = 0, size = 7.4, fontface = "bold") +
  annotate("text", x = c(-0.15, 0.15), y = 0.5, label = c("Loss", "Profit"), hjust = c(1, 0), size = 5.8, color = "grey30") +
  scale_color_identity() +
  scale_x_continuous(limits = c(-6.2, 11.8), expand = c(0, 0)) +
  scale_y_continuous(limits = c(0.4, 2.5), expand = c(0, 0)) +
  labs(title = "With Hormuz closed, container lines raised their profit forecasts", x = NULL, y = NULL,
       subtitle = "Expected operating profit for 2026. Jammed ports and strong demand also raised prices.") +
  chart_theme +
  theme(axis.text = element_blank(), axis.ticks = element_blank(), axis.line = element_blank(), panel.grid.major = element_blank())
save_map("output/hormuz/line_forecasts.png", p, width = 12, height = 7)
