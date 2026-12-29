# natural gas prices in Asia and the US, each trading day: who pays for Hormuz
# data: Yahoo Finance, nearest-month futures on NYMEX (JKM=F, LNG delivered to Japan and Korea; NG=F, Henry Hub in Louisiana)
# the prices are kept in data-raw/source/gas_prices_asia_us.csv and never downloaded over;
# to update, move that file aside first
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

csv <- "data-raw/source/gas_prices_asia_us.csv"
if (!file.exists(csv)) {
  dir.create(dirname(csv), showWarnings = FALSE)
  get_prices <- function(ticker, market) {
    url <- sprintf("https://query1.finance.yahoo.com/v8/finance/chart/%s?interval=1d&period1=%d&period2=%d", ticker,
                   as.integer(as.POSIXct("2019-01-01", tz = "UTC")), as.integer(Sys.time()))
    json <- tempfile(fileext = ".json")
    download.file(url, json, headers = c("User-Agent" = "Mozilla/5.0"), quiet = TRUE)
    r <- jsonlite::fromJSON(json)$chart$result
    data.frame(date = as.Date(as.POSIXct(r$timestamp[[1]], origin = "1970-01-01", tz = "UTC"), tz = "America/New_York"),
               market = market, ticker = ticker, usd_per_million_btu = round(r$indicators$quote[[1]]$close[[1]], 3))
  }
  prices <- rbind(get_prices("JKM=F", "Asia"), get_prices("NG=F", "US"))
  prices <- prices[!is.na(prices$usd_per_million_btu), ]
  prices <- prices[!duplicated(prices[c("date", "market")], fromLast = TRUE), ]
  write.csv(prices, csv, row.names = FALSE)
}
prices <- read.csv(csv)
prices$date <- as.Date(prices$date)
shown <- prices[prices$date >= as.Date("2025-01-01"), ]
through <- max(shown$date)

war <- as.Date("2026-02-28")
colors <- c(Asia = main_blue, US = second_green)
top <- max(shown$usd_per_million_btu)
labels <- data.frame(market = c("Asia", "US"), date = as.Date(c("2026-07-20", "2026-07-20")), y = c(24.5, 5.2),
                     label = c("Asia", "United States"), hjust = c(1, 0.5))
p <- ggplot(shown, aes(date, usd_per_million_btu, color = market)) +
  geom_vline(xintercept = war, color = event_grey, linewidth = 0.7) +
  geom_line(linewidth = 1) +
  geom_text(data = labels, aes(y = y, label = label, hjust = hjust), size = 6, fontface = "bold") +
  annotate("text", x = war - 8, y = top * 1.13, label = "Iran war begins\nFeb 2026", hjust = 1, vjust = 1, size = 5.2,
           lineheight = 0.95, fontface = "bold", color = "grey20") +
  scale_color_manual(values = colors, guide = "none") +
  scale_x_date(breaks = seq(as.Date("2025-01-01"), as.Date("2027-01-01"), by = "3 months"),
               labels = function(x) ifelse(format(x, "%m") == "01", format(x, "%b\n%Y"), format(x, "%b")), expand = expansion(c(0.01, 0.02))) +
  scale_y_continuous(limits = c(0, top * 1.14), breaks = seq(0, 30, 10), labels = function(x) paste0("$", x), expand = expansion(c(0, 0))) +
  labs(title = "Natural gas: Asia's price soared, the US price barely moved",
       subtitle = paste("Futures prices each trading day, through", sub(" 0", " ", format(through, "%B %d, %Y"))),
       x = NULL, y = "Dollars per million BTU") +
  chart_theme
save_map("output/hormuz/hormuz_gas_prices.png", p, height = 6)
