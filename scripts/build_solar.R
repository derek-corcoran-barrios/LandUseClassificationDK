source("scripts/config.R", local = TRUE)
source("scripts/classification_tables.R", local = TRUE)

solar_version <- "0.2.0"
solar_output_root <- file.path("FinalLayers", paste0("v", solar_version))

# Extract the explicitly mapped solar facility categories, without treating all energy or sealed land as solar.
solar_sources <- function(edition, grid, work) {
  info <- version_info(edition)
  basemap <- find_basemap(edition)
  if (!is.na(info$solar_member)) {
    path <- file.path(dirname(basemap$tif), basename(info$solar_member))
    vat_path <- paste0(path, ".vat.dbf")
    if (!all(file.exists(c(path, vat_path)))) stop("Run download_landuse_inputs('", edition, "') to extract the solar layer.")
    vat <- foreign::read.dbf(vat_path, as.is = TRUE)
    code <- vat$VALUE[vat$C_01 == 50990104 & normal_description(vat$C_04) %in%
                         c("solar energy", "technical area, solar power")]
    if (length(code) != 1L) stop("The solar VAT must identify one verified solar category.")
    raster <- terra::rast(path)
    if (edition == "04" && !terra::same.crs(raster, grid)) {
      # Both source metadata files describe ETRS89 / UTM 32N. The solar
      # GeoTIFF adds an explicit zero datum shift to the same projection.
      normal_crs <- function(x) trimws(sub(" +towgs84=0,0,0,0,0,0,0", "", terra::crs(x, proj = TRUE), fixed = TRUE))
      stopifnot(identical(normal_crs(raster), normal_crs(grid)),
                terra::compareGeom(raster, grid, crs = FALSE, res = TRUE))
      terra::crs(raster) <- terra::crs(grid)
    }
    return(list(rasters = list(raster), values = list(code), files = c(path, vat_path),
                definitions = paste0(info$solar_member, " (VAT value ", code, ")")))
  }

  vat <- read_vat(basemap$vat)
  technical_solar <- vat$C_01 == 50990104 & normal_description(vat$C_03) == "technical area, solar power"
  block_solar <- vat$C_06 == 61000800 & normal_description(vat$C_08) == "field block, solar panels"
  if (!any(technical_solar) || !any(block_solar)) stop("The Basemap05 VAT does not identify the expected solar objects.")
  mark <- find_mark(info$year)
  layer <- sf::st_layers(mark)$name[1]
  blocks <- sf::st_read(mark, query = sprintf('SELECT * FROM "%s" WHERE "MB_TYPE" = \'SOL\'', layer), quiet = TRUE)
  if (!nrow(blocks)) stop("The official Markblokke 2024 archive has no SOL blocks.")
  blocks <- terra::vect(blocks)
  if (!terra::same.crs(blocks, grid)) blocks <- terra::project(blocks, terra::crs(grid))
  mask_path <- file.path(work, "markblokke_sol.tif")
  if (!file.exists(mask_path)) {
    tmp <- tempfile(tmpdir = work, fileext = ".tif")
    terra::rasterize(blocks, grid, field = 1, filename = tmp,
                     wopt = list(datatype = "INT1U", NAflag = 255, gdal = c("TILED=YES", "COMPRESS=DEFLATE")))
    if (!file.rename(tmp, mask_path)) stop("Could not finish the aligned Markblokke SOL mask.")
  }
  list(rasters = list(terra::rast(basemap$tif), terra::rast(mask_path)),
       values = list(vat$Value[technical_solar | block_solar], 1L),
       basemap_cells = sum(vat$Count[technical_solar | block_solar]),
       files = c(basemap$tif, basemap$vat, mark, paste0(tools::file_path_sans_ext(mark), c(".dbf", ".shx", ".prj"))),
       definitions = c("Basemap05 detailed VAT primary C_01=50990104 or agricultural C_06=61000800",
                       "Markblokke 2024 MB_TYPE=SOL (polygon rasterized at Basemap cell centres)"))
}

