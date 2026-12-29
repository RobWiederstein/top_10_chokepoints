# Top 10 Chokepoints

Maps of ten chokepoints that matter to global security, for a series of 11 blog
posts: an introduction to chokepoints, then a close-up of each one.

## How the ten were chosen

The rule: **where would a closure hurt the most?** It is judged on three things:

- how much trade or oil passes through
- how many countries depend on it
- whether ships have another way around

This is our own judgment, not a ranking from a paper. The numbers 1 to 10 are the order of
the posts, not a score.

| Place | Main reason |
|---|---|
| 1. Strait of Hormuz | About 20.9 million barrels of oil a day, and no other way by sea |
| 2. Taiwan Strait | About a fifth of sea trade by value |
| 3. Suez Canal | About 15% of sea trade by value; long detour |
| 4. Turkish Straits | The only way in or out of the Black Sea for large ships |
| 5. Panama Canal | 34 countries send at least a tenth of their sea imports through it; long detour |
| 6. Strait of Malacca | About a fifth of sea trade by value; 117 countries, the most of any |
| 7. Bab el-Mandeb | About 15% of sea trade by value; 114 countries; long detour |
| 8. Strait of Gibraltar | About 15% of sea trade by value; 112 countries; long detour |
| 9. Danish Straits | About 4.9 million barrels of oil a day; no other way out of the Baltic by sea for large ships |
| 10. Strait of Dover | About 15% of sea trade by value; 70 countries |

Sources are in `output/chokepoint_series.csv`. Trade shares are from Verschuur, Lumma and Hall (2025).
Country counts leave out the US and are from `country_dependency.R`.

- **Why not the paper's own ranking?** Verschuur, Lumma and Hall rank 24 chokepoints by expected
  loss per year, which counts how likely trouble is. That put Hormuz at only about $0.45 billion a
  year (read off their chart), months before the 2026 war. Gibraltar came 11th because it is calm,
  not because it matters little.
- **Why not the South China Sea?** It was the tenth place until December 29, 2026. It is a whole sea, not a narrow
  passage, ships can go around it, and neither the paper nor PortWatch covers it. Its slides are in `slides/working_slides.qmd`.
- **Weak spot:** Dover is calm, and ships can go around Scotland.

## Scripts

`main.R` runs the finished scripts, which are in `R/`. You can also run any script by itself, from the
project's main folder. Each chokepoint has its own
folder in `output/`, with maps named for the place and what they show, such as
`hormuz_elevation.png` and `hormuz_shipping_beacons.png`.

