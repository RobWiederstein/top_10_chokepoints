# builds chokepoint_series.csv, one row per chokepoint; NA means not known yet or no map yet
# place_facts.R turns one row into the facts box for a blog post
library(tibble)

# sources used more than once
eia <- "https://www.eia.gov/international/content/analysis/special_topics/World_Oil_Transit_Chokepoints/"
verschuur <- "https://doi.org/10.1038/s41467-025-65403-w"
cfr <- "https://www.cfr.org/reports/conflicts-to-watch-in-2027"

# short facts: one row per place
# detour: how far ships must go if it closes; long is over 5,000 km (Verschuur et al. 2025)
# countries_10pct: countries, not counting the US, that send at least a tenth of their
#   sea imports through it (country_dependency.R); the Danish Straits use Oresund
places <- tribble(
  ~id, ~post, ~name,                 ~type,    ~narrowest_km, ~oil_mbd_1h25, ~detour, ~countries_10pct, ~image,
  1,   2,     "Strait of Hormuz",    "strait", 39,            20.9,          "none",  31,               "output/hormuz/hormuz_elevation.png",
  2,   3,     "Taiwan Strait",       "strait", 130,           NA,            "short", 81,               "output/taiwan/taiwan_elevation.png",
  3,   4,     "Suez Canal",          "canal",  0.205,         4.9,           "long",  110,              "output/suez/suez_elevation.png",
  4,   5,     "Turkish Straits",     "strait", 0.7,           3.7,           "none",  49,               "output/turkish_straits/turkish_straits_elevation.png",
  5,   6,     "Panama Canal",        "canal",  0.192,         2.3,           "long",  34,               "output/panama/panama_elevation.png",
  6,   7,     "Strait of Malacca",   "strait", 2.7,           23.2,          "short", 117,              "output/malacca/malacca_elevation.png",
  7,   8,     "Bab el-Mandeb",       "strait", NA,            4.2,           "long",  114,              "output/bab_el_mandeb/bab_el_mandeb_elevation.png",
  8,   9,     "Strait of Gibraltar", "strait", 14,            NA,            "long",  112,              "output/gibraltar/gibraltar_elevation.png",
  9,   10,    "Danish Straits",      "strait", 4,             4.9,           "none",  18,               "output/danish_straits/danish_straits_elevation.png",
  10,  11,    "Strait of Dover",     "strait", 33,            NA,            "short", 70,               "output/dover/dover_elevation.png"
)

