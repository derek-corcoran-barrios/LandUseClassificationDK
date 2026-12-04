source("scripts/config.R", local = TRUE)
source("scripts/classification_tables.R", local = TRUE)
source("scripts/raster_processing.R", local = TRUE)

build_landuse <- function(edition, mode = "matched", subclasses = "Datasets/Subclasses.tif",
                          sample = FALSE, provisional = FALSE, prepare_only = FALSE, replace = FALSE) {
  v <- edition
  provisional <- provisional || (sample && v != "03")
  info <- version_info(v)
  files <- find_basemap(v)
  if (mode == "legacy" && v != "03") stop("The legacy reference is Basemap03")
  mark <- switch(mode, legacy = "Datasets/Rast_markblokkort_Croped.tif", matched = find_mark(info$year), mode)
  mark_year <- switch(mode, legacy = 2021L, matched = info$year, as.integer(Sys.getenv("MARK_REFERENCE_YEAR", NA)))
  if (!file.exists(subclasses)) stop("Add the supplementary forest raster at ", subclasses)
  if (!file.exists(mark)) stop("Agriculture input is missing: ", mark)
  if (!rmarkdown::pandoc_available()) {
    stop("Pandoc is required to build the report. Run this step in RStudio, which bundles Pandoc.")
  }
  if (tolower(tools::file_ext(mark)) %in% c("shp", "gpkg")) print(mark_inventory(mark, "MB_TYPE"))
  lookup <- expert_full
  if (v != "03") {
    lookup <- file.path("Crosswalks", paste0("Basemap", v, if (provisional) "_review.csv" else "_approved.csv"))
    if (!file.exists(lookup)) stop("Crosswalk missing: ", lookup)
    x <- read.csv(lookup, check.names = FALSE)
    vat <- read_vat(files$vat)
    ix <- match(vat$Value, x$Value1)
    if (anyDuplicated(x$Value1) || anyNA(ix) || nrow(x) != nrow(vat) ||
        !all(x$C_01[ix] == vat$C_01) ||
        !all(x$aggregate_code[ix] == vat_aggregate(vat, v)$aggregate_code)) stop("Crosswalk does not match VAT")
    valid <- c(nature_classes, "Exclude")
    if (provisional) valid <- c(valid, NA, "")
    if (!all(x$SN_ModelClass %in% valid)) stop("Unexpected ecological labels in the crosswalk")
    if (!provisional) {
      draft_path <- file.path("Crosswalks", paste0("Basemap", v, "_review.csv"))
      draft <- read.csv(draft_path, check.names = FALSE)
      j <- match(x$Value1, draft$Value1)
      if (nrow(draft) != nrow(vat) || anyNA(j) || anyDuplicated(draft$Value1) ||
          !all(x$C_01 == draft$C_01[j]) || !all(x$aggregate_code == draft$aggregate_code[j])) {
        stop("Regenerate the current VAT review table before approving the crosswalk")
      }
      automatic <- draft$expert_review_required[j] %in% FALSE &
        x$SN_ModelClass == draft$proposed_SN_ModelClass[j]
      decisions <- x$reviewed %in% TRUE & !is.na(x$review_notes) & nzchar(trimws(x$review_notes))
      if (!all(automatic | decisions)) stop("Record an expert decision for each uncertain or modified row")
    }
  }
  status <- if (mode == "legacy") "legacy" else if (provisional) "provisional" else if (mode == "matched") "harmonised" else "custom_overlay"
  label <- if (mode == "legacy") "Legacy" else paste0("Basemap", v)
  subdir <- if (sample) file.path("Samples", label) else if (provisional) file.path("Provisional", label) else if (status == "custom_overlay") file.path("Custom", label) else label
  out <- file.path("FinalLayers", subdir)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  p <- list(basemap_version = v, basemap_file = files$tif, basemap_vat_file = files$vat,
            basemap_reclass_file = lookup, subclasses_file = subclasses, markblokkort_file = mark,
            output_dir = out, intermediate_dir = file.path("Intermediates", subdir),
            input_fingerprint = "md5", classification_status = status, mark_reference_year = mark_year,
            sample_cells = if (sample) 512L else 0L, prepare_only = prepare_only,
            overwrite = replace)
  message("Starting Basemap", v, ". Follow progress in ", file.path(p$intermediate_dir, "stages.log"), ".")
  rmarkdown::render("build_landuse.Rmd", params = p, output_file = paste0(if (prepare_only) "Prepare_Basemap" else "Build_Basemap", v, ".html"),
                    output_dir = normalizePath(out), envir = new.env(parent = globalenv()), quiet = TRUE)
  message("Basemap", v, " ", if (prepare_only) "inputs prepared in " else "build finished in ", out)
  invisible(out)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  flags <- args[startsWith(args, "--")]
  positions <- args[!startsWith(args, "--")]
  if (length(positions) < 2L || length(positions) > 3L ||
      !all(flags %in% c("--sample", "--provisional", "--prepare"))) {
    stop("Usage: Rscript scripts/build.R 03|04|05 legacy|matched|Markblokke_path [Subclasses_path] [--sample] [--provisional] [--prepare]")
  }
  build_landuse(positions[1], mode = positions[2],
                subclasses = if (length(positions) == 3L) positions[3] else "Datasets/Subclasses.tif",
                sample = "--sample" %in% flags, provisional = "--provisional" %in% flags,
                prepare_only = "--prepare" %in% flags,
                replace = identical(Sys.getenv("LANDUSE_REPLACE_OUTPUT"), "true"))
}
