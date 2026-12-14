source("scripts/build_solar.R", local = TRUE)
source("scripts/national_domain.R", local = TRUE)

water_version <- "0.3.0"
water_output_root <- file.path("FinalLayers", paste0("v", water_version))

water_source_table <- function(vat, edition) {
  aggregate <- vat_aggregate(vat, edition)
  keep <- aggregate$aggregate_role == "Inland_freshwater"
  source <- data.frame(value = vat$Value[keep], code = aggregate$aggregate_code[keep],
                       description = aggregate$aggregate_description[keep], cells = vat$Count[keep])
  if (!nrow(source)) stop("No inland water classes found in the Basemap", edition, " VAT.")
  source
}

write_water_mask <- function(detailed, source, filename) {
  tmp <- tempfile(tmpdir = dirname(filename), fileext = ".tif")
  on.exit(unlink(c(tmp, paste0(tmp, ".aux.xml"))))
  terra::subst(detailed, from = source$value, to = rep(14L, nrow(source)), others = NA, raw = TRUE,
               filename = tmp, datatype = "INT1U", NAflag = 255,
               gdal = c("TILED=YES", "COMPRESS=DEFLATE", "NUM_THREADS=2"))
  if (!file.rename(tmp, filename)) stop("Could not save the inland water checkpoint.")
}

prepare_water_mask <- function(edition, input, hashes, source) {
  key <- digest::digest(list(hashes, source, body(write_water_mask), terra::gdal()))
  work <- file.path("Intermediates", "InlandWater", "Sources", paste0("Basemap", edition), key)
  dir.create(work, recursive = TRUE, showWarnings = FALSE)
  filename <- file.path(work, "inland_water_source.tif")
  if (!file.exists(filename)) {
    message("Basemap", edition, " identifying inland water from the detailed raster")
    previous <- terra::terraOptions(print = FALSE)[c("memmax", "memfrac", "tempdir")]
    on.exit(do.call(terra::terraOptions, previous))
    terra::terraOptions(memmax = 0.6, memfrac = 0.10, tempdir = normalizePath(work))
    write_water_mask(terra::rast(input$tif), source, filename)
  }
  terra::rast(filename)
}

write_water_map <- function(base, source_mask, domain, legend, filename) {
  levels(base) <- NULL
  levels(source_mask) <- NULL
  levels(domain) <- NULL
  # Match only cells inside the footprint, where the domain raster stores 12.
  rules <- expand.grid(domain = 12L, water = c(NA_integer_, 14L), previous = c(NA_integer_, 1:13))
  classes <- rules$previous
  classes[is.na(classes)] <- 12L
  classes[!is.na(rules$water) & !rules$previous %in% 1:8] <- 14L
  intermediate <- tempfile(tmpdir = dirname(filename), fileext = ".tif")
  on.exit(unlink(c(intermediate, paste0(intermediate, ".aux.xml"))))
  output <- terra::subst(c(domain, source_mask, base), from = as.matrix(rules), to = classes,
                         others = NA, raw = TRUE, filename = intermediate, datatype = "INT1U",
                         NAflag = 255, gdal = c("TILED=YES", "COMPRESS=DEFLATE", "ZLEVEL=1", "NUM_THREADS=2"))
  levels(output) <- legend[c("id", "class")]
  terra::coltab(output) <- data.frame(value = legend$id, colour = legend$colour)
  terra::writeRaster(output, filename, overwrite = TRUE, filetype = "COG",
                     datatype = "INT1U", NAflag = 255,
                     gdal = c("COMPRESS=DEFLATE", "OVERVIEW_RESAMPLING=NEAREST", "NUM_THREADS=2"))
}

