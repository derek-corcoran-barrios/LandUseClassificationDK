install_landuse_packages <- function() {
  packages <- c("terra", "sf", "foreign", "dplyr", "readr", "tibble", "knitr", "digest",
                "rmarkdown", "jsonlite", "curl", "zip")
  missing <- setdiff(packages, rownames(installed.packages()))
  if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
  still_missing <- setdiff(packages, rownames(installed.packages()))
  if (length(still_missing)) stop("Package installation did not finish: ", paste(still_missing, collapse = ", "))
  message("The LandUseClassificationDK packages are ready.")
  invisible(vapply(packages, function(p) as.character(packageVersion(p)), character(1)))
}

if (sys.nframe() == 0L) print(install_landuse_packages())
