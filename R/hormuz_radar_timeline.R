# likely ships in the narrow part of the Strait of Hormuz on each radar pass
# reads output/hormuz/hormuz_radar_counts.csv, made by hormuz_radar_change.R
source("R/map_style.R")   # saving, shared with the maps

d <- read.csv("output/hormuz/hormuz_radar_counts.csv")
d$date <- as.Date(d$date)
war <- as.Date("2026-02-28")
avg <- tapply(d$narrow_part, d$period, mean)
means <- data.frame(x = c(min(d$date), war), xend = c(war, max(d$date)), y = avg[c("before", "after")])
low <- d[which.min(d$narrow_part), ]
high <- d[d$period == "after", ]
high <- high[which.max(high$narrow_part), ]
note <- rbind(low, high)
note$label <- paste0(format(note$date, "%b %e: "), note$narrow_part)
note$label <- gsub(" +", " ", note$label)

p <- ggplot(d, aes(date, narrow_part)) +
  geom_segment(data = means, aes(x = x, xend = xend, y = y, yend = y), color = quiet_grey, linetype = "dashed") +
  geom_vline(xintercept = war, color = event_grey, linewidth = 0.7) +
  geom_line(color = main_blue, linewidth = 0.8) +
  geom_point(color = main_blue, size = 2) +
  annotate("text", x = war + 4, y = 84, label = "Iran war begins, Feb 28", hjust = 0, size = 5.6,
           fontface = "bold", color = "grey20") +
  annotate("text", x = min(d$date), y = 74, label = paste("Average before:", round(avg["before"])),
           hjust = 0, size = 5.4, color = "grey30") +
  annotate("text", x = max(d$date), y = 7, label = paste("Average after:", round(avg["after"])),
           hjust = 1, size = 5.4, color = "grey30") +
  geom_text(data = note, aes(label = label), vjust = c(2, -1.1), size = 5.2, color = main_blue) +
  scale_x_date(date_breaks = "1 month", labels = function(x) ifelse(format(x, "%m") %in% c("01", "09") & !duplicated(format(x, "%Y")),
                                                                    format(x, "%b\n%Y"), format(x, "%b"))) +
  scale_y_continuous(limits = c(0, 88), breaks = seq(0, 80, 20), expand = expansion(c(0, 0))) +
  labs(title = "Ships in the Strait of Hormuz fell by more than half",
       subtitle = "Seen by radar in the narrow part of the strait, about every 6 days",
       x = NULL, y = "Likely ships") +
  chart_theme
save_map("output/hormuz/hormuz_ships_timeline.png", p, height = 6)
