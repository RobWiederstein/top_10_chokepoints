# alerts to ships per week: attacks, other warnings and advisories, across the UKMTO's whole reporting area
# (the Gulf, the Gulf of Oman, the Red Sea and part of the Indian Ocean; the file does not say which)
# data: United Kingdom Maritime Trade Operations, https://www.ukmto.org/maritime-security-alerts
# the site blocks scripts: to refresh, clear the filters there, export the CSV and save it as data-raw/ukmto_alerts.csv
source("R/map_style.R")   # text sizes, theme and saving, shared by every picture

alerts <- read.csv("data-raw/ukmto_alerts.csv", fileEncoding = "UTF-8-BOM")
alerts$date <- as.Date(alerts$IssueDate, "%d/%m/%Y")
file_end <- max(alerts$date)
# updates repeat an alert's number: keep the first date, and the kind given in the latest update
alerts <- alerts[order(alerts$Reference, alerts$date), ]
first <- alerts[!duplicated(alerts$Reference), ]
last <- alerts[!duplicated(alerts$Reference, fromLast = TRUE), ]
kinds <- c("Attacks", "Other warnings", "Advisories")
kind <- ifelse(last$CategoryType == "Attack", kinds[1], ifelse(last$ProductType == "Advisory", kinds[3], kinds[2]))
# weeks start on Monday
monday <- first$date - (as.integer(format(first$date, "%u")) - 1)
weekly <- as.data.frame(table(week = factor(monday, levels = as.character(seq(min(monday), max(monday), by = 7))),
                              kind = factor(kind, levels = kinds)), responseName = "alerts")
weekly$week <- as.Date(as.character(weekly$week))
print(xtabs(alerts ~ kind, weekly))
print(tail(xtabs(alerts ~ week + kind, weekly), 14))

war <- as.Date("2026-02-28")
top <- max(tapply(weekly$alerts, weekly$week, sum))
p <- ggplot(weekly, aes(week + 3, alerts, fill = kind)) +
  geom_vline(xintercept = war, color = event_grey, linewidth = 0.7) +
  # attacks at the bottom, so their height can be compared from week to week
  geom_col(width = 5.6, position = position_stack(reverse = TRUE), color = "white", linewidth = 0.3) +
  annotate("text", x = war + 4, y = top * 1.12, label = "Iran war begins\nFeb 2026", hjust = 0, vjust = 1, size = 5.2,
           lineheight = 0.95, fontface = "bold", color = "grey20") +
  scale_fill_manual(name = NULL, values = setNames(c(attack_red, warning_orange, quiet_grey), kinds)) +
  scale_x_date(date_breaks = "1 month", date_labels = "%b", expand = expansion(c(0.01, 0.01))) +
  scale_y_continuous(limits = c(0, top * 1.13), breaks = function(l) pretty(c(0, top), 5), expand = expansion(c(0, 0))) +
  labs(title = "Alerts to ships in the Middle East, 2026",
       subtitle = paste("Gulf, Red Sea and nearby waters, through", sub(" 0", " ", format(file_end, "%B %d"))),
       x = NULL, y = "Alerts per week") +
  chart_theme +
  theme(legend.position = "top", legend.justification = "left", legend.text = element_text(size = 15, margin = margin(l = 6, r = 14)))
save_map("output/intro/ship_alerts_weekly.png", p, height = 6)
