# the facts box for one blog post, from output/chokepoint_series.csv
# in a Quarto post: source("R/place_facts.R"), then place_facts("Strait of Hormuz")
place_facts <- function(place, file = "output/chokepoint_series.csv") {
  d <- read.csv(file, na.strings = "")
  d <- d[d$name == place, ]
  stopifnot(nrow(d) == 1)

  link <- function(text, url) ifelse(is.na(url), text, paste0(text, " ([source](", url, "))"))
  width <- if (!is.na(d$narrowest_km) && d$narrowest_km < 1) paste(d$narrowest_km * 1000, "m") else
    paste(d$narrowest_km, "km")
  facts <- c(
    "Bordered by" = gsub(";", ",", d$bordered_by),
    "Opened" = if (!is.na(d$opened)) link(d$opened, d$opened_source),
    "Narrowest point" = if (!is.na(d$narrowest_km)) link(paste(c(width, na.omit(d$narrowest_where)), collapse = ": "), d$width_source),
    "What passes" = link(d$what_passes, d$flow_source),
    "Oil, first half of 2025" = if (!is.na(d$oil_mbd_1h25)) paste(d$oil_mbd_1h25, "million barrels a day"),
    "Countries relying on it" = if (!is.na(d$countries_10pct))
      paste(d$countries_10pct, "send at least a tenth of their sea imports through it"),
    "Another way around" = d$way_around,
    "Main threat" = link(d$threat, d$threat_source))
  knitr::kable(data.frame(names(facts), unname(facts)), col.names = c(place, ""))
}
