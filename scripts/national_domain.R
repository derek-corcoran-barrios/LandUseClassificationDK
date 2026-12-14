prepare_national_domain <- function() {
  input <- find_basemap("05")
  hashes <- tools::md5sum(c(input$tif, input$vat))
  if (anyNA(hashes)) stop("Could not verify the Basemap05 domain inputs.")
  vat <- read_vat(input$vat)
  aggregate <- vat_aggregate(vat, "05")
  # Include confirmed terrestrial land even when Basemap supplies no detailed use.
  terrestrial <- aggregate$aggregate_role != "Outside_domain" | aggregate$aggregate_code %in% 100000L
  key <- digest::digest(list(hashes, vat$Value[terrestrial], terra::gdal()))
  work <- file.path("Intermediates", "InlandWater", "ReferenceDomain", key)
  dir.create(work, recursive = TRUE, showWarnings = FALSE)
  filename <- file.path(work, "native.tif")
  if (!file.exists(filename)) {
    message("Preparing the Basemap05 land and inland-water footprint")
    previous <- terra::terraOptions(print = FALSE)[c("memmax", "memfrac", "tempdir")]
    on.exit(do.call(terra::terraOptions, previous))
    terra::terraOptions(memmax = 0.7, memfrac = 0.10, tempdir = normalizePath(work))
    staged <- tempfile(tmpdir = work, fileext = ".tif")
    on.exit(unlink(c(staged, paste0(staged, ".aux.xml"))), add = TRUE)
    terra::subst(terra::rast(input$tif), from = vat$Value[terrestrial], to = rep(12L, sum(terrestrial)),
                 others = NA, raw = TRUE, filename = staged, datatype = "INT1U", NAflag = 255,
                 gdal = c("TILED=YES", "COMPRESS=DEFLATE", "NUM_THREADS=2"))
    if (!file.rename(staged, filename)) stop("Could not save the national domain checkpoint.")
  }
  list(raster = terra::rast(filename), cells = sum(vat$Count[terrestrial]), hashes = hashes,
       key = key, work = work)
}

align_national_domain <- function(reference, grid) {
  if (terra::compareGeom(reference$raster, grid, stopOnError = FALSE)) return(reference$raster)
  # Basemap03 and Basemap04 share the older grid.
  older_grid <- terra::rast(find_basemap("03")$tif)
  stopifnot(terra::compareGeom(older_grid, grid))
  older_key <- digest::digest(list(as.vector(terra::ext(older_grid)), dim(older_grid), terra::crs(older_grid)))
  filename <- file.path(reference$work, paste0("older-", older_key, ".tif"))
  if (!file.exists(filename)) {
    message("Aligning the national footprint to the Basemap03 and Basemap04 grid")
    staged <- tempfile(tmpdir = reference$work, fileext = ".tif")
    on.exit(unlink(c(staged, paste0(staged, ".aux.xml"))))
    terra::project(reference$raster, older_grid, method = "near", filename = staged,
                   datatype = "INT1U", NAflag = 255, gdal = c("TILED=YES", "COMPRESS=DEFLATE", "NUM_THREADS=2"))
    if (!file.rename(staged, filename) && !file.exists(filename)) stop("Could not save the aligned national domain.")
  }
  terra::rast(filename)
}
