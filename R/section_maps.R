# the elevation maps without their title and legend, as backgrounds for the ten section slides
places <- c("hormuz", "taiwan", "suez", "turkish_straits", "panama", "malacca", "bab_el_mandeb", "gibraltar",
            "danish_straits", "dover")
for (place in places) {
  # squeezed 5% in height to the slide's 16:10 shape, so no bars show at the sides
  # the map's frame sits at the same spot on every picture save_map() makes: left, top, width, height
  sf::gdal_utils("translate", sprintf("output/%s/%s_elevation.png", place, place), sprintf("output/%s/%s_section.webp", place, place),
                 config_options = c(GDAL_PAM_ENABLED = "NO"),
                 options = c("-q", "-of", "WEBP", "-srcwin", "31", "115", "1937", "1269",
                             "-outsize", "1937", "1211", "-r", "lanczos", "-co", "QUALITY=85"))
}
