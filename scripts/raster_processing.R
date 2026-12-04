mark_type_dictionary <- c(OMD = "Rotational land", PGR = "Permanent grassland",
                          ING = "No basic payment recorded", PAF = "Permanent crops",
                          MIX = "Mixed block", VKS = "Greenhouses",
                          INT_AGG = "Historical composite", LDP = "Forestry commitment",
                          SOL = "Solar installations")
mark_types_included <- c("OMD", "PGR", "ING", "PAF", "MIX", "VKS", "INT_AGG")

mark_inventory <- function(path, field) {
  dbf <- list.files(dirname(path), full.names = TRUE)
  dbf <- dbf[tolower(dbf) == tolower(sub("\\.shp$", ".dbf", path, ignore.case = TRUE))]
  if (length(dbf) == 1L && grepl("\\.shp$", path, ignore.case = TRUE)) {
    records <- foreign::read.dbf(dbf, as.is = TRUE)
  } else {
    records <- sf::st_read(path, query = sprintf('SELECT "%s" FROM "%s"', field,
                                               sf::st_layers(path)$name[1]), quiet = TRUE)
  }
  if (!field %in% names(records)) stop("Markblokke field missing: ", field)
  types <- trimws(as.character(records[[field]]))
  unknown <- setdiff(unique(types), names(mark_type_dictionary))
  if (anyNA(types) || length(unknown)) stop("Unreviewed Markblokke code(s): ", paste(unknown, collapse = ", "))
  counts <- as.data.frame(table(types), stringsAsFactors = FALSE)
  counts$meaning <- unname(mark_type_dictionary[counts$types])
  counts$agriculture <- counts$types %in% mark_types_included
  if ("GEOMETRISK" %in% names(records)) {
    counts$reported_polygon_area_ha <- as.numeric(tapply(records$GEOMETRISK, types, sum)[counts$types])
  }
  counts
}

rasterize_mark <- function(path, template, field) {
  stopifnot(grepl("^[A-Za-z0-9_]+$", field))
  target <- tempfile(tmpdir = terra::terraOptions(print = FALSE)$tempdir, fileext = ".tif")
  terra::init(terra::rast(template), 0, filename = target,
              wopt = list(datatype = "INT1U", NAflag = 255,
                          gdal = c("TILED=YES", "COMPRESS=DEFLATE")))
  sql <- sprintf('"%s" IN (%s)', field, paste(shQuote(mark_types_included, type = "sh"), collapse = ","))
  ok <- sf::gdal_utils("rasterize", source = path, destination = target,
                       options = c("-burn", "1", "-where", sql))
  if (!isTRUE(ok)) stop("GDAL Markblokke rasterization failed")
  mask <- terra::rast(target)
  stopifnot(terra::compareGeom(mask, template))
  mask
}

# Validate the output independently by rebuilding each cell's expected class
# from the detailed raster, the two aligned overlays and the lookup table.
validate_landuse <- function(output, base, agriculture, subclasses, vat, legend,
                             background_code = integer(), verify_vat_counts = TRUE) {
  stopifnot(terra::compareGeom(output, base, agriculture, subclasses))
  v <- vat$Value
  stopifnot(all(v == as.integer(v)), min(v) >= 0, max(v) < 1e6)
  index <- seq_len(max(v) + 1L)
  index[] <- NA_integer_
  index[v + 1L] <- seq_along(v)
  category <- match(vat$SN_ModelClass, nature_classes)
  # Positive roles identify the national domain. Codes 10 and 11 also
  # identify the fallback class for urban and residual forest cells.
  roles <- match(vat$aggregate_role, c("Other_or_overlay", "Inland_freshwater",
                                      "Urban_candidate", "ProductionForest_candidate", "Outside_domain"))
  fallback <- c(12L, 12L, 10L, 11L, 0L)[roles]
  forest_id <- terra::cats(subclasses)[[1]]
  forest_id <- forest_id[[1]][forest_id[[2]] == "Skovnatur"]
  stopifnot(length(forest_id) == 1L)
  paths <- list(output, base, agriculture, subclasses)
  for (x in paths) terra::readStart(x)
  on.exit(for (x in paths) terra::readStop(x))
  counts <- numeric(nrow(legend))
  n_domain <- n_missing <- n_outside <- n_wrong <- n_invalid <- n_background <- 0
  n_agri <- n_skovnatur <- n_nature_over_agri <- n_agri_over_urban <- n_agri_over_forest <- 0
  for (row in seq.int(1L, nrow(base), by = 64L)) {
    n <- min(64L, nrow(base) - row + 1L)
    observed <- terra::readValues(output, row = row, nrows = n)
    value <- terra::readValues(base, row = row, nrows = n)
    vat_row <- index[value + 1L]
    if (length(vat_row) != length(value)) stop("Unexpected negative detailed raster value")
    unknown <- value[!is.na(value) & is.na(vat_row)]
    if (!all(unknown %in% background_code)) {
      stop("Detailed raster contains values absent from the source VAT: ",
           paste(head(unique(unknown[!unknown %in% background_code])), collapse = ", "))
    }
    n_background <- n_background + length(unknown)
    role <- fallback[vat_row]
    valid <- which(role > 0L)
    present <- !is.na(observed[valid])
    n_domain <- n_domain + length(valid)
    n_missing <- n_missing + sum(!present)
    n_outside <- n_outside + sum(!is.na(observed)) - sum(present)
    if (!length(valid)) next
    observed <- observed[valid]
    agri <- terra::readValues(agriculture, row = row, nrows = n)[valid] %in% 1L
    skovnatur <- terra::readValues(subclasses, row = row, nrows = n)[valid] %in% forest_id
    ecological <- category[vat_row[valid]]
    natural <- !is.na(ecological) & (ecological >= 5L | skovnatur)
    initial <- role[valid]
    expected <- initial
    expected[agri] <- 9L
    expected[natural] <- ecological[natural]
    counts <- counts + tabulate(observed, nbins = nrow(legend))
    n_wrong <- n_wrong + sum(observed != expected, na.rm = TRUE)
    n_invalid <- n_invalid + sum(!is.na(observed) & !observed %in% legend$id)
    n_agri <- n_agri + sum(agri)
    n_skovnatur <- n_skovnatur + sum(skovnatur)
    n_nature_over_agri <- n_nature_over_agri + sum(natural & agri)
    n_agri_over_urban <- n_agri_over_urban + sum(!natural & agri & initial == 10L)
    n_agri_over_forest <- n_agri_over_forest + sum(!natural & agri & initial == 11L)
  }
  stopifnot(n_domain > 0, n_domain == sum(counts), n_missing == 0, n_outside == 0,
            n_wrong == 0, n_invalid == 0)
  expected_domain <- sum(vat$Count[vat$aggregate_role != "Outside_domain"])
  if (verify_vat_counts && n_domain != expected_domain) {
    stop("Classified area differs from source VAT: expected ", expected_domain, " cells, found ", n_domain)
  }
  if (verify_vat_counts && length(background_code) && n_background != terra::ncell(base) - sum(vat$Count)) {
    stop("Basemap background count differs from the raster grid minus the VAT footprint")
  }
  cell_m2 <- prod(terra::res(base))
  list(validation = data.frame(national_cells = n_domain, missing_cells_inside_domain = n_missing,
                               populated_cells_outside_domain = n_outside, wrong_priority_cells = n_wrong,
                               invalid_class_cells = n_invalid, native_geometry_and_crs = TRUE,
                               source_background_cells_without_vat_row = n_background),
       source = data.frame(agricultural_mask_cells_in_domain = n_agri,
                           skovnatur_cells_in_domain = n_skovnatur,
                           nature_over_agriculture_cells = n_nature_over_agri,
                           agriculture_over_urban_cells = n_agri_over_urban,
                           agriculture_over_production_forest_cells = n_agri_over_forest),
       areas = cbind(legend, cells = counts, hectares = counts * cell_m2 / 1e4,
                     square_kilometres = counts * cell_m2 / 1e6, percent = 100 * counts / n_domain))
}

