# the ten most valuable shipping companies on the stock market, billions of US dollars, December 28, 2026
# values: https://companiesmarketcap.com/maritime-transportation/largest-companies-by-market-cap/ except two it gets wrong or leaves out:
#   COSCO Shipping: 12.40 billion Shanghai shares at 18.85 yuan and 2.87 billion Hong Kong shares at HK$18.58 (share counts: company reports, 2026)
#   China Merchants Energy Shipping: 8.07 billion shares at 15.65 yuan. Prices and exchange rates: Yahoo Finance
# COSCO Shipping Energy is 13.5 to 14.3, depending on how its Hong Kong shares are priced
# left out: port, logistics and cruise companies, ADNOC Logistics & Services, and OOCL (13), which COSCO Shipping controls
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

yuan <- 6.6815; hkd <- 7.8381        # to one US dollar
d <- data.frame(company = c("Maersk", "COSCO Shipping", "Hapag-Lloyd", "China Merchants Energy", "NYK Line", "Evergreen", "HMM", "SITC", "Mitsui O.S.K. Lines", "COSCO Shipping Energy"),
                country = c("Denmark", "China", "Germany", "China", "Japan", "Taiwan", "South Korea", "Hong Kong", "Japan", "China"),
                value = c(45.23, 12.40 * 18.85 / yuan + 2.87 * 18.58 / hkd, 24.70, 8.07 * 15.65 / yuan, 17.71, 16.73, 16.67, 15.20, 15.00, 14))
print(d)
stopifnot(!is.unsorted(-d$value))
d$company <- factor(d$company, levels = rev(d$company))
d$label <- paste0("$", round(d$value), "B")

p <- ggplot(d, aes(value, company)) +
  geom_segment(aes(x = 0, xend = value, yend = company), color = quiet_grey, linewidth = 1) +
  geom_point(color = main_blue, size = 5.5) +
  geom_text(aes(label = label), hjust = 0, nudge_x = 1.3, size = 6, fontface = "bold", color = "grey20") +
  geom_text(aes(x = value + 7.4, label = country), hjust = 0, size = 5, color = "grey45") +
  scale_x_continuous(limits = c(-0.6, 62), expand = c(0, 0)) +
  labs(title = "Maersk and COSCO are worth far more than the rest",
       subtitle = "Value on the stock market, December 2026. The biggest container line, MSC, is private", x = NULL, y = NULL) +
  chart_theme +
  theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.text.x = element_blank(), axis.ticks = element_blank(),
        axis.line = element_blank(), axis.text.y = element_text(size = 16, color = "grey10"))
save_map("output/intro/shipping_companies.png", p, height = 6.2)
