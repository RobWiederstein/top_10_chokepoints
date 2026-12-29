# ships through each chokepoint per day, January 2019 to now, estimated from ship beacons
# data: UN Global Platform; IMF PortWatch (https://portwatch.imf.org), from the UN's data site, because the IMF's own
# address has asked for a login since late December 2026; Oresund stands in for the Danish Straits
# to refresh, delete data-raw/portwatch_daily.csv and run again
dir.create("data-raw", showWarnings = FALSE)
csv <- "data-raw/portwatch_daily.csv"
places <- c(chokepoint6 = "Strait of Hormuz", chokepoint11 = "Taiwan Strait", chokepoint1 = "Suez Canal",
            chokepoint3 = "Turkish Straits", chokepoint2 = "Panama Canal", chokepoint5 = "Strait of Malacca",
            chokepoint4 = "Bab el-Mandeb", chokepoint8 = "Strait of Gibraltar", chokepoint10 = "Danish Straits",
            chokepoint9 = "Strait of Dover", chokepoint7 = "Cape of Good Hope")   # the detour, for comparison
if (!file.exists(csv)) {
  options(timeout = 300)
  daily <- read.csv(paste0("https://data.humdata.org/dataset/91d28bb8-986d-430c-961c-6a24ecbd66ee/resource/",
                           "cbd17f06-8ab2-4ba4-a666-f7a4bcc9ea3f/download/",
                           "daily-chokepoint-transit-calls-and-shipment-volume-estimates.csv"))
  daily <- daily[daily$portid %in% names(places), ]
  daily$place <- places[daily$portid]
  daily$date <- substr(daily$date, 1, 10)
  daily <- daily[order(match(daily$portid, names(places)), daily$date),
                 c("place", "date", "portid", "n_container", "n_dry_bulk", "n_general_cargo", "n_roro", "n_tanker", "n_total", "capacity")]
  write.csv(daily, csv, row.names = FALSE)
}
daily <- read.csv(csv)
# leave out January 26 to February 2, 2020: counts jump at most places at once, such as 126 ships
# in a day at Panama, which usually has about 32; an error in the source
daily <- daily[daily$date < "2020-01-26" | daily$date > "2020-02-02", ]
daily$year <- as.integer(substr(daily$date, 1, 4))
by_year <- aggregate(cbind(ships = n_total, tankers = n_tanker, containers = n_container) ~ place + year, daily, sum)
by_year$days <- aggregate(n_total ~ place + year, daily, length)$n_total
by_year$ships_per_day <- round(by_year$ships / by_year$days, 1)
by_year <- by_year[order(match(by_year$place, places), by_year$year), ]
write.csv(by_year, "output/traffic_by_year.csv", row.names = FALSE)

