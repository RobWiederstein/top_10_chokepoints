# runs the whole project; each new map adds a line
source("R/01_hormuz.R")          # first: downloads the country shapes that lane_maps.R needs
source("R/hormuz_strikes.R")       # runs 01_hormuz.R again for its frame and land
source("R/hormuz_gas_prices.R")
source("R/line_forecasts.R")
source("R/persian_gulf_oil_terminals.R")
source("R/02_taiwan_strait.R")
source("R/03_suez_canal.R")
source("R/suez_photo.R")
source("R/04_turkish_straits.R")
source("R/turkish_straits_photo.R")
source("R/black_sea_ships_change.R")
source("R/05_panama_canal.R")
source("R/panama_side_view.R")   # needs the files 05_panama_canal.R downloads
source("R/panama_photo.R")
source("R/panama_lake_level.R")
source("R/panama_lake_el_nino.R")   # needs the files panama_lake_level.R downloads
source("R/06_malacca.R")
source("R/malacca_photo.R")
source("R/07_bab_el_mandeb.R")
source("R/bab_el_mandeb_strikes.R")
source("R/08_gibraltar.R")
source("R/gibraltar_photo.R")
source("R/09_danish_straits.R")
source("R/danish_straits_side_view.R")   # needs the files 09_danish_straits.R downloads
source("R/danish_straits_photo.R")
source("R/10_dover.R")
source("R/dover_photo.R")
source("R/10_south_china_sea.R")   # not one of the ten since December 29, 2026; for the working slides
source("R/south_china_sea_photo.R")
source("R/section_maps.R")   # needs the ten elevation maps above
source("R/lane_maps.R")
source("R/malacca_side_view.R")   # needs a file lane_maps.R makes, and depths the maps download
source("R/world_beacons_dark.R")   # needs the small raster lane_maps.R makes
source("R/title_background.R")
source("R/trade_at_risk.R")
source("R/threat_grid.R")
source("R/ship_size_limits.R")
source("R/ship_max_drafts.R")
source("R/trade_by_sea.R")
source("R/shipping_companies.R")
source("R/war_claims.R")
source("R/container_imports.R")
source("R/supply_chain_pressure.R")
source("R/country_dependency.R")
source("R/chokepoint_network.R")   # needs the file country_dependency.R downloads
source("R/chokepoint_network_map.R")
source("R/chokepoint_traffic.R")
source("R/build_table.R")