| Script | Writes | For |
|---|---|---|
| `01_hormuz.R` | `hormuz_elevation.png`, `hormuz_shipping_beacons.png` | Close-up: Strait of Hormuz |
| `draft_radar.R` | `hormuz_radar_before.png`, `hormuz_radar_after.png` | Close-up: Strait of Hormuz (draft) |
| `hormuz_radar_passes.R` | One small file per radar pass, in `data-raw/radar_passes/` | Close-up: Strait of Hormuz |
| `hormuz_radar_change.R` | `hormuz_ships_before.png`, `_after.png`, `_change.png`, `hormuz_radar_counts.csv` | Close-up: Strait of Hormuz |
| `hormuz_radar_timeline.R` | `hormuz_ships_timeline.png` | Close-up: Strait of Hormuz |
| `hormuz_strikes.R` | `hormuz_strikes.png`, `hormuz_strikes_weekly.png` | Close-up: Strait of Hormuz |
| `hormuz_gas_prices.R` | `hormuz_gas_prices.png` | Close-up: Strait of Hormuz |
| `line_forecasts.R` | `line_forecasts.png` in `output/hormuz/` | Financial Impact |
| `ship_alerts_weekly.R` | `ship_alerts_weekly.png` | Intro, or Hormuz and Bab el-Mandeb |
| `02_taiwan_strait.R` | `taiwan_elevation.png`, `taiwan_shipping_beacons.png` | Close-up: Taiwan Strait |
| `03_suez_canal.R` | `suez_elevation.png`, `suez_shipping_beacons.png` | Close-up: Suez Canal |
| `suez_photo.R` | `suez_photo_lake.png`, `suez_photo_anchorage.png`, `suez_ever_given.jpg` | Close-up: Suez Canal |
| `04_turkish_straits.R` | `turkish_straits_elevation.png`, `turkish_straits_shipping_beacons.png` | Close-up: Turkish Straits |
| `turkish_straits_photo.R` | `turkish_straits_photo_bosporus.png`, `turkish_straits_photo_dardanelles.png` | Close-up: Turkish Straits |
| `black_sea_ships_change.R` | `black_sea_ships_change.png` in `output/turkish_straits/` | Close-up: Turkish Straits |
| `05_panama_canal.R` | `panama_elevation.png`, `panama_shipping_beacons.png`, `panama_canal_closeup.png` | Close-up: Panama Canal |
| `panama_side_view.R` | `panama_side_view.png` | The Panama Canal from the side: water levels, locks and hills |
| `panama_photo.R` | `panama_photo_anchorage.png`, `panama_photo_lake.png` | Close-up: Panama Canal |
| `06_malacca.R` | `malacca_elevation.png`, `malacca_shipping_beacons.png` | Close-up: Strait of Malacca |
| `malacca_side_view.R` | `malacca_side_view.png` | Bottom profile of the Strait of Malacca: sea floor under the shipping lane, and the depth a loaded supertanker needs |
| `07_bab_el_mandeb.R` | `bab_el_mandeb_elevation.png`, `bab_el_mandeb_shipping_beacons.png` | Close-up: Bab el-Mandeb |
| `bab_el_mandeb_radar.R` | `bab_el_mandeb_radar_before.png`, `_during.png`, `_now.png` | Close-up: Bab el-Mandeb |
| `bab_el_mandeb_strikes.R` | `bab_el_mandeb_strikes_monthly.png` | Close-up: Bab el-Mandeb |
| `08_gibraltar.R` | `gibraltar_elevation.png`, `gibraltar_shipping_beacons.png` | Close-up: Strait of Gibraltar |
| `gibraltar_photo.R` | `gibraltar_photo.png` | Close-up: Strait of Gibraltar |
| `09_danish_straits.R` | `danish_straits_elevation.png`, `danish_straits_depth_detail.png`, `danish_straits_shipping_beacons.png` | Close-up: Danish Straits |
| `danish_straits_side_view.R` | `danish_straits_side_view.png` | Bottom profiles of the Oresund and the Great Belt, and the deepest ship that fits |
| `danish_straits_photo.R` | `danish_straits_photo_great_belt.png`, `danish_straits_photo_oresund.png` | Close-up: Danish Straits |
| `10_dover.R` | `dover_elevation.png`, `dover_shipping_beacons.png` | Close-up: Strait of Dover |
| `dover_photo.R` | `dover_photo.png` | Close-up: Strait of Dover |
| `10_south_china_sea.R` | `south_china_sea_elevation.png`, `south_china_sea_shipping_beacons.png` | Not one of the ten; working slides only |
| `section_maps.R` | `*_section.webp` in each place's folder | The elevation maps without title and legend, behind the section slides |
| `south_china_sea_photo.R` | `south_china_sea_photo_scarborough.png`, `_second_thomas.png`, `_mischief_reef.png`, `_woody_island.png` | Not one of the ten; working slides only |
| `malacca_radar.R` | `malacca_radar.png` | Close-up: Strait of Malacca |
| `malacca_photo.R` | `malacca_photo_singapore.png` | Close-up: Strait of Malacca |
| `panama_lake_level.R` | `panama_lake_level.png` | Close-up: Panama Canal |
| `panama_lake_el_nino.R` | `panama_lake_el_nino.png` | Close-up: Panama Canal |
| `draft_radar_taiwan.R` | `taiwan_radar.png` | Close-up: Taiwan Strait (draft; wind turbines marked separately) |
| `lane_maps.R` | `output/intro/lanes_*.png` | Introduction |
| `map_style.R` | Nothing; text sizes, themes and saving, used by every map and chart; needs the cowplot package | All posts |
| `country_dependency.R` | `output/intro/dependency_by_*.csv` | Introduction |
| `chokepoint_traffic.R` | `<place>_traffic.png` in ten place folders, `output/traffic_by_year.csv`, and daily counts in `data-raw/portwatch_daily.csv` | All posts |
| `persian_gulf_oil_terminals.R` | `persian_gulf_oil_terminals.png` in `output/hormuz/` | Hormuz |
| `trade_at_risk.R` | `trade_at_risk.png` in `output/intro/` | Intro |
| `threat_grid.R` | `threat_grid.png` in `output/intro/` | Intro |
| `ship_size_limits.R` | `ship_size_limits.png` in `output/intro/` | Intro |
| `ship_max_drafts.R` | `ship_max_drafts.png` | Four ship sizes named after chokepoints, and how deep each may sit |
| `trade_by_sea.R` | `trade_by_sea.png` in `output/intro/` | Intro |
| `shipping_companies.R` | `shipping_companies.png` in `output/intro/` | Intro |
| `war_claims.R` | `war_claims.png` in `output/intro/` | Financial Impact |
| `container_imports.R` | `container_imports.png` in `output/intro/` | Financial Impact |
| `supply_chain_pressure.R` | `supply_chain_pressure.png` in `output/intro/` | Financial Impact |
| `world_beacons_dark.R`, `title_background.R` | `world_beacons_dark.png`, `title_background.png` in `output/intro/`, for the slides | Intro |
| `chokepoint_network.R` | `output/intro/chokepoint_network.png` and `.csv`, who depends on which chokepoint | Introduction |
| `chokepoint_network_map.R` | `output/intro/chokepoint_network_map.png`, the same links on a world map | Introduction |
| `build_table.R` | `output/chokepoint_series.csv`, the facts for each place | All posts |
| `place_facts.R` | Nothing; makes the facts box from `output/chokepoint_series.csv` | Each close-up |

## Data

Downloads are kept in `data-raw/`, which git ignores. The scripts fetch any file
that is missing, except that `lane_maps.R` needs the Natural Earth countries file
that `01_hormuz.R` downloads.