# Use sparse indices on the wide Basemap05 grid to read each source only once.
solar_candidates <- function(sources, row, n, columns) {
  if (is.null(sources$cells)) {
    return(Map(function(x, values) which(terra::readValues(x, row = row, nrows = n) %in% values),
               sources$rasters, sources$values))
  }
  start <- (as.double(row) - 1) * columns
  end <- start + as.double(n) * columns
  lapply(sources$cells, function(cells) {
    bounds <- findInterval(c(start, end), cells)
    if (bounds[1] == bounds[2]) return(integer())
    cells[seq.int(bounds[1] + 1L, bounds[2])] - start
  })
}

write_solar_map <- function(base, sources, legend, work) {
  raw_file <- tempfile(tmpdir = work, fileext = ".tif")
  on.exit(unlink(c(raw_file, paste0(raw_file, ".aux.xml"))))
  inputs <- if (is.null(sources$cells)) c(list(base), sources$rasters) else list(base)
  for (x in inputs) terra::readStart(x)
  on.exit(for (x in inputs) terra::readStop(x), add = TRUE, after = FALSE)
  output <- terra::rast(base)
  bounds <- terra::writeStart(output, raw_file, datatype = "INT1U", NAflag = 255, n = 20,
                              gdal = c("TILED=YES", "COMPRESS=DEFLATE"))
  for (i in seq_len(bounds$n)) {
    row <- bounds$row[i]
    n <- bounds$nrows[i]
    values <- terra::readValues(base, row = row, nrows = n)
    solar <- Reduce(union, solar_candidates(sources, row, n, ncol(base)))
    values[solar[values[solar] %in% 9:12]] <- 13L
    terra::writeValues(output, values, row, n)
  }
  output <- terra::writeStop(output)
  levels(output) <- legend[c("id", "class")]
  terra::coltab(output) <- data.frame(value = legend$id, colour = legend$colour)
  tmp <- file.path(work, "map.tif")
  terra::writeRaster(output, tmp, overwrite = TRUE, filetype = "COG", datatype = "INT1U", NAflag = 255,
                     gdal = c("COMPRESS=DEFLATE", "OVERVIEW_RESAMPLING=NEAREST", "NUM_THREADS=2"))
  tmp
}

# Independently verify the delivered COG against the original map and source footprint in strips.
audit_solar_map <- function(base, sources, output, old_area, legend) {
  stopifnot(do.call(terra::compareGeom, c(list(base, output), sources$rasters)))
  inputs <- if (is.null(sources$cells)) c(list(base, output), sources$rasters) else list(base, output)
  for (x in inputs) terra::readStart(x)
  on.exit(for (x in inputs) terra::readStop(x))
  counts <- numeric(13L)
  transfers <- numeric(12L)
  source_counts <- numeric(length(sources$rasters))
  overlap <- protected <- outside <- 0
  for (row in seq.int(1L, nrow(base), by = 128L)) {
    n <- min(128L, nrow(base) - row + 1L)
    before <- terra::readValues(base, row = row, nrows = n)
    after <- terra::readValues(output, row = row, nrows = n)
    found <- solar_candidates(sources, row, n, ncol(base))
    source_counts <- source_counts + lengths(found)
    if (length(found) > 1L) overlap <- overlap + length(Reduce(intersect, found))
    solar <- Reduce(union, found)
    change <- solar[before[solar] %in% 9:12]
    transfers <- transfers + tabulate(before[change], nbins = 12L)
    protected <- protected + sum(before[solar] %in% 1:8)
    outside <- outside + sum(is.na(before[solar]))
    before[change] <- 13L
    if (!identical(before, after) &&
        (!identical(is.na(before), is.na(after)) || any(before != after, na.rm = TRUE))) {
      stop("Solar validation failed at raster row ", row)
    }
    counts <- counts + tabulate(after, nbins = 13L)
  }
  stopifnot(all(counts == c(old_area$cells - transfers, sum(transfers))),
            sum(counts) == sum(old_area$cells), sum(source_counts) - overlap == counts[13] + protected + outside)
  cell_m2 <- prod(terra::res(base))
  list(areas = cbind(legend, cells = counts, hectares = counts * cell_m2 / 1e4,
                     square_kilometres = counts * cell_m2 / 1e6, percent = 100 * counts / sum(counts)),
       source = data.frame(measure = c(sources$definitions, "Cells in both sources", "Nature retained within footprint",
                                        "Footprint outside national domain", "Cells assigned SolarPanels"),
                           cells = c(source_counts, overlap, protected, outside, counts[13])),
       validation = data.frame(national_cells = sum(counts), missing_cells_inside_domain = 0,
                               populated_cells_outside_domain = 0, wrong_priority_cells = 0,
                               invalid_class_cells = 0, native_geometry_and_crs = TRUE),
       transitions = data.frame(from_class = old_area$class, cells_to_solar = transfers,
                                hectares_to_solar = transfers * cell_m2 / 1e4))
}

