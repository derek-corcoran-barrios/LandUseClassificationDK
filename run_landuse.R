# Open LandUseClassificationDK.Rproj in RStudio, then click Source in this file.
# This loads the functions. Run the steps in the README from the RStudio Console.
local({
  if (!file.exists("LandUseClassificationDK.Rproj")) {
    stop("Open LandUseClassificationDK.Rproj in RStudio, then run source('run_landuse.R') from the project Console.",
         call. = FALSE)
  }

  workflow <- environment()
  for (script in c("install_packages.R", "download_inputs.R", "prepare_crosswalk.R", "build.R",
                   "compare.R", "figures.R", "stage_release.R")) {
    source(file.path("scripts", script), local = workflow)
  }

  compare_landuse_series <- function() {
    dirs <- file.path("FinalLayers", c("Basemap03", "Basemap04", "Basemap05"))
    provisional <- file.path("FinalLayers", "Provisional", c("Basemap04", "Basemap05"))
    ready <- file.exists(file.path(dirs[2:3], "Metadata.json"))
    dirs[2:3] <- ifelse(ready, dirs[2:3], provisional)
    rasters <- file.path(dirs, paste0("Landuse_Denmark_Basemap", c("03", "04", "05"), ".tif"))
    if (!all(file.exists(rasters)) || !all(file.exists(file.path(dirs, "Metadata.json")))) {
      stop("Finish the three national builds before creating the comparison tables and figures.", call. = FALSE)
    }
    out <- file.path("FinalLayers", "Comparisons")
    legacy <- file.path("FinalLayers", "Legacy", "Landuse_Denmark_Basemap03_legacy.tif")
    if (file.exists(legacy) && file.exists(file.path(dirname(legacy), "Metadata.json"))) {
      compare_landuse(legacy, rasters[1], file.path(out, "LegacyVsMatched2018"), grid = rasters[1])
    }
    compare_landuse(rasters[1], rasters[2], file.path(out, "2018-2021"), grid = rasters[1])
    compare_landuse(rasters[2], rasters[3], file.path(out, "2021-2024"), grid = rasters[1])
    compare_landuse(rasters[1], rasters[3], file.path(out, "2018-2024"), grid = rasters[1])
    make_landuse_figures(out, dirs)
    message("Comparison tables and figures saved in ", out)
    invisible(out)
  }

  public <- c("install_landuse_packages", "download_landuse_inputs", "prepare_landuse_crosswalks",
              "build_landuse", "compare_landuse_series", "stage_landuse_release")
  list2env(mget(public, envir = workflow, inherits = FALSE), envir = parent.env(workflow))
  message("LandUseClassificationDK is ready. Start with install_landuse_packages().")
})
