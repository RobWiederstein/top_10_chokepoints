# background of the title slide: two shipping lanes, drawn as dots of ship signals, that squeeze together like an
# hourglass on its side; the title goes above the neck, the name and date below it
set.seed(10)
# height of a lane, on a slide 1600 wide and 1000 high; side is 1 for the upper lane, -1 for the lower
height <- function(x, side) 500 + side * (32 + 440 * (abs(x - 800) / 800)^2.2)
# x positions at the given shares of the curve's length, so dots stay evenly spaced where it is steep
along <- function(side, share) {
  x <- seq(-10, 1610, by = 1)
  walked <- c(0, cumsum(sqrt(1 + diff(height(x, side))^2)))
  approx(walked, x, share * max(walked))$y
}
lane <- function(side) {
  x <- along(side, seq(0, 1, length.out = 215))
  data.frame(x = x + rnorm(length(x), 0, 1.5), y = height(x, side) + rnorm(length(x), 0, 2.2), size = runif(length(x), 0.6, 1.25))
}
stray <- function(side, n = 500) {
  x <- along(side, runif(n))
  data.frame(x = x + rnorm(n, 0, 7), y = height(x, side) + rnorm(n, 0, 11), size = runif(n, 0.15, 0.4))
}
dots <- rbind(lane(1), lane(-1))
haze <- rbind(stray(1), stray(-1))

png("output/intro/title_background.png", 1600, 1000, res = 100, type = "cairo")
par(mar = c(0, 0, 0, 0), bg = "#071a2f")   # the darkest blue of the beacon maps
plot(NULL, xlim = c(0, 1600), ylim = c(0, 1000), axes = FALSE, xaxs = "i", yaxs = "i", ann = FALSE)
points(haze$x, haze$y, pch = 16, cex = haze$size, col = "#e8b93a99")
for (glow in list(c(3.2, 0.07), c(2.1, 0.14))) points(dots$x, dots$y, pch = 16, cex = dots$size * glow[1], col = adjustcolor("#f2c230", glow[2]))
points(dots$x, dots$y, pch = 16, cex = dots$size * 0.95, col = "#f6cf4f")
points(dots$x, dots$y, pch = 16, cex = dots$size * 0.4, col = "#fdf6b2")   # the brightest color of the beacon maps
dev.off()
