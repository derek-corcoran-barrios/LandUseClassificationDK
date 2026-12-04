# Run all commands from repository root.
versions <- data.frame(version=c("03","04","05"), year=c(2018L,2021L,2024L),
 url=c("https://envs.au.dk/fileadmin/envs/Hjemmeside_2018/Zip_filer/Basemap03_public_geotiff.zip",
 "https://envs.au.dk/fileadmin/envs/Hjemmeside_2018/Zip_filer/Basemap04_public_geotiff.zip",
 "https://zenodo.org/records/22197260/files/basemap_05_public_geotif.zip?download=1"),
 md5=c(NA,NA,"f97399ed1c31a831121ef3948a5a9368"))
version_info <- function(v) {
 if (!v %in% versions$version) stop("Use 03, 04 or 05")
 versions[versions$version==v,,drop=FALSE]
}
find_basemap <- function(v) {
 info <- version_info(v); dir <- file.path("Datasets",paste0("Basemap",v))
 paths <- list.files(dir, recursive=TRUE, full.names=TRUE)
 # Prefer detailed LU_01; never pick an aggregated raster automatically.
 expected <- paste0("^lu_01_",info$year,"\\.tif$")
 tif <- paths[grepl(expected,basename(paths),ignore.case=TRUE)]
 override <- Sys.getenv("BASEMAP_TIF")
 if(nzchar(override)) tif <- override
 if(length(tif)!=1L || !file.exists(tif)) stop("Detailed raster not uniquely identified. Set BASEMAP_TIF to the detailed raster path. Inspect ",dir)
 vat <- Sys.getenv("BASEMAP_VAT",paste0(tif,".vat.dbf"))
 if(!file.exists(vat)) stop("Missing VAT DBF. Set BASEMAP_VAT to the correct detailed attribute table. Do not use the aggregate map.")
 list(tif=tif,vat=vat)
}