# one chart per place: ships per day, 7-day average, with that place's main events
source("R/map_style.R")   # saving, shared with the maps
events <- read.csv(text = "
place,date,kind,label
Strait of Hormuz,2026-02-28,event,Iran war begins|Feb 2026
Taiwan Strait,2022-08-04,event,China's military drills|Aug 2022
Suez Canal,2021-03-23,event,Ever Given|Mar 2021
Suez Canal,2023-11-19,event,Red Sea attacks begin|Nov 2023
Turkish Straits,2022-02-24,event,Russia invades Ukraine|Feb 2022
Turkish Straits,2026-07-01,event,Black Sea ship|attacks surge|Jul 2026
Panama Canal,2023-11-01,event,Drought limits|Nov 2023
Panama Canal,2026-09-03,event,New drought limits|Sep 2026
Strait of Malacca,2021-11-12,data,Counting changed Nov 2021:|the jump is not real growth
Bab el-Mandeb,2023-11-19,event,Red Sea attacks begin|Nov 2023
Bab el-Mandeb,2026-07-20,event,Saudi ships banned|Jul 2026
Strait of Gibraltar,2023-11-19,event,Red Sea attacks begin|Nov 2023
", quote = "")
events$label <- gsub("|", "\n", events$label, fixed = TRUE)
events$date <- as.Date(events$date)
daily$date <- as.Date(daily$date)
folder <- c("Strait of Hormuz" = "hormuz", "Taiwan Strait" = "taiwan", "Suez Canal" = "suez",
            "Turkish Straits" = "turkish_straits", "Panama Canal" = "panama", "Strait of Malacca" = "malacca",
            "Bab el-Mandeb" = "bab_el_mandeb", "Strait of Gibraltar" = "gibraltar", "Danish Straits" = "danish_straits",
            "Strait of Dover" = "dover")

limits <- setNames(rep("", length(folder)), names(folder))
limits["Danish Straits"] <- ". Oresund only, not the Great Belt"
limits["Bab el-Mandeb"] <- ". Misses ships with their beacons off"
titles <- setNames(names(folder), names(folder))
titles["Strait of Hormuz"] <- "Strait of Hormuz: ships with beacons on"

draw_traffic <- function(place) {
  d <- daily[daily$place == place, ]
  d <- d[order(d$date), ]
  # put the left-out days back as gaps, so the 7-day average never spans them
  d <- merge(data.frame(date = seq(min(d$date), max(d$date), by = 1)), d, all.x = TRUE)
  stopifnot(sum(is.na(d$n_total)) == 8)
  d$week <- as.vector(stats::filter(d$n_total, rep(1 / 7, 7)))
  top <- max(d$week, na.rm = TRUE)
  e <- events[events$place == place, ]
  # labels near the right edge go to the left of their line, and so does the one before if it is within three years
  late <- e$date > as.Date("2025-06-01")
  late <- late | c(late[-1] & diff(as.numeric(e$date)) < 3 * 365, FALSE)[seq_along(late)]
  # each unbroken stretch is shaded on its own, so the left-out days stay blank
  d$stretch <- cumsum(is.na(d$week))
  p <- ggplot(d, aes(date, week)) +
    geom_area(data = d[!is.na(d$week), ], aes(group = stretch), fill = main_blue, alpha = 0.18, position = "identity") +
    geom_vline(xintercept = e$date, color = ifelse(e$kind == "data", quiet_grey, event_grey),
               linetype = ifelse(e$kind == "data", "dashed", "solid"), linewidth = 0.7) +
    geom_line(color = main_blue, linewidth = 0.6, na.rm = TRUE) +
    annotate("text", x = e$date + ifelse(late, -25, 25), y = top * 1.24, label = e$label, hjust = as.numeric(late),
             vjust = 1, size = 5.2, lineheight = 0.95, fontface = "bold", color = "grey20") +
    scale_x_date(breaks = as.Date(paste0(2019:2026, "-01-01")), date_labels = "%Y", expand = expansion(c(0.01, 0.02))) +
    scale_y_continuous(limits = c(0, top * 1.25), breaks = function(l) pretty(c(0, top), 5), expand = expansion(c(0, 0))) +
    labs(title = titles[[place]],
         subtitle = paste0("Cargo ships and tankers, 7-day average", limits[place]),
         x = NULL, y = "Ships per day") +
    chart_theme
  # trackers put the oil going through in December 2026 at 60 to 70% of normal, so the flat part is not a closed strait
  if (place == "Strait of Hormuz") {
    p <- p +
      annotate("segment", x = as.Date("2025-12-20"), xend = as.Date("2026-04-15"), y = 22, yend = 9, linewidth = 0.8, color = "grey20",
               arrow = arrow(length = unit(0.25, "cm"), type = "closed")) +
      annotate("text", x = as.Date("2025-12-01"), y = 24, label = "Many ships now cross\nwith beacons off", hjust = 1, size = 5.2,
               lineheight = 0.95, fontface = "bold", color = "grey20")
  }
  save_map(sprintf("output/%s/%s_traffic.png", folder[[place]], folder[[place]]), p, height = 6)
}
for (place in names(folder)) draw_traffic(place)
