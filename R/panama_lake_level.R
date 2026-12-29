# the level of Gatun Lake, which feeds the Panama Canal's locks: one line a year since 1965,
# with 2023 to 2026 and the canal's own forecast marked
# data: Panama Canal Authority, https://evtms-rpts.pancanal.com/eng/h2o/index.html
source("R/map_style.R")   # saving, shared with the maps

site <- "https://evtms-rpts.pancanal.com/eng/h2o/"
files <- c(level = "Download_Gatun_Lake_Water_Level_History.csv", forecast = "Gatun_Water_Level_Projection.csv")
paths <- file.path("data-raw", c("gatun_lake_level.csv", "gatun_lake_forecast.csv"))
# delete both files to get newer ones; the forecast changes often and covers about two months
for (i in 1:2) if (!file.exists(paths[i])) download.file(paste0(site, files[i]), paths[i], mode = "wb")

level <- setNames(read.csv(paths[1]), c("date", "feet"))
level$date <- as.Date(level$date)
stopifnot(all(diff(level$date) == 1))   # no missing days, so every average covers 7 days in a row
# 7-day average, centered as in the traffic charts; taken before splitting into years, so it runs across January 1
level$feet <- as.vector(stats::filter(level$feet, rep(1 / 7, 7)))
level <- level[!is.na(level$feet), ]
forecast <- read.csv(paths[2], skip = 2, strip.white = TRUE)[1:2]
forecast <- data.frame(date = as.Date(forecast[[1]], "%m/%d/%Y"), feet = forecast[[2]])

# every year on the same January to December axis, in meters like the maps
on_axis <- function(d) {
  d <- d[format(d$date, "%m-%d") != "02-29", ]
  d$year <- as.integer(format(d$date, "%Y"))
  d$day <- as.Date(paste0("2023-", format(d$date, "%m-%d")))
  d$meters <- d$feet * 0.3048
  d
}
level <- on_axis(level)
forecast <- on_axis(forecast)
# red for 2023, when the water was low
colors <- c("2023" = attack_red, "2024" = second_green, "2025" = extra_purple, "2026" = main_blue)
marked <- level[level$year %in% names(colors), ]

labels <- read.csv(text = "
day,meters,label,year,hjust
2023-09-28,24.08,2023,2023,0.5
2023-03-22,24.32,2024,2024,0.5
2023-03-13,26.97,2026,2026,0
2023-06-08,26.52,2025,2025,0.5
2023-01-28,25.15,Forecast for|early 2027,2026,0.5
2023-05-24,23.87,2016: the lowest,2016,0
", colClasses = c(year = "character"))
labels$day <- as.Date(labels$day)
labels$label <- sub("|", "\n", labels$label, fixed = TRUE)

p <- ggplot(level, aes(day, meters, group = year)) +
  geom_line(color = background_grey, linewidth = 0.35) +
  geom_line(data = marked, aes(color = factor(year)), linewidth = 1.3) +
  geom_line(data = forecast, color = colors[["2026"]], linewidth = 1.3, linetype = "22") +
  geom_label(data = labels, aes(label = label, color = year, hjust = hjust), size = 5.6, fontface = "bold", lineheight = 0.9,
             fill = "white", linewidth = 0, label.padding = unit(0.12, "lines"), alpha = 0.85) +
  scale_color_manual(values = c(colors, "2016" = "grey45"), guide = "none") +
  scale_x_date(breaks = as.Date(sprintf("2023-%02d-01", 1:12)), date_labels = "%b", expand = expansion(c(0.01, 0.01))) +
  labs(title = "Gatun Lake: water level through the year",
       subtitle = "7-day average; each grey line is a year since 1965", x = NULL, y = "Meters above sea level") +
  chart_theme + theme(axis.text.x = element_text(hjust = 0))
save_map("output/panama/panama_lake_level.png", p, height = 6)
