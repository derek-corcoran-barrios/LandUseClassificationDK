# Cross-tabulate on the Basemap03 grid and report the change in coverage separately.
compare_landuse <- function(from, to, out, grid = from) {
  paths <- c(from, to, grid)
  if (!all(file.exists(paths))) stop("Build the national input maps before running this comparison.")
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  scratch <- file.path("Intermediates", "Comparison")
  dir.create(scratch, recursive = TRUE, showWarnings = FALSE)
  options_before <- terra::terraOptions(print = FALSE)[c("memmax", "memfrac", "progress", "tempdir")]
  on.exit(do.call(terra::terraOptions, options_before), add = TRUE)
  terra::terraOptions(memmax = 1, memfrac = 0.15, progress = 0, tempdir = normalizePath(scratch))
  grid <- terra::rast(paths[3])
  a <- terra::rast(paths[1]); b <- terra::rast(paths[2])
  class_names <- c("Outside_or_missing", "ForestDryPoor", "ForestWetPoor", "ForestDryRich", "ForestWetRich",
                   "OpenDryPoor", "OpenWetPoor", "OpenDryRich", "OpenWetRich", "Agriculture", "Urban",
                   "ProductionForest", "Other", "SolarPanels", "InlandWater")
  last_id <- function(x) {
    categories <- terra::cats(x)[[1]]
    if (is.null(categories)) return(12L)
    ids <- match(categories[[2]], class_names) - 1L
    max(c(12L, ids[which(ids == categories[[1]])]))
  }
  legend <- head(class_names, max(last_id(a), last_id(b)) + 1L)
  stride <- length(legend)
  class_ids <- seq.int(0L, stride - 1L)
  outputs <- file.path(out, c("TransitionCounts.csv", "TransitionHectares.csv", "CoverageAndAgreement.csv",
                              "AreaDifferences.csv", "Disagreements.tif", "DisagreementLegend.csv", "LargestTransitions.csv"))
  marker <- file.path(out, "complete.rds")
  fingerprint <- list(inputs = unname(tools::md5sum(paths)), code = unname(tools::md5sum("scripts/compare.R")))
  if (file.exists(marker) && all(file.exists(outputs)) && identical(readRDS(marker), fingerprint)) {
    message("Reused comparison in ", out)
    return(invisible(out))
  }
  align <- function(x) {
    if (terra::compareGeom(x, grid, stopOnError = FALSE)) return(x)
    cache <- file.path(scratch, paste0(digest::digest(list(unname(tools::md5sum(terra::sources(x))),
                               fingerprint$inputs[3], terra::gdal(), "nearest-v1")), ".tif"))
    if (!file.exists(cache)) {
      tmp <- tempfile(tmpdir = scratch, fileext = ".tif")
      write_options <- list(datatype = "INT1U", NAflag = 255, gdal = c("TILED=YES", "COMPRESS=DEFLATE"))
      if (terra::same.crs(x, grid)) {
        terra::resample(x, grid, method = "near", filename = tmp, wopt = write_options)
      } else {
        terra::project(x, grid, method = "near", filename = tmp, wopt = write_options)
      }
      if (!file.rename(tmp, cache)) stop("Aligned comparison raster could not be cached")
    }
    terra::rast(cache)
  }
  common_a <- align(a)
  common_b <- align(b)
  stopifnot(terra::compareGeom(common_a, common_b, grid))

  compare_cells <- function(a, b) {
    difference <- terra::rast(a)
    raw_file <- tempfile(tmpdir = scratch, fileext = ".tif")
    terra::readStart(a)
    terra::readStart(b)
    on.exit({terra::readStop(a); terra::readStop(b)})
    out_blocks <- terra::writeStart(difference, raw_file, datatype = "INT1U", NAflag = 255,
                             gdal = c("TILED=YES", "COMPRESS=DEFLATE"), n = 20)
    counts <- numeric(stride^2)
    for (i in seq_len(out_blocks$n)) {
      row <- out_blocks$row[i]
      nr <- out_blocks$nrows[i]
      from <- terra::readValues(a, row = row, nrows = nr)
      to <- terra::readValues(b, row = row, nrows = nr)
      active <- which(!is.na(from) | !is.na(to))
      differences <- rep(NA_integer_, length(from))
      counts[1] <- counts[1] + length(from) - length(active)
      from <- from[active]
      to <- to[active]
      from[is.na(from)] <- 0L
      to[is.na(to)] <- 0L
      if (any(!from %in% class_ids | !to %in% class_ids)) stop("Unexpected class ID")
      code <- stride * from + to
      counts <- counts + tabulate(code + 1L, nbins = stride^2)
      changed <- which(from != to)
      differences[active[changed]] <- code[changed]
      terra::writeValues(difference, differences, row, nr)
    }
    list(counts = matrix(counts, nrow = stride, byrow = TRUE, dimnames = list(legend, legend)),
         raster = terra::writeStop(difference))
  }
  result <- compare_cells(common_a, common_b)
  counts <- result$counts
  stopifnot(sum(counts) == terra::ncell(grid))
  cell_ha <- prod(terra::res(grid)) / 1e4
  as_table <- function(x) data.frame(from_class = rownames(x), x, check.names = FALSE)
  write.csv(as_table(counts), outputs[1], row.names = FALSE)
  write.csv(as_table(counts * cell_ha), outputs[2], row.names = FALSE)
  shared <- counts[-1, -1]
  common <- sum(shared)
  agree <- sum(diag(shared))
  write.csv(data.frame(common_domain_cells = common, agreeing_common_domain_cells = agree,
                       disagreeing_common_domain_cells = common - agree,
                       agreement_percent = 100 * agree / common,
                       from_only_cells_on_comparison_grid = sum(counts[-1, 1]),
                       to_only_cells_on_comparison_grid = sum(counts[1, -1]),
                       neither_cells = counts[1, 1], cell_area_ha = cell_ha,
                       from_same_native_geometry = terra::compareGeom(a, grid, stopOnError = FALSE),
                       to_same_native_geometry = terra::compareGeom(b, grid, stopOnError = FALSE)),
            outputs[3], row.names = FALSE)
  write.csv(data.frame(class = legend[-1], common_domain_from_ha = rowSums(shared) * cell_ha,
                       common_domain_to_ha = colSums(shared) * cell_ha,
                       common_domain_delta_ha = (colSums(shared) - rowSums(shared)) * cell_ha,
                       all_grid_from_ha = rowSums(counts)[-1] * cell_ha,
                       all_grid_to_ha = colSums(counts)[-1] * cell_ha), outputs[4], row.names = FALSE)
  tmp <- file.path(out, "Disagreements.part.tif")
  terra::writeRaster(result$raster, tmp, overwrite = TRUE, filetype = "COG", datatype = "INT1U", NAflag = 255,
              gdal = c("COMPRESS=DEFLATE", "OVERVIEW_RESAMPLING=NEAREST"))
  if (!file.rename(tmp, outputs[5])) stop("Could not finalize the disagreement map")
  look <- expand.grid(to = class_ids, from = class_ids)
  look <- look[look$from != look$to, ]
  write.csv(data.frame(id = stride * look$from + look$to,
                       from_class = legend[look$from + 1L], to_class = legend[look$to + 1L]),
            outputs[6], row.names = FALSE)
  transitions <- as.data.frame(as.table(counts))
  names(transitions) <- c("from_class", "to_class", "cells")
  transitions <- transitions[as.character(transitions$from_class) != as.character(transitions$to_class) &
                               transitions$cells > 0, ]
  transitions$hectares <- transitions$cells * cell_ha
  write.csv(transitions[order(-transitions$cells), ], outputs[7], row.names = FALSE)
  saveRDS(fingerprint, marker)
  message("Compared ", format(common, big.mark = ","), " shared cells in ", out)
  invisible(out)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  if (length(args) != 4L) {
    stop("Usage: Rscript scripts/compare.R from.tif to.tif output_directory comparison_grid.tif")
  }
  compare_landuse(args[1], args[2], args[3], args[4])
}