audit_water_map <- function(base, source_mask, domain, result, source, domain_cells, old_area, legend) {
  stopifnot(terra::compareGeom(base, source_mask, domain, result))
  rasters <- list(base, source_mask, domain, result)
  for (x in rasters) terra::readStart(x)
  on.exit(for (x in rasters) terra::readStop(x))
  counts <- numeric(nrow(legend))
  transfers <- numeric(nrow(old_area))
  dropped <- numeric(nrow(old_area))
  added <- added_water <- 0
  n_candidates <- n_protected <- n_outside <- 0
  for (row in seq.int(1L, nrow(base), by = 256L)) {
    n <- min(256L, nrow(base) - row + 1L)
    before <- terra::readValues(base, row = row, nrows = n)
    observed <- terra::readValues(result, row = row, nrows = n)
    water <- terra::readValues(source_mask, row = row, nrows = n)
    inside <- !is.na(terra::readValues(domain, row = row, nrows = n))
    dropped <- dropped + tabulate(before[!inside], nbins = nrow(old_area))
    missing <- inside & is.na(before)
    added <- added + sum(missing)
    selected <- which(!is.na(water))
    stopifnot(all(water[selected] == 14L))
    previous <- before[selected]
    protect <- inside[selected] & previous %in% 1:8
    moved <- inside[selected] & !protect
    transfers <- transfers + tabulate(previous[moved], nbins = nrow(old_area))
    added_water <- added_water + sum(is.na(previous[moved]))
    n_candidates <- n_candidates + length(selected)
    n_protected <- n_protected + sum(protect)
    n_outside <- n_outside + sum(!inside[selected])
    before[!inside] <- NA
    before[missing] <- 12L
    before[selected[moved]] <- 14L
    if (!identical(before, observed) &&
        (!identical(is.na(before), is.na(observed)) || any(before != observed, na.rm = TRUE))) {
      stop("Inland water validation failed at raster row ", row)
    }
    counts <- counts + tabulate(observed, nbins = nrow(legend))
  }
  added_other <- added - added_water
  expected <- old_area$cells - dropped - transfers
  expected[12] <- expected[12] + added_other
  new_water <- sum(transfers) + added_water
  stopifnot(n_candidates == sum(source$cells), all(counts == c(expected, new_water)),
            sum(counts) == domain_cells, n_candidates == new_water + n_protected + n_outside)
  cell_m2 <- prod(terra::res(base))
  list(
    areas = cbind(legend, cells = counts, hectares = counts * cell_m2 / 1e4,
                  square_kilometres = counts * cell_m2 / 1e6, percent = 100 * counts / sum(counts)),
    transitions = data.frame(from_class = c(old_area$class, "Outside_or_missing"),
                             cells_to_water = c(transfers, added_water),
                             hectares_to_water = c(transfers, added_water) * cell_m2 / 1e4),
    validation = data.frame(national_cells = sum(counts), missing_cells_inside_domain = 0,
                            populated_cells_outside_domain = 0, wrong_priority_cells = 0,
                            invalid_class_cells = 0, native_geometry_and_crs = TRUE),
    source = data.frame(water_candidates = n_candidates, retained_nature = n_protected,
                        candidates_outside_domain = n_outside, inland_water_cells = new_water),
    coverage = data.frame(previous_domain_cells = sum(old_area$cells), reference_domain_cells = domain_cells,
                          previous_cells_outside_reference = sum(dropped), added_other_cells = added_other,
                          added_water_cells = added_water)
  )
}

