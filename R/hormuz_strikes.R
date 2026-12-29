# attacks on ships in and around the Strait of Hormuz since March 1, 2026
# data: International Maritime Organization, confirmed incidents
# (https://www.imo.org/en/mediacentre/hottopics/pages/middle-east-highlighted-incidents.aspx)
# to refresh, delete data-raw/imo_incidents.html and run again
source("R/01_hormuz.R")   # the frame, land, labels and inset of the elevation map

page <- "data-raw/imo_incidents.html"
if (!file.exists(page)) {
  download.file("https://www.imo.org/en/mediacentre/hottopics/pages/middle-east-highlighted-incidents.aspx", page, mode = "wb")
}
html <- rvest::read_html(page)
clean <- function(x) trimws(gsub("[[:space:]\u00a0\u200b]+", " ", x))
tables <- rvest::html_table(rvest::html_elements(html, "table"), header = TRUE)
attacks <- as.data.frame(tables[[which.max(sapply(tables, nrow))]])
names(attacks) <- c("date", "ship", "location", "description")
attacks[] <- lapply(attacks, clean)
as_at <- regmatches(clean(rvest::html_text(html)), regexpr("(?<=incidents as at )[0-9]+ [A-Z][a-z]+ [0-9]{4}(?=: [0-9]+)",
                                                         clean(rvest::html_text(html)), perl = TRUE))
as_at <- as.Date(as_at, "%d %B %Y")

