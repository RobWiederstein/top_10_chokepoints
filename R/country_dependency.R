# share of each country's sea imports that passes through each chokepoint
# data: Verschuur, Lumma & Hall (2025), Nature Communications, 2022 trade, CC BY 4.0
# https://zenodo.org/records/19663059 (corrected version)
dir.create("output/intro", showWarnings = FALSE, recursive = TRUE)

dir.create("data-raw", showWarnings = FALSE)
csv <- "data-raw/country_import_dependency.csv"
if (!file.exists(csv)) {
  download.file(paste0("https://zenodo.org/api/records/19663059/files/", basename(csv), "/content"),
                csv, mode = "wb")
}
imports <- read.csv(csv)
imports$canal[imports$canal == "Suez canal"] <- "Suez Canal"

# the EU counts as one; its figures include sea trade between members
eu <- c("AUT", "BEL", "BGR", "HRV", "CYP", "CZE", "DNK", "EST", "FIN", "FRA", "DEU", "GRC", "HUN",
        "IRL", "ITA", "LVA", "LTU", "LUX", "MLT", "NLD", "POL", "PRT", "ROU", "SVK", "SVN", "ESP", "SWE")
places <- list(China = "CHN", EU = eu, India = "IND", Indonesia = "IDN",
               Japan = "JPN", Korea = "KOR", Nigeria = "NGA")

# percent of a place's sea imports through each chokepoint; v = value, q = weight
pct <- function(iso, unit) {
  d <- imports[imports$iso3 %in% iso, ]
  sea <- unique(d[c("iso3", paste0(unit, "_sea_predict"))])
  through <- tapply(d[[paste0(unit, "_canal")]], factor(d$canal, sort(unique(imports$canal))),
                    sum, na.rm = TRUE)
  through[is.na(through)] <- 0
  100 * through / sum(sea[[2]])
}
by_value <- sapply(places, pct, unit = "v")
by_weight <- sapply(places, pct, unit = "q")

# every country except the US, one country one vote: how many send at least
# a tenth of their sea imports (by value) through each chokepoint
others <- imports[imports$iso3 != "USA" & !is.na(imports$share_canal_v_mar), ]
countries_10pct <- tapply(others$share_canal_v_mar >= 0.10, others$canal, sum)

rank_table <- function(m) {
  d <- data.frame(chokepoint = rownames(m), round(m, 1),
                  places_10pct = rowSums(m >= 10), average = round(rowMeans(m), 1),
                  world_10pct = as.vector(countries_10pct[rownames(m)]), row.names = NULL)
  d[order(-d$places_10pct, -d$average), ]
}
value_table <- rank_table(by_value)
weight_table <- rank_table(by_weight)
write.csv(value_table, "output/intro/dependency_by_value.csv", row.names = FALSE)
write.csv(weight_table, "output/intro/dependency_by_weight.csv", row.names = FALSE)