build_inland_water <- function(edition, provisional = FALSE, output_root = water_output_root) {
  invisible(version_info(edition))
  name <- paste0("Basemap", edition)
  subdir <- if (provisional) file.path("Provisional", name) else name
  basename_map <- paste0("Landuse_Denmark_", name, ".tif")
  base_dir <- file.path(solar_output_root, subdir)
  base_path <- file.path(base_dir, basename_map)
  if (!file.exists(base_path)) stop("Complete build_solar_landuse('", edition, "') first.")
  meta <- jsonlite::read_json(file.path(base_dir, "Metadata.json"))
  input <- find_basemap(edition)
  hashes <- tools::md5sum(c(base_path, input$tif, input$vat))
  stopifnot(!anyNA(hashes), identical(meta$raster_md5, unname(hashes[1])), identical(meta$version, solar_version))
  base <- terra::rast(base_path)
  detailed <- terra::rast(input$tif)
  stopifnot(terra::compareGeom(base, detailed))
  source <- water_source_table(read_vat(input$vat), edition)
  reference <- prepare_national_domain()
  old_area <- read.csv(file.path(base_dir, "AreaStatistics.csv"))
  stopifnot(identical(old_area$id, 1:13))
  legend <- rbind(old_area[c("id", "class", "role", "colour")],
                  data.frame(id = 14L, class = "InlandWater", role = "non_nature", colour = "#176DCE"))
  key <- digest::digest(list(water_version, hashes, source, reference$key, old_area, legend,
                             tools::md5sum("scripts/build_inland_water.R"), terra::gdal()))
  out <- file.path(output_root, subdir)
  if (dir.exists(out)) {
    metadata_file <- file.path(out, "Metadata.json")
    if (file.exists(metadata_file)) {
      existing <- jsonlite::read_json(metadata_file)
      if (identical(existing$inland_water$key, key) &&
          identical(existing$raster_md5, unname(tools::md5sum(file.path(out, basename_map))))) {
        message("Reused verified inland water build in ", out)
        return(invisible(out))
      }
    }
    stop("A different build already exists at ", out, ". Choose another output_root.")
  }

  work <- file.path("Intermediates", "InlandWater", subdir, key)
  dir.create(work, recursive = TRUE, showWarnings = FALSE)
  previous_options <- terra::terraOptions(print = FALSE)[c("memmax", "memfrac", "tempdir")]
  on.exit(do.call(terra::terraOptions, previous_options))
  terra::terraOptions(memmax = 0.6, memfrac = 0.12, tempdir = normalizePath(work))
  mask <- prepare_water_mask(edition, input, hashes[-1], source)
  domain <- align_national_domain(reference, base)
  stopifnot(terra::compareGeom(base, mask, domain))

  tif <- file.path(work, "map.tif")
  marker <- file.path(work, "map_complete")
  if (!file.exists(marker)) {
    message(name, " writing the inland water classification")
    write_water_map(base, mask, domain, legend, tif)
    writeLines(key, marker)
  }
  result <- terra::rast(tif)
  classes <- terra::cats(result)[[1]]
  stopifnot(identical(as.integer(classes[[1]]), legend$id), identical(classes[[2]], legend$class),
            terra::has.colors(result),
            any(grepl("LAYOUT=COG", terra::describe(tif), fixed = TRUE)))

  audit_file <- file.path(work, "audit.rds")
  if (!file.exists(audit_file)) {
    message(name, " validating the delivered map cell by cell")
    audit <- audit_water_map(base, mask, domain, result, source, reference$cells, old_area, legend)
    tmp <- tempfile(tmpdir = work)
    saveRDS(audit, tmp)
    if (!file.rename(tmp, audit_file)) stop("Could not save the inland water audit.")
  } else audit <- readRDS(audit_file)

  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  staged <- tempfile("inland-water-", tmpdir = dirname(out))
  dir.create(staged)
  on.exit(unlink(staged, recursive = TRUE), add = TRUE)
  stopifnot(file.copy(tif, file.path(staged, basename_map)),
            file.copy(paste0(tif, ".aux.xml"), file.path(staged, paste0(basename_map, ".aux.xml"))))
  carried <- c("Basemap_crosswalk_used.csv", "MarkblokkeTypes.csv", "SolarTransitions.csv")
  stopifnot(all(file.copy(file.path(base_dir, carried), staged)),
            file.copy(file.path(base_dir, "SourceAudit.csv"), file.path(staged, "SolarSourceAudit.csv")))
  writeLines(capture.output(sessionInfo()), file.path(staged, "sessionInfo.txt"))
  readr::write_csv(legend, file.path(staged, sub("\\.tif$", "_legend.csv", basename_map)))
  readr::write_csv(audit$areas, file.path(staged, "AreaStatistics.csv"))
  readr::write_csv(audit$validation, file.path(staged, "Validation.csv"))
  readr::write_csv(audit$source, file.path(staged, "SourceAudit.csv"))
  readr::write_csv(audit$transitions, file.path(staged, "WaterTransitions.csv"))
  readr::write_csv(source, file.path(staged, "WaterSourceCategories.csv"))
  readr::write_csv(audit$coverage, file.path(staged, "CoverageChanges.csv"))
  all_hashes <- c(hashes, reference$hashes)
  inputs <- rbind(read.csv(file.path(base_dir, "input_provenance.csv")),
                  data.frame(source = names(all_hashes), md5 = unname(all_hashes)))
  readr::write_csv(unique(inputs), file.path(staged, "input_provenance.csv"))

  meta$version <- water_version
  meta$raster_md5 <- unname(tools::md5sum(tif))
  stopifnot(identical(meta$raster_md5, unname(tools::md5sum(file.path(staged, basename_map)))))
  meta$validation <- audit$validation
  meta$national_domain <- list(reference = "Basemap05 land and inland water, including unclassified terrestrial land",
                               reference_year = 2024L, cells = reference$cells,
                               fallback_class = "Other", excluded_codes = c(110101L, 110301L, 112501L, 112601L))
  meta$inland_water <- list(id = 14L, class = "InlandWater", aggregate_codes = sort(unique(source$code)),
                            hierarchy = "Nature > InlandWater > SolarPanels > Agriculture > Urban > ProductionForest > Other",
                            inherited_version = solar_version, key = key)
  jsonlite::write_json(meta, file.path(staged, "Metadata.json"), auto_unbox = TRUE, pretty = TRUE, digits = NA)
  if (!file.rename(staged, out)) stop("Could not install the verified water build in ", out)
  message("Verified inland water in ", out)
  invisible(out)
}