# One byte stores the lower-priority Basemap class and the ecological candidate.
# The lower nibble holds IDs 10–12; the upper nibble holds zero or IDs 1–8.
encode_basemap <- function(base, vat) {
  fallback <- rep(12L, nrow(vat))
  fallback[vat$aggregate_role == "ProductionForest_candidate"] <- 11L
  fallback[vat$aggregate_role == "Urban_candidate"] <- 10L
  ecological <- match(vat$SN_ModelClass, nature_classes, nomatch = 0L)
  ecological[is.na(ecological)] <- 0L
  encoded <- fallback + 16L * ecological
  encoded[vat$aggregate_role == "Outside_domain"] <- NA_integer_
  index <- rep(NA_integer_, max(vat$Value) + 1L)
  index[vat$Value + 1L] <- encoded
  target <- tempfile(tmpdir = terra::terraOptions(print = FALSE)$tempdir, fileext = ".tif")
  output <- terra::rast(base)
  terra::readStart(base)
  on.exit(terra::readStop(base))
  blocks <- terra::writeStart(output, target, datatype = "INT1U", NAflag = 255,
                              gdal = c("TILED=YES", "COMPRESS=DEFLATE"), n = 20)
  for (i in seq_len(blocks$n)) {
    values <- terra::readValues(base, row = blocks$row[i], nrows = blocks$nrows[i])
    terra::writeValues(output, index[values + 1L], blocks$row[i], blocks$nrows[i])
  }
  terra::writeStop(output)
}

compose_landuse <- function(encoded, agriculture, subclasses) {
  stopifnot(terra::compareGeom(encoded, agriculture, subclasses))
  forest_id <- terra::cats(subclasses)[[1]]
  forest_id <- forest_id[[1]][forest_id[[2]] == "Skovnatur"]
  stopifnot(length(forest_id) == 1L)
  inputs <- list(encoded, agriculture, subclasses)
  for (x in inputs) terra::readStart(x)
  on.exit(for (x in inputs) terra::readStop(x))
  output <- terra::rast(encoded)
  target <- tempfile(tmpdir = terra::terraOptions(print = FALSE)$tempdir, fileext = ".tif")
  blocks <- terra::writeStart(output, target, datatype = "INT1U", NAflag = 255,
                              gdal = c("TILED=YES", "COMPRESS=DEFLATE"), n = 25)
  for (i in seq_len(blocks$n)) {
    row <- blocks$row[i]
    n <- blocks$nrows[i]
    source <- terra::readValues(encoded, row = row, nrows = n)
    valid <- which(!is.na(source))
    out <- rep(NA_integer_, length(source))
    if (length(valid)) {
      code <- as.integer(source[valid])
      fallback <- bitwAnd(code, 15L)
      ecological <- bitwShiftR(code, 4L)
      agri <- terra::readValues(agriculture, row = row, nrows = n)[valid]
      forest <- terra::readValues(subclasses, row = row, nrows = n)[valid]
      eligible <- ecological > 0L & (ecological >= 5L | forest %in% forest_id)
      fallback[agri %in% 1L] <- 9L
      fallback[eligible] <- ecological[eligible]
      out[valid] <- fallback
    }
    terra::writeValues(output, out, blocks$row[i], blocks$nrows[i])
  }
  terra::writeStop(output)
}
