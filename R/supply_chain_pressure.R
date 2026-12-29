# strain on the world's supply chains, each month since 1998; zero is the long-run average
# data: Federal Reserve Bank of New York, Global Supply Chain Pressure Index, https://www.newyorkfed.org/research/policy/gscpi
# the numbers are kept in data-raw/source/supply_chain_pressure.csv and never downloaded over;
# the bank revises past months, so to update, move that file aside first
source("R/map_style.R")   # colors, theme and saving, shared with the maps

csv <- "data-raw/source/supply_chain_pressure.csv"
if (!file.exists(csv)) {
  xls <- tempfile(fileext = ".xls")   # the address says xlsx, but the file is the older kind
  download.file("https://www.newyorkfed.org/medialibrary/research/interactives/gscpi/downloads/gscpi_data.xlsx", xls, mode = "wb", quiet = TRUE)
  raw <- readxl::read_excel(xls, "GSCPI Monthly Data")
  raw <- data.frame(date = as.Date(raw$Date, "%d-%b-%Y"), pressure = round(as.numeric(raw$GSCPI), 3))
  write.csv(raw[!is.na(raw$date), ], csv, row.names = FALSE)
}
pressure <- read.csv(csv)
pressure$date <- as.Date(pressure$date)

events <- data.frame(date = as.Date(c("2021-12-31", "2023-11-30", "2026-04-30")), hjust = c(1, 0.5, 0.5),
                     x = as.Date(c("2021-06-30", "2024-08-31", "2026-02-15")), y = c(4.4, 0.95, 2.2),
                     label = c("Covid", "Red Sea\nattacks", "Iran war"))
events <- merge(events, pressure)
p <- ggplot(pressure, aes(date, pressure)) +
  geom_hline(yintercept = 0, color = event_grey, linewidth = 0.6) +
  geom_line(color = main_blue, linewidth = 1.1) +
  geom_point(data = events, color = main_blue, size = 4.5) +
  geom_text(data = events, aes(x, y, label = label, hjust = hjust), fontface = "bold", size = 6.2, lineheight = 0.95) +
  scale_x_date(breaks = as.Date(paste0(seq(2000, 2025, 5), "-01-01")), date_labels = "%Y",
               limits = as.Date(c("1998-01-01", "2027-10-01")), expand = c(0, 0)) +
  scale_y_continuous(breaks = -1:4, limits = c(-1.75, 4.8), expand = c(0, 0)) +
  labs(title = "The Iran war brought the most supply chain strain since 2022", x = NULL, y = NULL,
       subtitle = "Supply chain pressure each month. Zero is the average since 1998; higher means costlier shipping and longer delays.") +
  chart_theme + theme(axis.line.x = element_blank())
save_map("output/intro/supply_chain_pressure.png", p, width = 12, height = 7)
