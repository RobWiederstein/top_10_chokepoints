# Project instructions

Maps and facts for a series of 11 blog posts on robwiederstein.org: an introduction to
chokepoints, then a close-up of each of ten. Not a US-centric view.

These rules are adapted from `rkw/r-project-template`. Its structure (R package, tests, CI)
does not apply here. Do not restructure the project to match it unless asked.

## Firm rules

- Never commit data, a key or another secret. The repository is code only.
- Never commit an `.Rproj` file.
- Do not commit or push until asked.
- Every fact in `output/chokepoint_series.csv` needs a source. Leave it blank if there is none.

## Working together

- The assistant makes the edits while the owner watches in RStudio. Work in small steps, and say what changed.
- Look at every map after drawing it.

## Layout

- `main.R`: runs the finished scripts in order. All other scripts are in `R/`; run them from the project root, since every path starts there.
- `plots.md`: every plot side by side, to preview in RStudio.
- `01_hormuz.R`: the Hormuz elevation and ship beacon maps. It is the template for the other nine.
- `draft_radar.R`: ships by radar on two dates. It runs `01_hormuz.R` first to get the frame, land and labels.
- `hormuz_radar_passes.R`: finds likely ships in all 62 radar passes, six months before and after the war began. Takes about 90 minutes from scratch, so it is not in `main.R`. Run it again to fill gaps.
- `bab_el_mandeb_strikes.R`: attacks per month in and around the Red Sea, from Wikipedia's list, with the Gaza war and Saudi blockade periods marked. Attacks after August 11, 2026 are typed in by hand.
- `hormuz_gas_prices.R`: natural gas prices in Asia and the US. Never delete or overwrite `data-raw/source/gas_prices_asia_us.csv`; the owner wants that download preserved.
- `ship_alerts_weekly.R`: UKMTO attacks, other warnings and advisories per week. Needs `data-raw/ukmto_alerts.csv`, exported by hand, so it is not in `main.R`.
- `hormuz_strikes.R`: attacks on ships, from the IMO's list: drawn on the elevation map's frame (it runs `01_hormuz.R` for that). Attacks too vague to place are counted in the legend, never guessed. It also draws the attacks per week.
- `hormuz_radar_change.R`, then `hormuz_radar_timeline.R`: the maps and chart made from those passes.
- `02_taiwan_strait.R`: the Taiwan Strait elevation and ship beacon maps.
- `draft_radar_taiwan.R`: draft of ships by radar on December 18 and 21, 2026. No single pass covers the strait, so it joins tracks 142 and 105. Anything in the same place on two of three earlier passes is marked as fixed. Checked against OpenStreetMap: 780 of 1,055 fixed objects are within 300 m of a mapped turbine, and only 2 of 560 ships are within 200 m of one.
- `map_style.R`: text sizes, themes, and `save_map()`, shared by every map. Time series charts use `chart_theme`, built on Claus Wilke's cowplot theme: horizontal grid lines only, a named y axis, labels on the lines, and shading under a line only when the y axis starts at zero and the data are daily. Change text sizes here, not in each script.
- `03_suez_canal.R`: the Suez elevation and ship beacon maps. The canal is under a pixel wide, so it is drawn as a line; the beacon map leaves a 1 km strip of land clear on each side so the signals show.
- `04_turkish_straits.R`: the Turkish Straits elevation and ship beacon maps, both straits in one frame. The story is two bottlenecks in a row, about 250 km apart.
- `05_panama_canal.R`: the Panama elevation and ship beacon maps, plus a close-up with the locks. Uses GMRT as well as ETOPO, because ETOPO has false holes there.
- `06_malacca.R`: the Straits of Malacca and Singapore, elevation and ship beacons. The Strait of Malacca ends just west of Singapore; the dashed lines are the official limits of the Singapore Strait. The inset shades the Strait of Malacca.
- `malacca_radar.R`: ships by radar on December 20 and 21, 2026, joining tracks 171 and 18. Not in `main.R`: about 15 minutes from scratch. Do not quote counts from it; ships closer than 500 m are merged.
- `malacca_photo.R`: ships waiting off Singapore.
- `07_bab_el_mandeb.R`: elevation and ship beacons. The dashed line is the official southern limit of the Red Sea. A photo was tested and dropped: cloud, and hardly any ships.
- `bab_el_mandeb_radar.R`: ships by radar on nine days in three periods, always track 116; three of them are drawn. Not in `main.R`: about 20 minutes from scratch.
- `08_gibraltar.R`: elevation and ship beacons. Dashed lines are the strait's official ends. The angle is "busy but calm", a contrast to Hormuz and Bab el-Mandeb; the owner chose no radar map here.
- `gibraltar_photo.R`: both shores in one photo.
- `09_danish_straits.R`: elevation, ship beacons, and `depth_detail`, the one map with its own finer depth steps, because nearly all this water is under 50 m. No official-limit lines and no radar here, by choice.
- `danish_straits_photo.R`: the Great Belt Bridge, and the Oresund Bridge and tunnel.
- `10_dover.R`, `dover_photo.R`: the tenth place since December 29, 2026. The dashed line is the narrowest crossing, not an official limit.
- `10_south_china_sea.R`: not one of the ten any more, kept for the working slides. Elevation and ship beacons, in a much wider frame than the others (99.7 to 127.34 E, 5.4 to 22.9 N) but the same rectangle, by the owner's choice, with ETOPO for land height too. Disputed places get open dots. No claim lines, shading, or country name beside a reef.
- `south_china_sea_photo.R`: four disputed reefs and islands.
- `panama_lake_level.R`: Gatun Lake through the year, one line per year since 1965, with 2023 to 2026 and the canal's forecast marked.
- `panama_lake_el_nino.R`: the same lake levels, May to April, with only the very strong El Ninos colored.
- `panama_photo.R`: ships waiting off Panama City, and Gatun Lake with its locks. Drought does not show in lake photos; tested and dropped.
- `satellite_photo.R`: the function that draws a Sentinel-2 photo, shared by the photo scripts. Every photo gets an inset of the main map area with a red box, placed over land.
- `turkish_straits_photo.R`: the Bosporus and the Dardanelles, same satellite pass, same scale.
- `suez_photo.R`: Sentinel-2 photos of the Great Bitter Lake and the anchorage. They replace a radar ship map, because ships in the canal are too close to land for the 1.5 km rule.
- `lane_maps.R`, `country_dependency.R`: maps and tables for the introduction.
- `chokepoint_traffic.R`: ships per day at each place since 2019, from IMF PortWatch. One chart per place, `<place>_traffic.png`, each with its own vertical scale. The events are listed in the script.
- `chokepoint_network.R`: network graph, chokepoints to the 15 biggest importers; line width is dollars, blue is 30% or more of a country's sea imports.
- `chokepoint_network_map.R`: the same links on a globe tilted 20 degrees, with a zoomed window for Europe; run `chokepoint_network.R` first.
- `build_table.R`: writes `output/chokepoint_series.csv`, one row per place. Edit the script, not the CSV.
- `place_facts.R`: makes the facts box for a post from `output/chokepoint_series.csv`.
- `output/<place>/`: maps for one place, named `<place>_<what it shows>.png`, such as `hormuz_elevation.png`.
- `slides/chokepoints.qmd`: reveal.js deck, "Ten Global Shipping Chokepoints", with every output on its own slide so the owner can choose what to keep. One `#` heading per place. Render it from `slides/` with `quarto render chokepoints.qmd`.
- Seas are named on every close-up map with `water_label()` in `map_style.R`. Radar map titles give the date, and their legends say "Likely ship", "Same spot on earlier passes" and "Not covered".
- `output/intro/`: the introduction's maps and tables. Only the two tables shared by all posts sit loose in `output/`: `chokepoint_series.csv` and `traffic_by_year.csv`.
- `data-raw/`: downloads (not in git). `research/`: papers (not in git); also in the Zotero collection `chokepoints`.

