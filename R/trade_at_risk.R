# how much trade each chokepoint puts at risk in an average year
# data: Verschuur, Lumma and Hall (2025), "expected value of trade disrupted", CC BY 4.0, https://zenodo.org/records/19663059
# estimated from past events, before the 2026 Iran war
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

csv <- "data-raw/chokepoint_systemic_trade_risk.csv"
if (!file.exists(csv)) download.file(paste0("https://zenodo.org/records/19663059/files/", basename(csv)), csv, mode = "wb")
risk <- read.csv(csv)

# the file has one row for each country, so every trade is in it twice: once for the seller, once for the buyer
billions <- tapply(risk$trade_at_risk_v, risk$canal, sum, na.rm = TRUE) / 2 / 1e9
stopifnot(abs(sum(billions) - 191.4) < 0.2)   # the total in the paper
places <- c("Bab el-Mandeb Strait" = "Bab el-Mandeb", "Suez Canal" = "Suez Canal", "Taiwan Strait" = "Taiwan Strait",
            "Malacca Strait" = "Malacca", "Panama Canal" = "Panama Canal", "Bosporus Strait" = "Turkish Straits",
            "Strait of Hormuz" = "Hormuz", "Gibraltar Strait" = "Gibraltar", "Oresund Strait" = "Danish Straits",
            "Dover Strait" = "Dover")
d <- data.frame(place = unname(places), value = as.vector(billions[names(places)]))
d$place <- reorder(d$place, d$value)
d$label <- ifelse(d$value < 0.1, "about $0B", ifelse(d$value < 10, sprintf("$%.1fB", d$value), sprintf("$%.0fB", d$value)))
print(d)

p <- ggplot(d, aes(value, place)) +
  geom_segment(aes(x = 0, xend = value, yend = place), color = quiet_grey, linewidth = 1) +
  geom_point(color = main_blue, size = 5.5) +
  geom_text(aes(label = label), hjust = 0, nudge_x = 1.3, size = 6, fontface = "bold", color = "grey20") +
  scale_x_continuous(limits = c(-0.8, 68), expand = c(0, 0)) +
  labs(title = "The Red Sea route puts the most trade at risk",
       subtitle = "Trade expected to be disrupted in an average year.\nEstimated before the 2026 Iran war, so Hormuz looks safer than it is now", x = NULL, y = NULL) +
  chart_theme +
  theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.text.x = element_blank(), axis.ticks = element_blank(),
        axis.line = element_blank(), axis.text.y = element_text(size = 17, color = "grey10"))
save_map("output/intro/trade_at_risk.png", p, height = 6)
