pkgs <- c("terra", "foreign", "dplyr", "readr", "stringr", "tibble", "knitr", "digest", "rmarkdown")
missing <- setdiff(pkgs, rownames(installed.packages()))
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
