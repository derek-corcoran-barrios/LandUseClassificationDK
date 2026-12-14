# Assemble a local draft payload using an explicit list of deliverables.
stage_landuse_release <- function(out = file.path("FinalLayers", paste0("ReleaseDraft-v", water_version))) {
  root <- water_output_root
  if (file.exists(out)) stop("Choose a new directory for the release draft")
  map_dirs <- c("Legacy", "Basemap03", "Basemap04", "Basemap05")
  for (i in 3:4) {
    if (!file.exists(file.path(root, map_dirs[i], "Metadata.json"))) {
      map_dirs[i] <- file.path("Provisional", map_dirs[i])
    }
  }
  map_sources <- c(file.path("FinalLayers", map_dirs[1]), file.path(root, map_dirs[-1]))
  meta_files <- file.path(map_sources, "Metadata.json")
  if (!all(file.exists(meta_files))) stop("Complete the national builds before staging the release draft")
  metadata <- lapply(meta_files, jsonlite::read_json)
  if (any(vapply(metadata, function(x) isTRUE(x$sample), logical(1)))) stop("Sample outputs are outside the release draft")
  if (!all(vapply(metadata[-1], function(x) identical(x$version, water_version), logical(1)))) {
    stop("Each map must come from the current inland water edition.")
  }
  comparison_sources <- file.path(root, "Comparisons")
  tables <- file.path(comparison_sources, c("2018-2021", "2021-2024", "2018-2024"), "TransitionCounts.csv")
  if (!all(file.exists(tables)) || !file.exists(file.path(comparison_sources, "NationalSummary.csv"))) {
    stop("Create the current comparisons before staging the release draft.")
  }
  stopifnot(dir.create(out, recursive = TRUE))
  copy_to <- function(files, dir) {
    if (!length(files) || !all(file.exists(files))) stop("Missing files for ", dir)
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
    if (!all(file.copy(files, dir))) stop("Could not stage files in ", dir)
  }
  for (i in seq_along(map_sources)) {
    files <- list.files(map_sources[i], pattern = paste0(
      "^(Landuse_Denmark.*(\\.tif(\\.aux\\.xml)?|_legend\\.csv)|",
      "AreaStatistics\\.csv|Validation\\.csv|SourceAudit\\.csv|SolarTransitions\\.csv|Metadata\\.json|",
      "WaterTransitions\\.csv|WaterSourceCategories\\.csv|CoverageChanges\\.csv|SolarSourceAudit\\.csv|",
      "MarkblokkeTypes\\.csv|input_provenance\\.csv|sessionInfo\\.txt)$"), full.names = TRUE)
    if (length(files) < 9L) stop("Incomplete map payload: ", map_sources[i])
    copy_to(files, file.path(out, "Maps", map_dirs[i]))
  }
  comparison_outputs <- list.files(comparison_sources, pattern = "\\.(csv|tif|pdf|png|json)$",
                                    full.names = TRUE, recursive = TRUE)
  for (f in comparison_outputs) {
    relative <- substring(f, nchar(comparison_sources) + 2L)
    copy_to(f, file.path(out, "Comparisons", dirname(relative)))
  }
  copy_to(c("README.md", "README.Rmd", "CITATION.cff", "LICENSE", "LICENSE.md", "build_landuse.Rmd",
            "run_landuse.R", "LandUseClassificationDK.Rproj"), out)
  copy_to("Datasets/README.md", file.path(out, "Datasets"))
  copy_to(list.files("scripts", pattern = "\\.R$", full.names = TRUE), file.path(out, "scripts"))
  copy_to(list.files("docs", pattern = "\\.(md|csv|json|txt)$", full.names = TRUE), file.path(out, "docs"))
  figure_files <- list.files("docs/figures", pattern = "\\.png$", full.names = TRUE)
  if (length(figure_files)) copy_to(figure_files, file.path(out, "docs", "figures"))
  review_files <- list.files("Crosswalks", pattern = "(README\\.md|documented_code_aliases|_exclusion_differences|_expert_focus|_match_summary|_aggregate_roles|_approved)", full.names = TRUE)
  copy_to(review_files, file.path(out, "Crosswalks"))
  writeLines(c("# Internal release draft", "", "This payload contains validated national rasters and the accompanying provenance.",
               "Maps under Provisional require expert review. The license approvals in docs/release_checklist.md apply to the entire payload.",
               "Access to the original expert and supplementary source files is required to regenerate the rasters."),
             file.path(out, "RELEASE_STATUS.md"))
  files <- list.files(out, full.names = TRUE, recursive = TRUE)
  checksums <- vapply(files, function(path) digest::digest(file = path, algo = "sha256"), character(1))
  write.csv(data.frame(file = substring(files, nchar(out) + 2L), bytes = file.size(files), sha256 = unname(checksums)),
            file.path(out, "Manifest.csv"), row.names = FALSE)
  message("Staged ", length(files), " files in ", out)
  invisible(out)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  if (length(args) != 1L) stop("Usage: Rscript scripts/stage_release.R new_output_directory")
  source("scripts/build_inland_water.R")
  stage_landuse_release(args[1])
}
