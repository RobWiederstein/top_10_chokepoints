# claims at DNK, a Norwegian mutual that insures ships against war, terrorism and piracy, in millions of dollars
# gross claims expenses, before DNK's own insurers pay their share; from its annual reports, 2015 to 2025,
# and its interim report for the third quarter of 2026: https://www.warrisk.no
# starts in 2014: reports before then count claims paid, which is not the same measure
source("R/map_style.R")   # colors, theme and saving, shared with the maps

claims <- data.frame(year = 2014:2026,
                     claims = c(1.7, 0.6, 1.8, -0.1, 1.8, 66.2, -14.1, 1.3, 46.6, 27.5, 5.1, -3.6, 142.9))
events <- data.frame(year = c(2019, 2022, 2023, 2026), claims = c(66.2, 46.6, 27.5, 142.9),
                     x = c(2019, 2022, 2023.25, 2025.75), hjust = c(0.5, 0.5, 0, 1), lift = c(6, 6, 0, 0),
                     label = c("Persian Gulf\n$66M", "Ukraine\n$47M", "Red Sea, Nigeria\n$28M", "Iran war\n$143M"))
p <- ggplot(claims, aes(year, claims)) +
  geom_hline(yintercept = 0, color = event_grey, linewidth = 0.6) +
  geom_segment(aes(xend = year, y = 0, yend = claims), color = quiet_grey, linewidth = 1.4) +
  geom_point(data = subset(claims, year < 2026), color = main_blue, size = 6) +
  geom_point(data = subset(claims, year == 2026), color = main_blue, fill = "white", shape = 21, size = 5.4, stroke = 2) +
  geom_text(data = events, aes(x, claims + lift - ifelse(year == 2026, 12, 0), label = label, hjust = hjust), vjust = ifelse(events$lift > 0, 0, 0.5),
            fontface = "bold", size = 6.2, lineheight = 0.95) +
  scale_x_continuous(breaks = 2014:2026, labels = c(2014:2025, "2026\n(9 months)"), expand = expansion(add = c(0.4, 0.7))) +
  scale_y_continuous(breaks = c(0, 50, 100, 150), labels = c("0", "$50M", "$100M", "$150M"), limits = c(-18, 155)) +
  labs(title = "At one war insurer, claims jump from one hot spot to the next", x = NULL, y = NULL,
       subtitle = "Claims a year at DNK, the Norwegian shipowners' war insurer. Below zero: past claims cost less than expected.") +
  chart_theme + theme(axis.line.x = element_blank(), axis.ticks.x = element_blank(), axis.text.x = element_text(size = 15))
save_map("output/intro/war_claims.png", p, width = 12, height = 7)