build_solar_landuse <- function(edition, provisional = FALSE, output_root = solar_output_root) {
  invisible(version_info(edition))
  name <- paste0("Basemap", edition)
  subdir <- if (provisional) file.path("Provisional", name) else name
  base_dir <- file.path("FinalLayers", subdir)
  original <- file.path(base_dir, paste0("Landuse_Denmark_", name, ".tif"))
  if (!file.exists(original)) stop("Build the 12-class national map first using build_landuse('", edition, "').")
  meta <- jsonlite::read_json(file.path(base_dir, "Metadata.json"))
  original_hash <- unname(tools::md5sum(original))
  stopifnot(!isTRUE(meta$sample), identical(original_hash, meta$raster_md5))
  base <- terra::rast(original)
  intermediate <- file.path("Intermediates", "Solar", subdir)
  dir.create(intermediate, recursive = TRUE, showWarnings = FALSE)
  temp_options <- terra::terraOptions(print = FALSE)[c("memmax", "memfrac", "tempdir")]
  on.exit(do.call(terra::terraOptions, temp_options), add = TRUE)
  terra::terraOptions(memmax = 0.8, memfrac = 0.14, tempdir = normalizePath(intermediate))
  # The SOL rasterization checkpoint follows the matching polygon source and the baseline grid.
  mark <- if (edition == "05") find_mark(2024) else character()
  mark_files <- c(mark, if (length(mark)) paste0(tools::file_path_sans_ext(mark), c(".dbf", ".shx", ".prj")))
  mark_key <- digest::digest(list(original_hash, tools::md5sum(mark_files), body(solar_sources), terra::gdal()))
  work <- file.path(intermediate, mark_key)
  dir.create(work, showWarnings = FALSE)
  sources <- solar_sources(edition, base, work)
  source_hashes <- tools::md5sum(sources$files)
  if (anyNA(source_hashes)) stop("Could not verify the solar source files.")
  stopifnot(do.call(terra::compareGeom, c(list(base), sources$rasters)))
  old_area <- read.csv(file.path(base_dir, "AreaStatistics.csv"))
  stopifnot(identical(old_area$id, 1:12))
  legend <- rbind(old_area[c("id", "class", "role", "colour")],
                  data.frame(id = 13L, class = "SolarPanels", role = "non_nature", colour = "#6847A6"))
  key <- digest::digest(list(solar_version, original_hash, source_hashes, old_area, legend,
                             tools::md5sum("scripts/build_solar.R"), terra::gdal()))
  out <- file.path(output_root, subdir)
  filename <- basename(original)
  if (dir.exists(out)) {
    current <- file.path(out, "Metadata.json")
    if (file.exists(current)) {
      previous <- jsonlite::read_json(current)
      if (identical(previous$solar$key, key) &&
          identical(previous$raster_md5, unname(tools::md5sum(file.path(out, filename))))) {
        message("Reused verified solar build in ", out)
        return(invisible(out))
      }
    }
    stop("A different build already exists at ", out, ". Choose another output_root.")
  }
  work <- file.path(work, key)
  dir.create(work, showWarnings = FALSE)
  if (edition == "05") {
    checkpoint <- file.path(work, "solar_cells.rds")
    if (!file.exists(checkpoint)) {
      message(name, " indexing source solar cells on the native grid")
      cells <- Map(function(raster, values) sort(unique(terra::cells(raster, values)[[1]])),
                   sources$rasters, sources$values)
      tmp <- tempfile(tmpdir = work)
      saveRDS(cells, tmp)
      if (!file.rename(tmp, checkpoint)) stop("Could not save the solar cell index.")
    }
    sources$cells <- readRDS(checkpoint)
    stopifnot(length(sources$cells[[1]]) == sources$basemap_cells)
  }
  tif <- file.path(work, "map.tif")
  if (!file.exists(file.path(work, "map_complete"))) {
    message(name, " creating the solar land-use raster")
    write_solar_map(base, sources, legend, work)
    writeLines(key, file.path(work, "map_complete"))
  }
  result <- terra::rast(tif)
  category <- terra::cats(result)[[1]]
  stopifnot(identical(category[[2]], legend$class), terra::has.colors(result),
            any(grepl("LAYOUT=COG", terra::describe(tif), fixed = TRUE)))
  cache <- file.path(work, "audit.rds")
  if (!file.exists(cache)) {
    message(name, " verifying solar assignments cell by cell")
    audit <- audit_solar_map(base, sources, result, old_area, legend)
    tmp <- tempfile(tmpdir = work)
    saveRDS(audit, tmp)
    if (!file.rename(tmp, cache)) stop("Could not save the solar audit checkpoint.")
  } else audit <- readRDS(cache)

  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  staged <- tempfile("solar-", tmpdir = dirname(out))
  dir.create(staged)
  on.exit(unlink(staged, recursive = TRUE), add = TRUE)
  stopifnot(file.copy(tif, file.path(staged, filename)),
            file.copy(paste0(tif, ".aux.xml"), file.path(staged, paste0(filename, ".aux.xml"))))
  carried <- intersect(c("Basemap_crosswalk_used.csv", "MarkblokkeTypes.csv", "sessionInfo.txt"), list.files(base_dir))
  stopifnot(all(file.copy(file.path(base_dir, carried), staged)))
  readr::write_csv(legend, file.path(staged, sub("\\.tif$", "_legend.csv", filename)))
  readr::write_csv(audit$areas, file.path(staged, "AreaStatistics.csv"))
  readr::write_csv(audit$validation, file.path(staged, "Validation.csv"))
  readr::write_csv(audit$source, file.path(staged, "SourceAudit.csv"))
  readr::write_csv(audit$transitions, file.path(staged, "SolarTransitions.csv"))
  readr::write_csv(data.frame(source = c(original, names(source_hashes)), md5 = c(original_hash, unname(source_hashes))),
                   file.path(staged, "input_provenance.csv"))
  stopifnot(identical(unname(tools::md5sum(tif)), unname(tools::md5sum(file.path(staged, filename)))))
  meta$version <- solar_version
  meta$raster_md5 <- unname(tools::md5sum(tif))
  meta$validation <- audit$validation
  meta$solar <- list(id = 13L, class = "SolarPanels", sources = sources$definitions,
                     footprint = "Mapped ground-based solar installations; includes the 2024 SOL field-block footprint",
                     hierarchy = "Nature > SolarPanels > Agriculture > Urban > ProductionForest > Other", key = key)
  jsonlite::write_json(meta, file.path(staged, "Metadata.json"), auto_unbox = TRUE, pretty = TRUE, digits = NA)
  if (!file.rename(staged, out)) stop("Could not install the verified solar build in ", out)
  message("Verified solar land use in ", out)
  invisible(out)
}
