# Create national map panels and a common-legend area figure from completed rasters.
make_landuse_figures <- function(out, dirs) {
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  sections <- lapply(dirs, function(dir) {
    meta <- jsonlite::read_json(file.path(dir, "Metadata.json"))
    if (isTRUE(meta$sample)) stop("Use national products for national figures")
    f <- list.files(dir, "^Landuse_Denmark.*\\.tif$", full.names = TRUE)
    stopifnot(length(f) == 1L)
    data <- read.csv(file.path(dir, "AreaStatistics.csv"))
    list(raster = terra::rast(f), areas = data, meta = meta)
  })
  colours <- sections[[1]]$areas$colour
  labels <- c("Forest, dry, poor", "Forest, wet, poor", "Forest, dry, rich", "Forest, wet, rich",
              "Open, dry, poor", "Open, wet, poor", "Open, dry, rich", "Open, wet, rich",
              "Agriculture", "Urban", "Production forest", "Other")
  years <- vapply(sections, function(x) as.character(x$meta$basemap$year), character(1))
  status <- vapply(sections, function(x) x$meta$status, character(1))
  mapnames <- ifelse(status %in% c("legacy", "provisional"), paste0(years, " (", status, ")"), years)
  header <- if (any(status == "provisional")) "Denmark land use | provisional crosswalks" else "Denmark land use"
  map_panel <- function() {
    layout(rbind(seq_along(sections), rep(length(sections) + 1L, length(sections))), heights = c(5, 1.3))
    par(oma = c(1.8, 0, 3, 0), mar = c(0.4, 0.4, 2, 0.4))
    for (i in seq_along(sections)) {
      x <- sections[[i]]$raster
      terra::plot(x, maxcell = 1000000, type = "classes", col = colours, legend = FALSE, axes = FALSE,
           main = mapnames[i], xlim = c(435000, 900000), ylim = c(6039000, 6410000),
           mar = c(0.5, 0.4, 2, 0.4))
      if (i == 1L) {
        segments(460000, 6058000, 510000, 6058000, lwd = 2)
        text(485000, 6066500, "50 km", cex = 0.66)
        arrows(849000, 6358000, 849000, 6388000, length = 0.06)
        text(849000, 6396000, "N", cex = 0.72)
      }
    }
    par(mar = rep(0, 4), xpd = NA)
    plot.new()
    legend("center", legend = labels, fill = colours, ncol = 3, bty = "n", cex = 0.85, y.intersp = 0.9)
    mtext(header, outer = TRUE, line = 1, cex = 1.2, font = 2)
    mtext("10 m source grids  |  Common Skovnatur overlay  |  Basemap (Gregor Levin, Aarhus University) and SGAV Markblokke", side = 1,
          outer = TRUE, line = 0.35, cex = 0.56, col = "#46535B")
  }
  width <- max(7, 4.1 * length(sections))
  pdf_device <- if (capabilities("cairo")) grDevices::cairo_pdf else grDevices::pdf
  png_type <- if (capabilities("cairo")) "cairo" else getOption("bitmapType")
  pdf_device(file.path(out, "NationalMaps.pdf"), width = width, height = 6.4)
  map_panel()
  dev.off()
  grDevices::png(file.path(out, "NationalMaps.png"), width = width, height = 6.4, units = "in", res = 250, type = png_type)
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
    layout(matrix(1:3, ncol = 1), heights = c(4.2, 3.2, 0.55))
    par(oma = c(0, 0, 3, 0))
    for (ids in list(8:1, 12:9)) {
      par(mar = c(3.8, 12, 2, 2))
      ticks <- pretty(c(0, max(areas[ids, ])))
      barplot(t(areas[ids, , drop = FALSE]), horiz = TRUE, beside = TRUE, las = 1,
              col = year_colours, border = NA, names.arg = labels[ids], xlab = "Area (km²)",
              xlim = c(0, max(ticks)), axes = FALSE,
              main = if (max(ids) == 8L) "Terrestrial nature" else "Other land uses")
      axis(1, at = ticks, labels = format(ticks, big.mark = ",", trim = TRUE))
    }
    par(mar = rep(0, 4), xpd = NA)
    plot.new()
    legend("center", legend = mapnames, fill = year_colours, horiz = TRUE, bty = "n", cex = 0.88)
    mtext(header, outer = TRUE, line = 1, cex = 1.14, font = 2)
  }
  pdf_device(file.path(out, "ClassAreaComparison.pdf"), width = 10, height = 8.5)
  area_panel()
  dev.off()
  grDevices::png(file.path(out, "ClassAreaComparison.png"), width = 10, height = 8.5,
                 units = "in", res = 250, type = png_type)
  area_panel()
  dev.off()

  # Quantify changed source categories before forest alignment and land-use overlays.
  nature_labels <- sections[[1]]$areas$class[sections[[1]]$areas$role == "nature"]
  candidates <- lapply(seq_along(dirs), function(i) {
    used <- read.csv(file.path(dirs[i], "Basemap_crosswalk_used.csv"))
    used <- used[used$SN_ModelClass %in% nature_labels, ]
    cells <- aggregate(used$Count, used[c("SN_ModelClass", "C_01", "C_03")], sum)
    names(cells)[4] <- "source_cells"
    data.frame(year = years[i], status = status[i], cells,
               source_area_km2 = cells$source_cells * prod(terra::res(sections[[i]]$raster)) / 1e6)
  })
  write.csv(do.call(rbind, candidates), file.path(out, "NatureCandidateSources.csv"), row.names = FALSE)

  if (sections[[1]]$meta$basemap$version == "03") {
    grid <- sections[[1]]$raster
    jsonlite::write_json(list(reference = basename(terra::sources(grid)),
                              extent = setNames(as.vector(terra::ext(grid)), c("xmin", "xmax", "ymin", "ymax")),
                              rows = nrow(grid), columns = ncol(grid), resolution_metres = terra::res(grid),
                              CRS_WKT = terra::crs(grid), method = "nearest-neighbour",
                              domain = "Include coverage differences as a separate outside-or-missing state"),
                         file.path(out, "ComparisonGrid.json"), auto_unbox = TRUE, pretty = TRUE)
  }
  invisible(out)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  if (length(args) < 2L) stop("Usage: Rscript scripts/figures.R output_directory map_directory [map_directory ...]")
  make_landuse_figures(args[1], args[-1])
}
