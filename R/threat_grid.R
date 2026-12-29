# which of eight threats puts trade at risk at each chokepoint, in an average year
# data: Verschuur, Lumma and Hall (2025), CC BY 4.0, https://zenodo.org/records/19663059; the file is fetched by R/trade_at_risk.R
# estimated from past events; conflicts between countries are counted only through 2014
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

risk <- read.csv("data-raw/chokepoint_systemic_trade_risk.csv")
threats <- c(geopolitical = "Conflict\nbetween\ncountries", conflict = "Regional\nconflict", piracy = "Piracy", terrorist = "Terrorism",
             blockage = "Blockage", TC = "Cyclones", drought = "Drought", EQ = "Earthquake")
places <- c("Bab el-Mandeb Strait" = "Bab el-Mandeb", "Suez Canal" = "Suez Canal", "Taiwan Strait" = "Taiwan Strait",
            "Malacca Strait" = "Malacca", "Panama Canal" = "Panama Canal", "Bosporus Strait" = "Turkish Straits",
            "Strait of Hormuz" = "Hormuz", "Gibraltar Strait" = "Gibraltar", "Oresund Strait" = "Danish Straits",
            "Dover Strait" = "Dover")
# every trade is in the file twice, once for the seller and once for the buyer
billions <- sapply(names(threats), function(t) tapply(risk[[paste0("trade_at_risk_", t, "_v")]], risk$canal, sum, na.rm = TRUE)) / 2 / 1e9
stopifnot(abs(sum(billions) - 191.4) < 0.2)   # the total in the paper
billions <- billions[names(places), ]
print(round(billions, 2))

d <- data.frame(place = factor(rep(places, ncol(billions)), levels = rev(places)),
                x = rep(seq_along(threats), each = nrow(billions)), value = as.vector(billions))
sizes <- c("Under $0.1 billion", "$0.1 to 1 billion", "$1 to 10 billion", "Over $10 billion")
d$size <- cut(d$value, c(-1, 0.1, 1, 10, Inf), labels = sizes)
d$label <- ifelse(d$value >= 1, sprintf("$%.0fB", d$value), "")
p <- ggplot(d, aes(x, place)) +
  geom_tile(aes(fill = size), color = "white", linewidth = 1.6) +
  geom_text(aes(label = label, color = value > 10), size = 5.6, fontface = "bold") +
  annotate("text", x = sort(unique(d$x)), y = 10.65, label = threats, vjust = 0, size = 4.9, lineheight = 0.9, color = "grey10") +
  scale_fill_manual(name = NULL, values = setNames(c("#eef1f4", "#c5dcec", "#7fb5d8", main_blue), sizes), drop = FALSE) +
  scale_color_manual(values = c(`TRUE` = "white", `FALSE` = "#071a2f"), guide = "none") +
  scale_y_discrete(expand = expansion(add = c(0.5, 1.9))) + scale_x_continuous(expand = c(0, 0)) +
  labs(title = "Each chokepoint faces its own threats", subtitle = "Trade expected to be disrupted in an average year. Estimated before the 2026 Iran war", x = NULL, y = NULL) +
  chart_theme +
  theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.text.x = element_blank(), axis.ticks = element_blank(), axis.line = element_blank(),
        axis.text.y = element_text(size = 16, color = "grey10"), legend.position = "bottom", legend.text = element_text(size = 13, margin = margin(l = 5, r = 12)))
save_map("output/intro/threat_grid.png", p, height = 6.7)