The ten places are settled (December 26, 2026; the Strait of Dover replaced the South China Sea on December 29). `README.md` lists them and the rule behind
them, under "How the ten were chosen".

`README.md` documents each source and its license. Keep it current when a source changes.

## Commands

R runs in the `rstudio` container. From the project root on the server:

```sh
docker exec -u rstudio -w $PWD rstudio Rscript -e 'pdf(NULL); source("main.R")'
```

## Map rules

- All maps of one place share the same frame, land, labels, inset and scale bar.
- Land uses classic atlas colors, green to brown; water depth uses five blues. The depth colors and legend come from `depth_scale()` in `map_style.R`, with the numbers on the lines between colors. Every elevation map uses the same depth steps: 0-50, 50-100, 100-200, 200-1,000 and over 1,000 m.
- Land colors run from 0 to 3,500 m on every map.
- Ship density maps use hexagons of 9 square km and show average ships per radar pass. On change maps, red means fewer and blue means more.
- Scales and color rules stay the same across places. If a place needs something else, make an extra map.
- Use sources that can be published. No Esri tiles in new maps.

## References

- `chokepoints.bib` is exported from the owner's Zotero collection `chokepoints` (Better BibLaTeX, without the `file` lines). Never edit it by hand; export it again.
- Cite with `[@key]`. `ieee.csl` numbers the citations, and the References slide fills itself in.