| Dataset | Used for | Script | License |
|---|---|---|---|
| [Maritime chokepoint dependencies][dep] (Verschuur and Hall, 2025) | Share of each country's sea imports through each chokepoint | `country_dependency.R`, `chokepoint_network.R` | CC BY 4.0 |
| [Global Shipping Traffic Density][density] (World Bank and IMF, 2021) | Shipping lanes, from ship signals | `lane_maps.R`, `01_hormuz.R`, `02_taiwan_strait.R`, `03_suez_canal.R`, `04_turkish_straits.R`, `05_panama_canal.R`, `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_dover.R`, `10_south_china_sea.R` | To confirm |
| [Global Shipping Lanes][lanes] (Benden, 2022) | Shipping lanes, as drawn lines | `lane_maps.R` | Unclear, see below |
| [ETOPO 2022, 15 arc-second][etopo] (NOAA) | Water depth | `01_hormuz.R`, `02_taiwan_strait.R`, `03_suez_canal.R`, `04_turkish_straits.R`, `05_panama_canal.R`, `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_dover.R`, `10_south_china_sea.R` | To confirm |
| [Gatun Lake water level][lake] (Panama Canal Authority) | Lake level each day since 1965, and the forecast | `panama_lake_level.R` | Copyright notice on the page; terms to confirm |
| [Oceanic Niño Index][oni] (NOAA) | El Niño strength | `panama_lake_el_nino.R` | To confirm |
| [Limits of Oceans and Seas][iho] (International Hydrographic Organization, 1953) | Where the Straits of Malacca and Singapore begin and end; where the Red Sea ends; the ends of the Strait of Gibraltar | `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_south_china_sea.R` | Coordinates only |
| [GMRT][gmrt] (Lamont-Doherty Earth Observatory) | Water depth in the Gulf of Panama | `05_panama_canal.R` | CC BY 4.0, to confirm |
| [GSHHG 2.3.7][gshhg] (Wessel and Smith) | Coastline | `01_hormuz.R`, `02_taiwan_strait.R`, `03_suez_canal.R`, `04_turkish_straits.R`, `05_panama_canal.R`, `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_dover.R`, `10_south_china_sea.R` | LGPL 3 or later |
| [Copernicus DEM GLO-90][dem] (EU and ESA) | Land height and hill shading | `01_hormuz.R`, `02_taiwan_strait.R`, `03_suez_canal.R`, `04_turkish_straits.R`, `05_panama_canal.R`, `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_dover.R` | Free, with a credit, see below |
| [Sentinel-1][s1] (EU and ESA) | Ships, by radar | `draft_radar.R`, `hormuz_radar_passes.R`, `draft_radar_taiwan.R`, `malacca_radar.R`, `bab_el_mandeb_radar.R` | Free, with a credit |
| [Sentinel-2][s2] (EU and ESA) | Photos of ships at Suez, Panama, Singapore, Gibraltar, Dover and in the Turkish Straits; Suez's second channel | `suez_photo.R`, `turkish_straits_photo.R`, `panama_photo.R`, `malacca_photo.R`, `gibraltar_photo.R`, `danish_straits_photo.R`, `dover_photo.R`, `south_china_sea_photo.R`, `03_suez_canal.R` | Free, with a credit |
| [Photo ISS064-E-48480][iss] (NASA) | The Ever Given stuck in the canal, March 27, 2021 | `suez_photo.R` | Public domain |
| [PortWatch daily chokepoint data][pw] (UN Global Platform and IMF) | Ships per day since 2019, from the copy at the UN's [Humanitarian Data Exchange](https://data.humdata.org/dataset/91d28bb8-986d-430c-961c-6a24ecbd66ee), because the IMF's own address now asks for a login | `chokepoint_traffic.R` | Credit "Sources: UN Global Platform; IMF PortWatch"; IMF terms to confirm |
| [PortWatch ports database][pw] (UN Global Platform and IMF) | Tanker visits a year at each port, average for 2019-2025; `data-raw/portwatch_ports.csv` | `persian_gulf_oil_terminals.R` | Credit "Sources: UN Global Platform; IMF PortWatch"; IMF terms to confirm |
| [EMSA Route Density Map][emodnet] (European Maritime Safety Agency, from EMODnet) | Ship crossings of each 1 km square, by month since 2019, European waters only; `data-raw/eu_route_density/` | `black_sea_ships_change.R` | CC BY 4.0 |
| [Confirmed incidents, Middle East](https://www.imo.org/en/mediacentre/hottopics/pages/middle-east-highlighted-incidents.aspx) (International Maritime Organization) | Attacks on ships near Hormuz | `hormuz_strikes.R` | To confirm |
| [Maritime security alerts](https://www.ukmto.org/maritime-security-alerts) (UKMTO) | Attacks, warnings and advisories by week | `ship_alerts_weekly.R` | To confirm |
| Natural gas futures, [Asia](https://finance.yahoo.com/quote/JKM=F/) and [US](https://finance.yahoo.com/quote/NG=F/) (NYMEX, from Yahoo Finance) | Gas prices each trading day since 2019 | `hormuz_gas_prices.R` | To confirm; the monthly [FRED series](https://fred.stlouisfed.org/series/PNGASJPUSDM) is the fallback |
| [Houthi attacks on commercial vessels](https://en.wikipedia.org/wiki/Houthi_attacks_on_commercial_vessels) (Wikipedia) | Attacks on ships in and around the Red Sea, by month | `bab_el_mandeb_strikes.R` | CC BY-SA 4.0 |
| [Natural Earth, 1:10m][ne] | Land and borders | `01_hormuz.R`, `02_taiwan_strait.R`, `03_suez_canal.R`, `04_turkish_straits.R`, `05_panama_canal.R`, `06_malacca.R`, `07_bab_el_mandeb.R`, `08_gibraltar.R`, `09_danish_straits.R`, `10_dover.R`, `10_south_china_sea.R`, `lane_maps.R` | Public domain |

### What to know about each

- **Chokepoint dependencies:** 2022 trade, with modeled routes, not tracked
  ships. It predates the Red Sea attacks and the 2026 Iran war. This is the
  corrected version; the authors fixed an error in the first one. The method is
  in Verschuur, Lumma and Hall (2025), <https://doi.org/10.1038/s41467-025-65403-w>.
- **Traffic density:** hourly ship positions from January 2015 to February 2021,
  in cells of about 500 m. We use the commercial ships layer. The values
  are too large to be simple ship counts, up to 30 million in a cell, and we have not
  settled what they measure. Use them to show where ships go, not how many. The maps
  use a log scale with the ends capped.
- **Hormuz traffic is badly undercounted since the war.** PortWatch shows about 3 ships a day in December 2026, from 78 in February, but
  Kpler and Vortexa put the oil going through at roughly 60 to 70% of normal, much of it in ships with beacons off
  ([summary, December 21, 2026](https://thehormuzstrait.com/strait-of-hormuz-sitrep-21-dec-2026/); check against the trackers before quoting).
  Never describe the chart as the strait being closed.
- **Persian Gulf oil terminals:** the list was picked by hand from PortWatch's ports. Open circles are terminals PortWatch lists with zero
  tankers, such as Basrah Oil Terminal, so they are not counted rather than idle. Iran's terminals, Kharg Island above all, are
  probably far too low, because many of its tankers turn their beacons off. Tankers include gas and chemical carriers.
- **PortWatch traffic:** estimates from ship beacons, not official counts. For the Suez Canal it is
  within 3% of the reported official counts for 2019 to 2023, but about 10% high for 2024 and 2025. Hormuz in 2026 may
  be too low, because ships there turned beacons off.
  - **Left out:** January 26 to February 2, 2020, when counts jump at most places at once.
  - **Malacca:** the jump in mid-November 2021 is a change in counting, not real growth. Every ship
    type rises at once, and the [PortWatch FAQ][pwfaq] names Malacca as a place where a new receiver
    changed the counts in 2021. Do not compare Malacca before and after it.
  - **Danish Straits:** Oresund only.
- **Red Sea attacks:** Wikipedia's list has 105 through August 11, 2026. Three later ones are typed into the script from news reports,
  so check for new ones before publishing. The list counts attacks that missed, so do not compare its numbers with the IMO's Hormuz
  list, which counts confirmed incidents.
- **Gas prices:** kept in `data-raw/source/gas_prices_asia_us.csv`, daily from January 2, 2019 to December 24, 2026. The script never
  downloads over it. Git ignores `data-raw/`, so keep this file when moving the project.
- **UKMTO alerts:** exported by hand, because the site blocks scripts, so `ship_alerts_weekly.R` is not in `main.R`. Clear the site's
  filters before exporting: our first export was missing 57 attacks. Numbers 1 to 272 have 12 gaps we cannot explain. Do not add
  these to the IMO's list; many attacks are in both.
- **Attacks near Hormuz:** the IMO gives no coordinates. `hormuz_strikes.R` places an attack only when the list gives a distance
  and direction from a named place, or names a port. Directions are to the nearest eighth of a circle, so 20 nautical miles out a
  point can be about 8 off. Do not draw conclusions from a single circle. The page changes often; delete `data-raw/imo_incidents.html` and run it again before publishing.
- **ETOPO water depth:** it has false holes, up to 464 m, in the lagoons and lakes around the Suez
  Canal. `03_suez_canal.R` draws nothing there deeper than 28 m, the most in the Great Bitter Lake.
- **ETOPO at Panama:** false holes, up to 929 m, in the shallow Gulf of Panama. `05_panama_canal.R` uses the
  shallower of ETOPO and GMRT there. We compared the other four maps with GMRT, and none has holes that need fixing.
- **Gatun Lake level:** in feet at the source, drawn in meters. No missing days. In December 2026 the lake was only
  about a foot below normal; the 2026 limits save water ahead of a forecast drop. The forecast file covers about two months
  and changes often, so delete `data-raw/gatun_lake_*.csv` and run it again just before publishing.
- **Panama limits:** the canal cut daily slots from 36 to 34 on September 3, 2026 and to 32 on September 15, because of
  drought ([notice][acp]). Press reports say 34 in December, possibly 32 early in 2027. Slots are the most ships
  allowed; our chart counts ships that crossed.
- **Bab el-Mandeb traffic is undercounted since the attacks.** PortWatch counts ships by their tracking signals, and many
  now switch them off. Lloyd's List Intelligence counted 1,380 crossings in November 2026, the most since December 2023;
  PortWatch shows 793, with no rise. An estimated 212 of 426 container ship crossings in October 2026 were made with
  tracking off ([Al Jazeera, December 5, 2026](https://www.aljazeera.com/news/2026/12/5/how-are-ships-getting-through-bab-al-mandeb-despite-houthi-threat)).
  The two sources may also count different kinds of ships. The caption must say this.
- **Bab el-Mandeb by radar:** ships within 15 km of the main lane, by day. Before: 36, 37 (October 14, November 7, 2023).
  During: 12, 13, 26 (January 18 and 30, February 23, 2024). Now: 27, 20, 30, 25 (December 4, 10, 16, 22, 2026). The
  averages are 37, 17 and 26. Radar shows every kind of vessel, including warships and fishing boats, so do not compare
  these with PortWatch's ships per day. Few days, so say "about".
- **Danish Straits:** three channels. Oresund's Drogden channel is 8 m deep (Swedish Maritime Administration), so the deepest
  ships use the Great Belt. The depth data is too coarse to show the dredged channels. The ships-per-day chart and the
  table's width are for Oresund only.
- **South China Sea:** the map shows no claims, and the four disputed places have open dots with no country beside them. China's
  nine-dash line is left to the text: a 2016 tribunal found no legal basis for historic rights inside it. This map takes land
  height from ETOPO, not Copernicus.
- **Two straits, not one:** the Strait of Malacca runs about 950 km (our measurement) between Sumatra and the Malay Peninsula and
  ends just west of Singapore. The Singapore Strait carries on from there to the South China Sea. Ships on the main route
  use both, so sources often say "Strait of Malacca" for the pair: the EIA's narrowest point "of Malacca", 2.7 km at the
  Phillips Channel, is in the Singapore Strait. Say this early in the post.
- **ETOPO at Malacca:** checked against GMRT; they agree, with no false holes.
- **ETOPO in the Turkish Straits:** it is too coarse for the deepest spots. Our map reaches 65 m in the
  Bosporus; published figures say 110 to 124 m. Give the published depths in the caption or text.
- **GSHHG coastline:** it includes the Suez Canal, but not the second channel opened in 2015. That
  one is traced by eye from a Sentinel-2 photo.
- **Shipping lanes:** traced from a 2012 CIA map. The lines stop at Hormuz and do
  not reach the Turkish Straits, so they suit a world map, not a close-up.

### Check before publishing

- **Shipping lanes:** GitHub says CC BY 4.0 (excluding Statista), but the Zenodo
  copies say CC BY-NC 4.0, which rules out commercial use.
- **Copernicus land height:** the post needs this credit: "produced using Copernicus
  WorldDEM-90 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided
  under COPERNICUS by the European Union and ESA; all rights reserved". Check the wording
  against the GLO-90 license.
- **Sentinel-1:** credit "Contains modified Copernicus Sentinel data 2026".
- **Traffic density and ETOPO:** confirm the license on each dataset's page.

[dep]: https://doi.org/10.5281/zenodo.19663059
[density]: https://datacatalog.worldbank.org/search/dataset/0037580
[lanes]: https://github.com/newzealandpaul/Shipping-Lanes
[etopo]: https://doi.org/10.25921/fd45-gt74
[lake]: https://evtms-rpts.pancanal.com/eng/h2o/index.html
[oni]: https://www.cpc.ncep.noaa.gov/data/indices/oni.ascii.txt
[iho]: https://epic.awi.de/id/eprint/29772/1/IHO1953a.pdf
[gmrt]: https://www.gmrt.org
[gshhg]: https://www.soest.hawaii.edu/pwessel/gshhg/
[dem]: https://registry.opendata.aws/copernicus-dem/
[s1]: https://planetarycomputer.microsoft.com/dataset/sentinel-1-grd
[s2]: https://planetarycomputer.microsoft.com/dataset/sentinel-2-l2a
[acp]: https://pancanal.com/en/panama-canal-adopts-additional-measures-to-address-reduced-precipitation-in-the-canal-watershed
[iss]: https://eol.jsc.nasa.gov/SearchPhotos/photo.pl?mission=ISS064&roll=E&frame=48480
[pw]: https://portwatch.imf.org
[pwfaq]: https://portwatch.imf.org/pages/faqs
[emodnet]: https://emodnet.ec.europa.eu/geonetwork/srv/api/records/74eef9c6-13fe-4630-b935-f26871c8b661
[ne]: https://www.naturalearthdata.com/

## Images for the blog

The maps are made to go into posts on robwiederstein.org. Each script saves two copies:

- `output/<place>/<name>.png`: the original, 2000 x 1560. Keep it; do not put it in a post.
- `output/<place>/blog/<name>.webp`: the copy for the post, 1400 x 1092, about 180-480 KB.

The timeline and traffic charts (1400 x 840) and the satellite photos (1400 x 994) are shorter. The introduction's maps go in `output/intro/blog/`
and have their own shapes.

### How the blog shows them

Measured on a live post in December 2026:

| Screen | Picture width | City names | Legend numbers |
|---|---|---|---|
| Computer | 749 px | 18 px | 15 px |
| Phone | 339 px | 8 px | 7 px |

Body text on the blog is about 15 px. The blog keeps a picture's shape, so nothing is cropped.
Its rule is WebP, at most 1400 px wide, which is about twice the column and stays sharp on good screens.

### Putting one in a post

- Copy the `.webp` into the post's folder and give it a caption and alt text (`fig-alt`).
- Set `lightbox: true` at the top of the post, so phone readers can tap to enlarge.
- Stack maps. Side by side, each is only about 370 px wide, as small as on a phone.
- The thumbnail (480 x 320) and social card (800 x 500) are wider in shape than the maps, so
  each needs its own crop.
- **The sources are not on the picture, so the caption must carry them.** Some are license terms.

### Source lines for captions

| Map | Put in the caption |
|---|---|
| `*_elevation` | Depth: NOAA ETOPO 2022. |
| `*_shipping_beacons` | Ship signals: World Bank/IMF, commercial ships, 2015 to early 2021, log scale. |
| `hormuz_radar_*` | Ships: bright radar spots at least 1.5 km from land. Contains modified Copernicus Sentinel data 2026. |
| `hormuz_ships_before`, `_after`, `_change` | Likely ships at least 1.5 km from land. Grey water: not covered. Contains modified Copernicus Sentinel data 2025-2026. |
| `hormuz_ships_timeline` | Narrow part: 55.95 to 56.95 E, 26.12 to 26.90 N, where the satellite has coverage, at least 1.5 km from land. Ships present at one moment, not crossings. Contains modified Copernicus Sentinel data 2025-2026. |
| `hormuz_strikes` | Attacks confirmed by the International Maritime Organization (IMO), March 1 to December 26, 2026. Circles are 12 km in radius and approximate. 51 of 184 are shown. Another 41 were off the map, including a group off Fujairah; 46 are listed only as "Strait of Hormuz", and the other 46 were too vague to place or are off the map. Land height: Copernicus. Coastline: GSHHG. Borders: Natural Earth. |
| `hormuz_strikes_weekly` | Attacks confirmed by the International Maritime Organization (IMO) in the Strait of Hormuz, the Gulf and the Gulf of Oman, by week starting Monday, March 1 to December 26, 2026. All 184 are counted, including those too vague to map. The latest weeks may rise as more are confirmed. |
| `hormuz_gas_prices` | Nearest-month futures on NYMEX: JKM, liquefied natural gas delivered to Japan and Korea, and Henry Hub in Louisiana. Some sharp steps in the middle of a month come from moving to the next delivery month. Source: Yahoo Finance. |
| `line_forecasts` | Expected operating profit (EBIT) for 2026; Maersk's is before restructuring costs. First forecasts: February (Maersk) and March (Hapag-Lloyd). Sources: company reports for 2025 and the third quarter of 2026. |
| `ship_alerts_weekly` | Alerts from United Kingdom Maritime Trade Operations (UKMTO), February 3 to December 27, 2026, by week starting Monday. Each alert is counted once, in the week it was first issued. Other warnings: suspicious activity, hijackings and boardings. The data does not say which strait an alert was in. |
| `taiwan_radar` | Radar: December 18 and 21, 2026. Likely ships at least 1.5 km from land. White: in the same place on earlier passes, mostly wind turbines. Contains modified Copernicus Sentinel data 2026. |
| `suez_elevation` | Also add: The canal is drawn wider than it is; it is about 200 m wide. Contains modified Copernicus Sentinel data 2026. |
| `suez_shipping_beacons` | Also add: Before the Red Sea attacks began in late 2023. The strip along the canal is wider than the canal. |
| `suez_photo_*` | Photo: Sentinel-2, December 13, 2026. Contains modified Copernicus Sentinel data 2026. |
| `turkish_straits_elevation` | Also add: The depths are smoothed, so the straits' deepest spots do not show. |
| `turkish_straits_shipping_beacons` | Also add: Before Russia's full invasion of Ukraine in 2022. |
| `turkish_straits_photo_*` | Photo: Sentinel-2, December 17, 2026. Both photos are at the same scale. Contains modified Copernicus Sentinel data 2026. |
| `black_sea_ships_change` | Change in ship crossings of each 1 km square, cargo ships and tankers, November 2025 to November 2026, averaged over squares of about 5 km. Ships with beacons off or jammed do not show. Sources: EMSA Route Density Map, from EMODnet (CC BY 4.0); NOAA ETOPO 2022; GSHHG; Natural Earth. |
| `panama_elevation`, `panama_canal_closeup` | Also add: The narrow parts of the canal are drawn wider than they are. Gatun Lake is about 26 m above the sea; its depth is not shown. Depth: NOAA ETOPO 2022 and GMRT. The newer Agua Clara and Cocolí locks sit beside the Gatun and Miraflores locks. Lock positions: OpenStreetMap contributors. |
| `panama_shipping_beacons` | Also add: Before the droughts of 2023-24 and 2026. The strip along the canal is wider than the canal. |
| `panama_lake_level` | 7-day average of the daily water level, through December 22, 2026, and the canal's forecast to February 25, 2027. Source: Panama Canal Authority. |
| `panama_lake_el_nino` | Very strong El Niño: the highest three-month Oceanic Niño Index from August to March is 2.0 or more. Sources: Panama Canal Authority; NOAA. |
| `malacca_elevation`, `malacca_shipping_beacons` | Also add: The Strait of Malacca ends just west of Singapore, where the Singapore Strait begins. Dashed lines: the official ends of the Singapore Strait, from the International Hydrographic Organization. |
| `bab_el_mandeb_elevation`, `bab_el_mandeb_shipping_beacons` | Also add: Dashed line: the official southern end of the Red Sea, from the International Hydrographic Organization. |
| `bab_el_mandeb_shipping_beacons` | Also add: Before the attacks on shipping that began in November 2023. |
| `bab_el_mandeb_strikes_monthly` | Attacks on ships in and around the Red Sea, including the Gulf of Aden, November 2023 to December 27, 2026. Many missed. Sources: Wikipedia, "Houthi attacks on commercial vessels" (CC BY-SA 4.0), through August 11, 2026; news reports after that, for three attacks nobody has claimed. |
| `bab_el_mandeb_traffic` | Also add: Ships sailing with their tracking switched off are not counted, so recent traffic is higher than shown. |
| `bab_el_mandeb_radar_*` | Radar: November 7, 2023; January 30, 2024; December 22, 2026. Each is one moment, not a day's traffic. Likely ships at least 1.5 km from land, of any kind. Contains modified Copernicus Sentinel data 2023, 2024 and 2026. |
| `gibraltar_elevation`, `gibraltar_shipping_beacons` | Also add: Dashed lines: the official ends of the strait, from the International Hydrographic Organization. |
| `gibraltar_photo` | Photo: Sentinel-2, December 26, 2026. Contains modified Copernicus Sentinel data 2026. |
| `danish_straits_elevation`, `danish_straits_shipping_beacons` | Also add: Primorsk and Ust-Luga, on the small map, are Russian oil ports. |
| `danish_straits_depth_detail` | As for elevation, and add: This map uses finer depth steps than the others. Dredged channels are too narrow to show. |
| `danish_straits_photo_*` | Photo: Sentinel-2, September 22, 2026. Contains modified Copernicus Sentinel data 2026. |
| `dover_elevation`, `dover_shipping_beacons` | Also add: Dashed line: the narrowest crossing, about 33 km. |
| `dover_photo` | Photo: Sentinel-2, November 13, 2026. Contains modified Copernicus Sentinel data 2026. |
| `south_china_sea_elevation` | Land height and water depth: NOAA ETOPO 2022. Coastline: GSHHG. Borders: Natural Earth. White dots: disputed places. Inset: Natural Earth. |
| `south_china_sea_shipping_beacons` | As for the other beacon maps, but land height is from NOAA ETOPO 2022, and add: White dots: disputed places. |
| `south_china_sea_photo_*` | Photo: Sentinel-2, 2026: Scarborough Shoal, September 16; Second Thomas Shoal and Mischief Reef, July 6; Woody Island, August 21. Contains modified Copernicus Sentinel data 2026. |
| `malacca_radar` | Radar: December 20 and 21, 2026 (UTC). Likely ships at least 1.5 km from land; close groups show as one dot. White: in the same place on earlier passes, including ships at anchor for weeks. Dashed lines: the official ends of the Singapore Strait. Contains modified Copernicus Sentinel data 2026. |
| `malacca_photo_*` | Photo: Sentinel-2, December 5, 2025. Contains modified Copernicus Sentinel data 2025. |
| `panama_photo_*` | Photo: Sentinel-2, December 24, 2026. Contains modified Copernicus Sentinel data 2026. |
| `suez_ever_given` | Photo: NASA, International Space Station, ISS064-E-48480, March 27, 2021. |
| `*_traffic` | Ships per day are estimates from ship beacons, January 2019 to December 2026. The gap in early 2020 is eight days left out because of an error in the source. Sources: UN Global Platform; IMF PortWatch (portwatch.imf.org). |
| `persian_gulf_oil_terminals` | Dots show tanker visits a year, average for 2019-2025, estimated from ship beacons; open circles are terminals with no count. Sources: UN Global Platform; IMF PortWatch (portwatch.imf.org); NOAA ETOPO 2022; GSHHG; Natural Earth. |
| `trade_at_risk` | Trade expected to be disrupted in an average year, in dollars, estimated before the 2026 Iran war. Source: Verschuur, Lumma and Hall (2025), Nature Communications, CC BY 4.0. |
| `threat_grid` | Trade expected to be disrupted in an average year, by threat. Estimated from past events; conflicts between countries only through 2014. Source: Verschuur, Lumma and Hall (2025), CC BY 4.0. |
| `ship_size_limits` | Ships at full load. Panama limits are for the newer locks at a normal lake level. The supertanker is a typical size, not one ship. Sources: Panama Canal Authority; Suez Canal Authority, Rules of Navigation 2020; Port of Hamburg; Wikipedia; US EIA. |
| `trade_by_sea` | Share of world goods trade by weight; the UN says over 80 percent, drawn as 80. Source: UN Trade and Development (UNCTAD), Review of Maritime Transport 2026. |
| `shipping_companies` | Stock market value, December 28, 2026. Leaves out ports, logistics, cruises and OOCL, which COSCO Shipping controls. Sources: CompaniesMarketCap, Yahoo Finance, company reports. |
| `war_claims` | Gross claims expenses, before reinsurance; 2026 is January to September, unaudited. One insurer, mainly for Norwegian shipowners. Sources: DNK annual reports, 2015 to 2025, and interim reports for 2026. |
| `container_imports` | Change in container imports, 2024 to 2025, without trade inside each region. The last quarter is an estimate. Source: Maersk Annual Report 2025. |
| `supply_chain_pressure` | Global Supply Chain Pressure Index, January 1998 to November 2026, in standard deviations from the average. © 2026 Federal Reserve Bank of New York. Content from the New York Fed subject to the Terms of Use at newyorkfed.org. Chart, title and event labels added by the author. |
| `hormuz_traffic` | Also add: Counts only ships with their tracking beacons on. Many now cross with them off. Ship trackers put the oil going through in December 2026 at roughly 60 to 70% of normal. |
| `chokepoint_network_map` | Same as `chokepoint_network`, and add: Lines show who depends on what, not ship routes. Map: Natural Earth. |
| `chokepoint_network` | Each line joins a chokepoint to the country receiving the goods. Trade that avoids these chokepoints, such as much of China-US trade across the Pacific, is not shown. Imports in 2022, modeled routes, before the Red Sea attacks and the Iran war. The 15 biggest importers by sea; lines under $25 billion left out. One shipment can pass several chokepoints, so the lines do not add up. Danish Straits: Oresund only. Source: Verschuur, Lumma and Hall (2025), CC BY 4.0. |
| `lanes_*_lines` | Lanes: Benden (2022), from a 2012 CIA map. |
| `lanes_*_signals` | Ship signals: World Bank/IMF, commercial ships, 2015 to early 2021, log scale. |

Then add, for every map of Hormuz, the Turkish Straits, Malacca, Bab el-Mandeb, Gibraltar and the Danish Straits: "Land: Copernicus GLO-90. Coastline: GSHHG. Borders: Natural Earth."
For every Taiwan map, the two Suez maps and the three Panama maps: "Land: Copernicus GLO-90. Coastline: GSHHG. Inset: Natural Earth."
For the lane maps: "Land: Natural Earth." For the satellite photos: "Inset: GSHHG." The timeline and the traffic charts need none. See "Check before publishing" for the
longer Copernicus credit the post also needs.

## Map palette

**Land** uses classic atlas elevation tints: green lowlands, pale yellow hills,
brown mountains. The colors are the first 14 land steps, from sea level up, of
Wikipedia's [topographic map conventions][wiki].

**Water** uses five blues, light for shallow and dark for deep. Every map uses the
same steps, so depths can be compared between places: 0-50, 50-100, 100-200,
200-1,000 and over 1,000 m. The steps are uneven, so equal color changes do not mean
equal depth changes. These blues are our own, not Wikipedia's.

### Why this palette

- **It is a familiar standard.** Most readers know it from school atlases, so the
  land needs no legend.
- **It fixes the contrast.** The first version had off-white land beside very pale
  blue water, and the coastline and small islands almost disappeared.
- **It keeps the focus on the water.** Depth is the point of the map, so only
  depth has a legend. Wikipedia's own blues are paler and would bring back the
  contrast problem.

### Reading it correctly

- Green means low, not lush. Most of the coast around Hormuz is desert.
- The same land color means the same height on every map. The colors are stretched
  to show the lower hills (square-root scale), and everything above 3,500 m gets the
  same brown. Wikipedia's convention does not tie colors to fixed heights.

[wiki]: https://en.wikipedia.org/wiki/Wikipedia:WikiProject_Maps/Conventions/Topographic_maps

## Font

Every picture and the slides use [Atkinson Hyperlegible](https://fonts.google.com/specimen/Atkinson+Hyperlegible), made by the Braille Institute
for readers with low vision. The files and their license (SIL Open Font License) are in `fonts/`, so nothing has to be installed.
Pictures get it from `R/map_style.R`, and slides from `slides/slides.css`.

Slide titles and headings use [Source Serif 4](https://fonts.google.com/specimen/Source+Serif+4), under the same license. Titles inside the pictures stay in Atkinson.

## Chart palette

Charts use Okabe-Ito, a set of colors that color-blind readers can tell apart. Each color has one job on every chart.
The names are set in `R/map_style.R`; change a color there and run the scripts again. Maps keep their own colors.

| Name | Color | Job |
|---|---|---|
| `main_blue` | `#0072B2` | The main line or bars |
| `attack_red` | `#D55E00` | Attacks, or a decrease |
| `second_green` | `#009E73` | A second line |
| `warning_orange` | `#E69F00` | Warnings |
| `extra_purple`, `extra_sky` | `#CC79A7`, `#56B4E9` | Further lines |
| `quiet_grey` | `#999999` | Less important data |
| `background_grey` | `grey80` | Many thin lines behind the main ones |
| `chokepoint_red` | `#c0392b` | The chokepoints on the two network pictures |
| `event_grey` | `grey30` | Lines marking an event, such as the start of a war |

## Resources

Websites worth returning to while writing the posts. The files the maps are built from are under "Data".

**Ship traffic**

- [IMF PortWatch](https://portwatch.imf.org): Comprehensive data on about 2,000 ports and 28 chokepoints, with daily ship counts by type and estimated trade since 2019.
- [World Bank Global Shipping Traffic Density](https://datacatalog.worldbank.org/search/dataset/0037580): Worldwide maps of where ships traveled from 2015 to early 2021.
- [Global Fishing Watch](https://globalfishingwatch.org): Free ship detections from satellite radar, showing which ships matched a beacon and which did not (non-commercial use only).

**Attacks and security**

- [UKMTO security alerts](https://www.ukmto.org/maritime-security-alerts): The British naval office that ships report attacks to, with numbered warnings, a map and a downloadable list of strikes on shipping around Hormuz.
- [Institute for the Study of War](https://understandingwar.org): Regular Iran updates with maps of struck ships, some of them located from UKMTO reports.
- [Critical Threats Project](https://www.criticalthreats.org/analysis/ctp-iran-updates): ISW's partner, which publishes the same Iran updates in one running list.
- [ReCAAP](https://www.recaap.org): Reports on piracy and armed robbery against ships in Asia, including the Strait of Malacca.
- [Taiwan Security Monitor](https://tsm.schar.gmu.edu/category/strait-snapshot/): George Mason University's regular updates on military activity around the Taiwan Strait.
- [CFR Conflicts to Watch](https://www.cfr.org/reports/conflicts-to-watch-in-2027): A yearly survey of experts on which conflicts are most likely and would matter most.

**Oil and trade**

- [EIA World Oil Transit Chokepoints](https://www.eia.gov/international/content/analysis/special_topics/World_Oil_Transit_Chokepoints/): The U.S. government's figures for how much oil passes through each major chokepoint.
- [IEA Strait of Hormuz](https://www.iea.org/about/oil-security-and-emergency-response/Strait-of-hormuz): The International Energy Agency's facts on Hormuz oil flows and the pipelines that could bypass it.
- [CSIS South China Sea trade](https://www.csis.org/analysis/south-china-sea-trade-chokepoints): An estimate of how much trade crosses the South China Sea and which countries depend on it.
- [Verschuur, Lumma and Hall (2025)](https://doi.org/10.1038/s41467-025-65403-w): The study of 24 chokepoints behind our trade shares and country dependence figures.

**Official boundaries**

- [IHO Limits of Oceans and Seas, 1953](https://epic.awi.de/id/eprint/29772/1/IHO1953a.pdf): Where each sea and some straits officially begin and end, for sailing guides and charts; it says its limits have no political significance.

**Satellite images**

- [Copernicus Browser](https://browser.dataspace.copernicus.eu): Look through free Sentinel radar and photos of any place by date, with no coding.
- [Microsoft Planetary Computer](https://planetarycomputer.microsoft.com): Where our scripts download the Sentinel radar passes and photos.
- [NASA FIRMS](https://firms.modaps.eosdis.nasa.gov/): A near-real-time map of fires and other heat, useful for checking reported strikes, though a hot spot is not proof of an attack.
- [NASA astronaut photos](https://eol.jsc.nasa.gov): Public photos taken from the space station, including the Ever Given stuck in the Suez Canal.