# longer text and source links, grouped by field so places are easy to compare
details <- tribble(
  ~field,            ~id, ~value,
  "bordered_by",     1,   "Iran; Oman",
  "bordered_by",     2,   "China; Taiwan",
  "bordered_by",     3,   "Egypt",
  "bordered_by",     4,   "Turkey",
  "bordered_by",     5,   "Panama",
  "bordered_by",     6,   "Indonesia; Malaysia; Singapore",
  "bordered_by",     7,   "Yemen; Djibouti; Eritrea",
  "bordered_by",     8,   "Spain; Morocco; United Kingdom (Gibraltar)",
  "bordered_by",     9,   "Denmark; Sweden",
  "bordered_by",     10,  "United Kingdom; France",

  # only the canals; the straits are natural
  "opened",          3,   "November 17, 1869; second lane along part of it, August 6, 2015",
  "opened",          5,   "August 15, 1914; larger locks, June 26, 2016",
  "opened_source",   3,   "https://en.wikipedia.org/wiki/Suez_Canal",
  "opened_source",   5,   "https://en.wikipedia.org/wiki/Panama_Canal",

  "narrowest_where", 1,   "Strait overall; each shipping lane is only about 3.7 km wide",
  "narrowest_where", 2,   "Pingtan Island to Hsinchu County",
  "narrowest_where", 3,   "Channel width measured 11 m down",
  "narrowest_where", 4,   "Bosphorus; the Dardanelles narrows to about 1.2 km",
  "narrowest_where", 5,   "Culebra Cut, 2001 minimum, since widened; the newer locks are 55 m wide",
  "narrowest_where", 6,   NA,
  "narrowest_where", 7,   NA,
  "narrowest_where", 8,   NA,
  "narrowest_where", 9,   "Oresund, between Helsingor and Helsingborg; the deepest ships use the Great Belt, inside Denmark",
  "narrowest_where", 10,  "South Foreland, near Dover, to Cap Gris-Nez, near Calais",

  "what_passes",     1,   "Oil, natural gas, fertilizer",
  "what_passes",     2,   "About $2.4 trillion of goods in 2024, 21% of sea trade",
  "what_passes",     3,   "Oil, natural gas, container goods",
  "what_passes",     4,   "Oil, grain",
  "what_passes",     5,   "Oil products, natural gas, container goods",
  "what_passes",     6,   "Oil from the Middle East to East Asia; about 20% of sea trade by value",
  "what_passes",     7,   "Oil and goods between Asia and Europe, by way of the Suez Canal",
  "what_passes",     8,   "About 15% of sea trade by value, mainly between Asia and Europe",
  "what_passes",     9,   "Oil, much of it Russian",
  "what_passes",     10,  "About 15% of sea trade by value, between the Atlantic, the North Sea and the Baltic",

  "way_around",      1,   "Partial: Saudi and UAE pipelines, about 4.7 million barrels a day",
  "way_around",      2,   "Yes: east of Taiwan, a longer trip",
  "way_around",      3,   "Yes: around the Cape of Good Hope, about 15 more days for Gulf oil to Europe; SUMED pipeline for crude oil",
  "way_around",      4,   "None by sea: the only way in or out of the Black Sea for large ships",
  "way_around",      5,   "Yes: around South America, up to 8,000 more miles; pipeline for some crude oil",
  "way_around",      6,   "Yes: the Sunda and Lombok straits through Indonesia",
  "way_around",      7,   "Yes: around the Cape of Good Hope",
  "way_around",      8,   "Yes, but long: more than 5,000 km",
  "way_around",      9,   "Only for small tankers: the Kiel Canal",
  "way_around",      10,  "Yes: around the north of Scotland, a longer trip",

  "threat",          1,   "Attacks on ships and reported mines since the Iran war began in February 2026",
  "threat",          2,   "Chinese military activity around Taiwan",
  "threat",          3,   "Houthi attacks in the Red Sea since November 2023 diverted ships; traffic was recovering in December 2026",
  "threat",          4,   "Drone attacks on ships in the Black Sea, linked to the Russia-Ukraine war",
  "threat",          5,   "Drought: low water in Gatun Lake limits ship traffic",
  "threat",          6,   "Armed robbery of ships: 21 incidents in the Malacca and Singapore straits, January to June 2026",
  "threat",          7,   "Houthi attacks on ships since November 2023",
  "threat",          8,   "Low: little history of conflict, piracy or accidents",
  "threat",          9,   "Russia's shadow fleet: tankers avoiding sanctions, with a risk of oil spills",
  "threat",          10,  "Russia's shadow fleet: British forces seized a tanker in the English Channel in June 2026",

  "width_source",    1,   "https://www.iea.org/about/oil-security-and-emergency-response/Strait-of-hormuz",
  "width_source",    2,   "https://www.taipeitimes.com/News/editorials/archives/2019/04/04/2003712759",
  "width_source",    3,   "https://www.globalsecurity.org/military/world/egypt/suez-canal-06.htm",
  "width_source",    4,   "https://en.wikipedia.org/wiki/Turkish_straits",
  "width_source",    5,   "https://webarchive.library.unt.edu/web/20090506171648/http://www.pancanal.com/eng/projects/gaillard.html",
  "width_source",    6,   "https://www.eia.gov/todayinenergy/detail.php?id=32452",   # in the Singapore Strait
  "width_source",    7,   NA,
  "width_source",    8,   "https://os.copernicus.org/articles/14/1547/2018/os-14-1547-2018.pdf",
  "width_source",    9,   "https://en.wikipedia.org/wiki/%C3%98resund",
  "width_source",    10,  "https://en.wikipedia.org/wiki/Strait_of_Dover",

  "flow_source",     1,   eia,
  "flow_source",     2,   "https://www.csis.org/analysis/south-china-sea-trade-chokepoints",
  "flow_source",     3,   eia,
  "flow_source",     4,   eia,
  "flow_source",     5,   eia,
  "flow_source",     6,   eia,
  "flow_source",     7,   eia,
  "flow_source",     8,   verschuur,
  "flow_source",     9,   eia,
  "flow_source",     10,  verschuur,

  "threat_source",   1,   "https://www.ukmto.org/maritime-security-alerts",
  "threat_source",   2,   "https://tsm.schar.gmu.edu/category/strait-snapshot/",
  "threat_source",   3,   "https://en.amwalalghad.com/egypts-suez-canal-records-726-ship-transits-373m-in-revenues-in-first-half-of-december/",
  "threat_source",   4,   "https://www.ajot.com/news/ships-adopt-makeshift-anti-drone-defences-as-black-sea-attacks-intensify",
  "threat_source",   5,   eia,
  "threat_source",   6,   "https://www.recaap.org/resources/ck/files/reports/half-year/ReCAAP%20ISC%20Half%20Yearly%20Report%202026.pdf",
  "threat_source",   7,   cfr,
  "threat_source",   8,   verschuur,
  "threat_source",   9,   "https://www.yahoo.com/news/articles/russias-shadow-fleet-tankers-reported-180941065.html",
  "threat_source",   10,  "https://maritime-executive.com/article/britain-seizes-its-first-shadow-fleet-tanker"
)

# each field in details becomes a column in places, matched by id
for (f in unique(details$field)) {
  d <- details[details$field == f, ]
  places[[f]] <- d$value[match(places$id, d$id)]
}

write.csv(places, "output/chokepoint_series.csv", row.names = FALSE, na = "")