## Font

- Slide titles and headings use Source Serif 4, set in `slides.css`; never use it inside a picture.
- All pictures and other slide text use Atkinson Hyperlegible, set once in `map_style.R` and once in `slides.css`. A new `theme_void()` with axis or legend text needs `base_family = font`.

## Chart colors

- Charts use Okabe-Ito through the names in `map_style.R` (`main_blue`, `attack_red` and so on). Never type a color code in a chart script.
- `attack_red` is only for attacks or decreases; event lines use `event_grey`. Maps keep their own colors, except the attack circles on `hormuz_strikes.png`, which use `attack_red` to match the weekly chart.

## Images for the blog

`README.md` has the details and the caption for each map, under "Images for the blog".

- Save every map with `save_map()`. It writes the PNG and a 1400 px WebP copy in `blog/`.
- Close-up maps are 10 x 7.8 inches, so they all have the same shape.
- Posts show pictures 749 px wide on a computer and 339 px on a phone. Look at a new map at both sizes.
- No source line on the picture. Add it to the caption table in `README.md`.

## Known traps

- The server has 32 GB of memory, shared with other apps. Five R workers on radar images nearly filled it. Use two.
- The beacon values (World Bank) are too large to be simple ship counts, up to 30 million in a cell. What they measure is not settled, so do not quote them as counts.
- The CIA shipping lanes only suit world or regional maps. They stop in the middle of Hormuz.
- Radar ship counts depend on the area. Always say which area a number covers.

- ETOPO depths are wrong in lagoons and lakes, and sometimes near the coast. Compare every new map with GMRT (gmrt.org) before trusting it.

## Code

