# attacks on ships in and around the Red Sea per month, November 2023 to now, with the two Houthi campaigns marked
# data: Wikipedia, "Houthi attacks on commercial vessels" (CC BY-SA 4.0); it includes attacks that missed
# to refresh, delete data-raw/wikipedia_houthi_attacks.html, run again, and check the later attacks below
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

page <- "data-raw/wikipedia_houthi_attacks.html"
if (!file.exists(page)) {
  download.file("https://en.wikipedia.org/wiki/Houthi_attacks_on_commercial_vessels", page, mode = "wb")
}
tables <- rvest::html_table(rvest::html_elements(rvest::read_html(page), "table.wikitable"), header = FALSE)
listed <- as.data.frame(tables[[which.max(sapply(tables, nrow))]])
listed <- listed[grepl("^[0-9]+$", listed[[1]]), ]
# an attack over two days, such as "7–8 July 2025", counts on the first
listed_day <- as.Date(sub("\u2013[0-9]+", "", listed[[2]]), "%d %B %Y")
stopifnot(!anyNA(listed_day))

# the list stops on August 11, 2026; later ones are from news reports gathered at
# https://redseatracker.com/houthi-attacks-on-ships-2026/ and nobody has claimed them
later <- as.Date(c("2026-10-04",    # tanker, explosions close by, south of Mokha
                   "2026-12-16",    # tanker Lilac, northeast of Djibouti
                   "2026-12-20"))   # tanker at the Jazan oil terminal
later <- later[later > max(listed_day)]
day <- c(listed_day, later)
through <- as.Date("2026-12-27")    # when the news reports were last checked

months <- seq(as.Date("2023-11-01"), through, by = "month")
monthly <- data.frame(month = months, attacks = as.vector(table(factor(format(day, "%Y-%m"), levels = format(months, "%Y-%m")))))
stopifnot(sum(monthly$attacks) == length(day))
print(monthly[monthly$attacks > 0, ], row.names = FALSE)

top <- max(monthly$attacks)
periods <- data.frame(start = as.Date(c("2023-11-01", "2026-07-01")), end = as.Date(c("2025-10-01", "2027-01-01")))
periods$n <- sapply(1:2, function(i) sum(day >= periods$start[i] & day < periods$end[i]))
stopifnot(sum(periods$n) == length(day))
periods$label <- paste0(c("Gaza war: many\ncountries' ships\n", "Blockade of\nSaudi Arabia\n"), periods$n, " attacks")
periods$x <- as.Date(c("2025-09-20", "2026-06-20"))
p <- ggplot(monthly) +
  geom_rect(data = periods, aes(xmin = start, xmax = end), ymin = 0, ymax = top * 1.2, fill = "grey93") +
  geom_hline(yintercept = seq(5, 15, 5), color = "grey85", linewidth = 0.5) +
  geom_col(aes(month + 14, attacks), width = 24, fill = attack_red) +
  geom_text(data = periods, aes(x, top * 1.16, label = label), hjust = 1, vjust = 1, size = 5.2, lineheight = 0.95,
            fontface = "bold", color = "grey20") +
  scale_x_date(breaks = as.Date(c("2024-01-01", "2025-01-01", "2026-01-01", "2027-01-01")), date_labels = "%Y", expand = expansion(c(0.01, 0.01))) +
  scale_y_continuous(limits = c(0, top * 1.2), breaks = seq(0, 15, 5), expand = expansion(c(0, 0))) +
  labs(title = "Attacks on ships in and around the Red Sea",
       subtitle = paste("Includes attacks that missed, November 2023 to", sub(" 0", " ", format(through, "%B %d, %Y"))),
       x = NULL, y = "Attacks per month") +
  chart_theme
save_map("output/bab_el_mandeb/bab_el_mandeb_strikes_monthly.png", p, height = 6)
