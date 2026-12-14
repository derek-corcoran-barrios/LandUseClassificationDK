# Open LandUseClassificationDK.Rproj in RStudio, then click Source in this file.
# This loads the functions. Run the steps in the README from the RStudio Console.
local({
  if (!file.exists("LandUseClassificationDK.Rproj")) {
    stop("Open LandUseClassificationDK.Rproj in RStudio, then run source('run_landuse.R') from the project Console.",
         call. = FALSE)
  }

  workflow <- environment()
  for (script in c("install_packages.R", "download_inputs.R", "prepare_crosswalk.R", "build.R",
                   "build_solar.R", "compare.R", "figures.R", "stage_release.R")) {
    source(file.path("scripts", script), local = workflow)
  }

  summarise_solar_transitions <- function(out) {
    periods <- c("2018-2021", "2021-2024", "2018-2024")
    changes <- lapply(periods, function(period) {
      transition <- read.csv(file.path(out, period, "TransitionHectares.csv"), check.names = FALSE)
      outside <- "Outside_or_missing"
      previous_solar <- transition[transition$from_class == "SolarPanels", ]
      non_solar <- setdiff(names(transition), c("from_class", outside, "SolarPanels"))
      gained <- sum(transition$SolarPanels[transition$from_class %in% non_solar])
      lost <- sum(previous_solar[non_solar])
      data.frame(period = period, remained_solar_ha = previous_solar$SolarPanels,
                 became_solar_on_common_domain_ha = gained, ceased_to_be_solar_on_common_domain_ha = lost,
                 net_solar_change_on_common_domain_ha = gained - lost,
                 solar_in_new_coverage_ha = transition$SolarPanels[transition$from_class == outside],
                 solar_in_lost_coverage_ha = previous_solar[[outside]])
    })
    write.csv(do.call(rbind, changes), file.path(out, "SolarTemporalChanges.csv"), row.names = FALSE)
  }

  compare_landuse_series <- function(solar = FALSE) {
    root <- if (solar) solar_output_root else "FinalLayers"
    dirs <- file.path(root, c("Basemap03", "Basemap04", "Basemap05"))
    provisional <- file.path(root, "Provisional", c("Basemap04", "Basemap05"))
    ready <- file.exists(file.path(dirs[2:3], "Metadata.json"))
    dirs[2:3] <- ifelse(ready, dirs[2:3], provisional)
    rasters <- file.path(dirs, paste0("Landuse_Denmark_Basemap", c("03", "04", "05"), ".tif"))
    if (!all(file.exists(rasters)) || !all(file.exists(file.path(dirs, "Metadata.json")))) {
      stop("Finish the three national builds before creating the comparison tables and figures.", call. = FALSE)
    }
    out <- file.path(root, "Comparisons")
    legacy <- file.path("FinalLayers", "Legacy", "Landuse_Denmark_Basemap03_legacy.tif")
    if (!solar && file.exists(legacy) && file.exists(file.path(dirname(legacy), "Metadata.json"))) {
      compare_landuse(legacy, rasters[1], file.path(out, "LegacyVsMatched2018"), grid = rasters[1])
    }
    compare_landuse(rasters[1], rasters[2], file.path(out, "2018-2021"), grid = rasters[1])
    compare_landuse(rasters[2], rasters[3], file.path(out, "2021-2024"), grid = rasters[1])
    compare_landuse(rasters[1], rasters[3], file.path(out, "2018-2024"), grid = rasters[1])
    if (solar) summarise_solar_transitions(out)
    make_landuse_figures(out, dirs)
    message("Comparison tables and figures saved in ", out)
    invisible(out)
  }

  public <- c("install_landuse_packages", "download_landuse_inputs", "prepare_landuse_crosswalks",
              "build_landuse", "build_solar_landuse", "compare_landuse_series", "stage_landuse_release")
  list2env(mget(public, envir = workflow, inherits = FALSE), envir = parent.env(workflow))
  message("LandUseClassificationDK is ready. Start with install_landuse_packages().")
})