- Use base R when possible. Use a package already in the project before adding one.
- Follow the tidyverse style guide (https://style.tidyverse.org).
- Delete unused code rather than commenting it out.

## Satellite images

Notes from December 2026. Use the free sources for every close-up, so the maps match
and can be published. Consider a commercial image only if one post really needs it.

| Source | Shows | Cost | Use |
|---|---|---|---|
| Sentinel-1 (Europe) | Ships, by radar; works at night and through cloud | Free | Main source for ship maps |
| Sentinel-2 (Europe) | Color and infrared photos, 10 m; needs clear sky | Free | Canals, ship queues, oil slicks |
| Landsat (NASA/USGS) | Photos back to the 1970s and 80s, about 30 m | Free | Before and after, such as Suez or Gatun Lake |
| [NASA FIRMS][firms] | Heat: fires, gas flares, factories | Free | Only where there are attacks or fires |
| Planet Labs, Vantor | Sharper photos | Paid | Last resort |

- **Credit for Sentinel images:** "Contains modified Copernicus Sentinel data [year]".
  Commercial use is allowed.
- **Restrictions:** Planet Labs and Vantor have limited Middle East images during the
  Iran war. We found no such limits on Sentinel or NASA data.
- **Comparing dates:** use the same Sentinel-1 track on both dates. Over Hormuz, each
  track repeats every 6 days. One image is one moment, not a traffic count.
- **Radar cannot tell** whose ship it is, what type, or whether it is moving. Say
  "likely ships".
- **A FIRMS hot spot is not proof of an attack.** Ports and gas flares show up too.
- **Not checked yet:** current terms for Landsat, Planet Labs and Vantor.

Ideas by place:

- **Taiwan Strait, Malacca, Gibraltar:** Sentinel-1 ship maps
- **Suez, Panama:** Sentinel-2 photos of ships in the canal and waiting; Landsat for
  Suez before and after 2015, and Gatun Lake in a drought year
- **Bab el-Mandeb:** Sentinel-1 before and after the Houthi attacks began in November 2023

[firms]: https://firms.modaps.eosdis.nasa.gov/

## Ship tracking data

Not used yet. Noted December 2026 so we do not forget it.

Large ships carry a radio beacon (AIS) that gives their position, speed, heading and
identity. Radar shows that a ship is there; beacons say which ship it is.

- **Paid sources** sell live and past positions, speed and identity: MarineTraffic (Kpler),
  VesselFinder, Windward, Lloyd's List Intelligence. MarineTraffic and VesselFinder also
  have free live maps to look at. Prices and publishing terms are not checked.
- **Free source:** [Global Fishing Watch](https://globalfishingwatch.org/our-apis/) lists ships
  found on Sentinel-1 radar from 2017 to about 5 days ago, and whether each matched a beacon.
  It needs an account and a key. Non-commercial use only (CC BY-NC 4.0), with credit.
- **Limits:** ships can turn beacons off or send false positions, which is common in Hormuz
  during the war. No beacon match is not proof that a ship is hiding.
- **Possible use:** match beacons to a radar pass at the same minute to find ships with no
  beacon.

## Side project idea: dark ships vs ships with beacons on, at Hormuz

Noted December 27, 2026. Not started; do not start it unless the owner asks.

- **Question:** how many ships a day cross with their beacons off, and who are they?
- **Method:** radar counts every ship in the narrow part of the strait. Before the war, 57 on radar went with about 73 crossings
  a day in PortWatch, or 1.28 crossings per ship seen. Apply that to the war months, then subtract PortWatch's count.
- **Rough test, March to August 2026:** about 30 ships a day, 7 with beacons on, so about 23 dark. Uses `hormuz_radar_counts.csv`
  and `portwatch_daily.csv`. Before the war the method missed by up to 15 a day by month, so give a range.
- **Outside check:** Windward counted 25 crossings on December 18, 17 of them dark, and 24 on September 27, 14 of them dark
  (read in search summaries, not at the source).
- **Weak spots:** radar also sees fishing boats, patrol boats and anchored ships, and that mix may have changed in the war.
- **Next steps:** add the radar passes from September to December with `hormuz_radar_passes.R`; count only big ships; see whether Global
  Fishing Watch's radar sightings, marked as beacon on or off, are free to use.
- **The owner's theory to test:** ships from countries Iran said were safe (in March: China, Russia, India, Iraq, Pakistan) keep their
  beacons on. This needs ship flags. Ships trading with Iran may hide from the US blockade instead, and a flag may not show the real owner.