# places the IMO measures from, checked against OpenStreetMap; the pattern is how the IMO spells them
from <- read.csv(text = "
pattern,lon,lat
Khasab,56.25,26.18
Lima,56.42,25.94
Kumzar,56.41,26.34
Dibba,56.27,25.60
Khor Fakkan,56.36,25.34
Fujairah,56.36,25.13
Sohar,56.75,24.36
Shinas,56.47,24.74
Muscat,58.59,23.61
Ash Shishah,56.40,26.27
Umm Al-Fayarin,56.55,26.18
Dahit,56.451,26.310
al.Kha[iy]mah,55.95,25.79
Mina Saqr,56.055,25.975
Al Jazeera,55.79,25.71
Dubai,55.30,25.27
Port Rashid,55.28,25.27
Jebel Ali,55.03,25.01
Doha,51.53,25.29
Ras Laffan,51.53,25.90
Madinat ash Shamal,51.20,26.13
Port of Bahrain,50.61,26.20
Al Jub[ae][iy]l,49.66,27.01
Khafji,48.50,28.42
Al.Faw,48.47,29.98
Umm Qasr,47.95,30.03
Khor Al Zubair Port,47.87,30.19
Basrah Oil Terminal,48.81,29.68
Lavan Island,53.36,26.81
Kish Island,53.98,26.54
Sirik,57.11,26.52
Chabahar,60.64,25.29
")
# the first match wins, so Dibba Al-Fujairah is Dibba
hit <- sapply(attacks$location, function(l) which(sapply(from$pattern, grepl, x = l, ignore.case = TRUE))[1])
attacks$lon <- from$lon[hit]
attacks$lat <- from$lat[hit]

# distance in nautical miles and direction, such as "19NM northeast of Khasab, Oman"
part <- function(pattern) {
  m <- regmatches(attacks$location, regexec(pattern, attacks$location, ignore.case = TRUE))
  sapply(m, function(x) if (length(x)) x[2] else NA)
}
nm <- as.numeric(part("([0-9.]+) ?NM"))
way <- tolower(gsub("-", "", part("NM ((north|south)?-?(east|west)?|NW)[ ]+(from|of)")))
bearing <- c(north = 0, northeast = 45, east = 90, southeast = 135, south = 180, southwest = 225,
             west = 270, northwest = 315, nw = 315)[way]
# attacks at a named port or anchorage go on the port; the rest need both a distance and a direction
at_port <- is.na(nm) & grepl("Near|Anchorage|Berth|Jubayl", attacks$location, ignore.case = TRUE)
attacks$placed <- !is.na(hit) & (at_port | (!is.na(nm) & !is.na(bearing)))
nm[at_port] <- 0
bearing[at_port] <- 0
north <- nm * 1.852 * cos(bearing * pi / 180) / 110.6
east <- nm * 1.852 * sin(bearing * pi / 180) / (111.3 * cos(attacks$lat * pi / 180))
attacks$lon <- ifelse(attacks$placed, attacks$lon + east, NA)
attacks$lat <- ifelse(attacks$placed, attacks$lat + north, NA)

# circles 12 km in radius, about as exact as the reports
placed <- add_xy(attacks[attacks$placed, ])
circles <- st_buffer(st_as_sf(placed, coords = c("x", "y"), crs = 3857), 12000 / cos(placed$lat * pi / 180))
near <- placed$x > bb["xmin"] & placed$x < bb["xmax"] & placed$y > bb["ymin"] & placed$y < bb["ymax"]
message(nrow(attacks), " attacks; ", nrow(placed), " placed; ", sum(near), " on the map; ",
        sum(attacks$location == "Strait of Hormuz"), " say only Strait of Hormuz")
port <- places[places$type == "port", ]
island <- places[places$type == "island", ]
p <- ggplot() +
  annotation_raster(as.raster(land_img), bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]) +
  geom_sf(data = land, fill = NA, color = "grey35", linewidth = 0.15) +
  geom_sf(data = borders, color = "grey30", linewidth = 0.4) +
  geom_sf(data = circles, aes(fill = "strike"), color = "#8a3c00", linewidth = 0.3, alpha = 0.45, key_glyph = "point") +
  scale_fill_manual(name = NULL, values = attack_red,
                    labels = sprintf("Approximate place of an attack (%d of %d)", sum(near), nrow(attacks))) +
  geom_point(data = port, aes(x, y), color = "black", size = 2.5) +
  # city names sit a fixed 8.3 km above their dots
  halo(data = port, mapping = aes(x, y + 8300, label = name, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
  halo(data = island, mapping = aes(x, y, label = name), size = city_size) +
  halo(data = land_names, mapping = aes(x, y, label = name), size = land_size, color = "grey25", force = 0, force_pull = 0) +
  water_label(water_names) +
  annotate("rect", xmin = bar_x[1] - 500, xmax = bar_x[3] + 500, ymin = bar$y - 500, ymax = bar$y + 2500, fill = "white") +
  annotate("rect", xmin = bar_x[-3], xmax = bar_x[-1], ymin = bar$y, ymax = bar$y + 2000,
           fill = c("black", "white"), color = "black", linewidth = 0.3) +
  halo(data = data.frame(x = bar_x, y = bar$y + 6000, label = c("0", "25", "50 km"), hjust = c(0.5, 0.5, 0.25)),
       mapping = aes(x, y, label = label, hjust = hjust), size = city_size, force = 0, force_pull = 0) +
  annotation_custom(ggplotGrob(inset), corner$x[1], corner$x[2], corner$y[1], corner$y[2]) +
  coord_sf(crs = 3857, xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], expand = FALSE) +
  guides(fill = guide_legend(override.aes = list(shape = 21, size = 7))) +
  labs(title = paste("Attacks on ships near Hormuz, March 1 to", sub(" 0", " ", format(as_at, "%B %d, %Y")))) +
  map_theme +
  theme(panel.background = element_rect(fill = "#b9d9ee", color = NA), legend.text = element_text(size = 15),
        legend.key = element_blank())
save_map("output/hormuz/hormuz_strikes.png", p)

# attacks per week: every one on the list, including those too vague to map; weeks start on Monday
day <- as.Date(paste(attacks$date, "2026"), "%d %B %Y")
stopifnot(!anyNA(day))
monday <- day - (as.integer(format(day, "%u")) - 1)
weeks <- seq(min(monday), max(monday), by = 7)
weekly <- data.frame(week = weeks, attacks = as.vector(table(factor(monday, levels = as.character(weeks)))))
print(weekly)
war <- as.Date("2026-02-28")
top <- max(weekly$attacks)
p <- ggplot(weekly, aes(week + 3, attacks)) +
  geom_vline(xintercept = war, color = event_grey, linewidth = 0.7) +
  geom_col(width = 5.6, fill = attack_red) +
  annotate("text", x = war + 4, y = top * 1.12, label = "Iran war begins\nFeb 2026", hjust = 0, vjust = 1, size = 5.2,
           lineheight = 0.95, fontface = "bold", color = "grey20") +
  scale_x_date(date_breaks = "1 month", date_labels = "%b", expand = expansion(c(0.01, 0.01))) +
  scale_y_continuous(limits = c(0, top * 1.13), breaks = function(l) pretty(c(0, top), 5), expand = expansion(c(0, 0))) +
  labs(title = "Attacks on ships near Hormuz, 2026",
       subtitle = paste("The strait, the Gulf and the Gulf of Oman, through", sub(" 0", " ", format(as_at, "%B %d"))),
       x = NULL, y = "Attacks per week") +
  chart_theme
save_map("output/hormuz/hormuz_strikes_weekly.png", p, height = 6)
