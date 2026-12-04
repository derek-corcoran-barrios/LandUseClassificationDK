packages <- c("terra", "sf", "foreign", "dplyr", "readr", "tibble", "knitr", "digest", "rmarkdown", "jsonlite")
missing <- setdiff(packages, rownames(installed.packages()))
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
print(vapply(packages, function(p) as.character(packageVersion(p)), character(1)))
