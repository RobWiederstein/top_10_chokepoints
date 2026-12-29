# the level of Gatun Lake again, with the very strong El Ninos marked; lines run May to April, so each
# one holds the rainy season, the dry season after it, and one whole El Nino, which peaks near December
# data: Panama Canal Authority; NOAA Oceanic Nino Index (ONI), https://www.cpc.ncep.noaa.gov
source("R/map_style.R")   # saving, shared with the maps

level <- setNames(read.csv("data-raw/gatun_lake_level.csv"), c("date", "feet"))   # from panama_lake_level.R
level$date <- as.Date(level$date)
level$feet <- as.vector(stats::filter(level$feet, rep(1 / 7, 7)))   # 7-day average, centered
level <- level[!is.na(level$feet), ]
forecast <- read.csv("data-raw/gatun_lake_forecast.csv", skip = 2, strip.white = TRUE)[1:2]
forecast <- data.frame(date = as.Date(forecast[[1]], "%m/%d/%Y"), feet = forecast[[2]])

on_axis <- function(d) {
  d <- d[format(d$date, "%m-%d") != "02-29", ]
  month <- as.integer(format(d$date, "%m"))
  d$start <- as.integer(format(d$date, "%Y")) - (month < 5)   # the year each May to April line begins
  d$day <- as.Date(paste0(ifelse(month < 5, 2023, 2022), format(d$date, "-%m-%d")))
  d$meters <- d$feet * 0.3048
  d
}
level <- on_axis(level)
forecast <- on_axis(forecast)
level <- level[level$start >= 1965, ]   # the first full line

# strength: the highest three-month ONI from Aug-Oct to Jan-Mar, where 2.0 or more is very strong
oni_txt <- "data-raw/oni.txt"
if (!file.exists(oni_txt)) download.file("https://www.cpc.ncep.noaa.gov/data/indices/oni.ascii.txt", oni_txt)
oni <- read.table(oni_txt, header = TRUE)
oni <- oni[oni$SEAS %in% c("ASO", "SON", "OND", "NDJ", "DJF", "JFM"), ]
peak <- tapply(oni$ANOM, oni$YR - (oni$SEAS %in% c("DJF", "JFM")), max)
level$peak <- round(as.vector(peak[as.character(level$start)]), 1)   # NOAA rates to one decimal
very_strong <- level[level$peak >= 2, ]

labels <- read.csv(text = "
day,meters,label
2022-09-14,24.08,2023-24
2022-06-26,24.78,2015-16
2022-08-29,24.95,1997-98
2023-04-11,24.76,1982-83
2022-08-28,25.42,2026-27
2023-02-22,25.22,Forecast
")
labels$day <- as.Date(labels$day)

p <- ggplot(level, aes(day, meters, group = start)) +
  geom_line(color = background_grey, linewidth = 0.35) +
  geom_line(data = very_strong, color = main_blue, linewidth = 1.1) +
  geom_line(data = forecast, aes(day, meters), inherit.aes = FALSE, color = main_blue, linewidth = 1.1, linetype = "22") +
  geom_label(data = labels, aes(day, meters, label = label), inherit.aes = FALSE, color = "grey20", size = 5,
             fontface = "bold", fill = "white", linewidth = 0, label.padding = unit(0.1, "lines"), alpha = 0.85) +
  scale_x_date(breaks = seq(as.Date("2022-05-01"), by = "month", length.out = 12), date_labels = "%b", expand = expansion(c(0.01, 0.01))) +
  labs(title = "Gatun Lake: low water follows a very strong El Niño",
       subtitle = "7-day average; grey lines are the other years since 1965", x = NULL, y = "Meters above sea level") +
  chart_theme + theme(axis.text.x = element_text(hjust = 0))
save_map("output/panama/panama_lake_el_nino.png", p, height = 6)
