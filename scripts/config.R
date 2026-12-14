# Run commands from the repository root.
au_basemap <- "https://envs.au.dk/om-instituttet-1/faglige-omraader/samfund-miljoe-og-ressourcer/arealanvendelse-og-gis/basemap"
markblokke_portal <- "https://landbrugsgeodata.fvm.dk/"
versions <- data.frame(
  version = c("03", "04", "05"), year = c(2018L, 2021L, 2024L),
  url = c("https://envs.au.dk/fileadmin/envs/Hjemmeside_2018/Zip_filer/Basemap03_public_geotiff.zip",
          "https://envs.au.dk/fileadmin/envs/Hjemmeside_2018/Zip_filer/Basemap04_public_geotiff.zip",
          "https://zenodo.org/records/22197260/files/basemap_05_public_geotif.zip?download=1"),
  source = c(au_basemap, au_basemap, "https://zenodo.org/records/22197260"),
  publication = c("2020-04-01 (announced dataset availability)",
                  "2022-09 (technical report; exact archive publication date unverified)",
                  "2026-08-31 (Zenodo v2)"),
  citation = c("Levin (2019), Basemap03, DCE Technical Report 159",
               "Levin (2022), Basemap04, DCE Technical Report 252",
               "Levin (2025), Basemap05, DCE Technical Report 363; doi:10.5281/zenodo.22197260 (v2)"),
  rights = c("Public download; cite Levin (2019); redistribution terms unconfirmed",
             "Public download; cite Levin (2022); redistribution terms unconfirmed",
             "CC BY 4.0; cite Levin (2025) and the Zenodo release"),
  solar_member = c("basemap03_2018/sub_energy_2018.tif",
                   "Basemap04_2021/sub_solar_energy_2021.tif", NA_character_),
  md5 = c("0469fed77cd2a7139a0b8b0c907b819d", "fb702eea55e3d46ae3f6e89478f844d2",
          "f97399ed1c31a831121ef3948a5a9368")
)
version_info <- function(v) {
  if (length(v) != 1L || !v %in% versions$version) stop("Use 03, 04 or 05")
  versions[versions$version == v, , drop = FALSE]
}
mark_info <- function(y) {
  if (length(y) != 1L || !y %in% versions$year) stop("Use Markblokke 2018, 2021 or 2024")
  hashes <- c(`2018` = "e6cec4b0ab109175c47c84710d0e7dec",
              `2021` = "21a535d233a7b2f111f53dfdad03125e", `2024` = "e60e4d9217102eb31537f62cd21a18dc")
  list(version = as.character(y), year = as.integer(y), source = markblokke_portal,
       url = paste0(markblokke_portal, "Download/Markblokke/Markblokke_", y, ".zip"),
       publication = "Exact publication and freeze dates unverified",
       citation = paste("Landbrugsstyrelsen / SGAV, Markblokke", y),
       rights = "Official public download; redistribution and derivative terms unconfirmed",
       md5 = unname(hashes[as.character(y)]))
}
find_basemap <- function(v) {
  info <- version_info(v)
  dir <- file.path("Datasets", paste0("Basemap", v))
  official <- file.path(dir, "official")
  if (dir.exists(official)) dir <- official
  files <- list.files(dir, recursive = TRUE, full.names = TRUE)
  tif <- files[grepl(paste0("^lu_01_", info$year, "\\.tif$"), basename(files), ignore.case = TRUE)]
  override <- Sys.getenv("BASEMAP_TIF")
  if (nzchar(override)) tif <- override
  if (length(tif) != 1L || !file.exists(tif)) stop("Detailed raster not uniquely identified in ", dir)
  vat <- Sys.getenv("BASEMAP_VAT", paste0(tif, ".vat.dbf"))
  if (!file.exists(vat)) stop("Detailed VAT missing: ", vat)
  list(tif = tif, vat = vat)
}
find_mark <- function(y) {
  mark_info(y)
  dir <- file.path("Datasets", paste0("Markblokke_", y))
  paths <- list.files(dir, pattern = "\\.(shp|gpkg)$", recursive = TRUE,
                      full.names = TRUE, ignore.case = TRUE)
  if (length(paths) != 1L) stop("Markblokke vector not uniquely identified in ", dir)
  paths
}
