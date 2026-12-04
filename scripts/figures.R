# Create national map panels and a common-legend area figure from completed rasters.
suppressPackageStartupMessages(library(terra))
args <- commandArgs(TRUE)
if (length(args) < 2L) stop("Usage: Rscript scripts/figures.R output_directory map_directory [map_directory ...]")
out <- args[1]
dirs <- args[-1]
dir.create(out, recursive = TRUE, showWarnings = FALSE)
sections <- lapply(dirs, function(dir) {
  meta <- jsonlite::read_json(file.path(dir, "Metadata.json"))
  if (isTRUE(meta$sample)) stop("Use national products for national figures")
  f <- list.files(dir, "^Landuse_Denmark.*\\.tif$", full.names = TRUE)
  stopifnot(length(f) == 1L)
  data <- read.csv(file.path(dir, "AreaStatistics.csv"))
  list(raster = rast(f), areas = data, meta = meta)
})
colours <- sections[[1]]$areas$colour
labels <- c("Forest, dry, poor", "Forest, wet, poor", "Forest, dry, rich", "Forest, wet, rich",
            "Open, dry, poor", "Open, wet, poor", "Open, dry, rich", "Open, wet, rich",
            "Agriculture", "Urban", "Production forest", "Other")
years <- vapply(sections, function(x) as.character(x$meta$basemap$year), character(1))
status <- vapply(sections, function(x) x$meta$status, character(1))
mapnames <- ifelse(status == "legacy", paste(years, "legacy"), years)
header <- if (any(status == "provisional")) "Denmark land use | provisional crosswalks" else "Denmark land use"
map_panel <- function() {
  layout(rbind(seq_along(sections), rep(length(sections) + 1L, length(sections))), heights = c(5, 1))
  par(oma = c(1, 0, 3, 0), mar = c(0.5, 0.4, 2, 0.4))
  for (i in seq_along(sections)) {
    x <- sections[[i]]$raster
    plot(x, maxcell = 1000000, type = "classes", col = colours, legend = FALSE, axes = FALSE,
         main = mapnames[i], xlim = c(435000, 900000), ylim = c(6039000, 6410000),
         mar = c(0.5, 0.4, 2, 0.4))
    if (i == 1L) {
      segments(460000, 6058000, 510000, 6058000, lwd = 2)
      text(485000, 6066500, "50 km", cex = 0.66)
      arrows(849000, 6358000, 849000, 6388000, length = 0.06)
      text(849000, 6396000, "N", cex = 0.72)
    }
  }
  plot.new()
  legend("center", legend = labels, fill = colours, ncol = 3, bty = "n", cex = 0.8)
  mtext(header, outer = TRUE, line = 1, cex = 1.2, font = 2)
  mtext("10 m source grids  |  Common Skovnatur overlay  |  Basemap and SGAV Markblokke", side = 1,
        outer = TRUE, line = 0, cex = 0.62, col = "#46535B")
}
width <- max(7, 4.1 * length(sections))
grDevices::cairo_pdf(file.path(out, "NationalMaps.pdf"), width = width, height = 6)
map_panel()
dev.off()
grDevices::png(file.path(out, "NationalMaps.png"), width = width, height = 6, units = "in", res = 250, type = "cairo")
map_panel()
dev.off()
summary <- do.call(rbind, lapply(seq_along(sections), function(i) {
  cbind(year = years[i], status = status[i], sections[[i]]$areas)
}))
write.csv(summary, file.path(out, "NationalSummary.csv"), row.names = FALSE)
areas <- vapply(sections, function(x) x$areas$square_kilometres, numeric(12))
nature_areas <- colSums(areas[1:8, , drop = FALSE])
write.csv(data.frame(year = years, status = status, total_existing_nature_km2 = nature_areas),
          file.path(out, "TotalNature.csv"), row.names = FALSE)
year_colours <- c("#576570", "#39807F", "#926441", "#A34F54")[seq_along(sections)]
area_panel <- function() {
  par(mfrow = c(2, 1), oma = c(0, 0, 3, 0))
  for (ids in list(8:1, 12:9)) {
    par(mar = c(4, 12, 2, 2))
    barplot(t(areas[ids, , drop = FALSE]), horiz = TRUE, beside = TRUE, las = 1,
            col = year_colours, border = NA, names.arg = labels[ids], xlab = "Area (km²)",
            main = if (max(ids) == 8L) "Terrestrial nature" else "Other land uses",
            legend.text = mapnames, args.legend = list(x = "bottomright", bty = "n", cex = 0.84))
  }
  mtext(header, outer = TRUE, line = 1, cex = 1.14, font = 2)
}
grDevices::cairo_pdf(file.path(out, "ClassAreaComparison.pdf"), width = 10, height = 8.5)
area_panel()
dev.off()
grDevices::png(file.path(out, "ClassAreaComparison.png"), width = 10, height = 8.5,
               units = "in", res = 250, type = "cairo")
area_panel()
dev.off()
