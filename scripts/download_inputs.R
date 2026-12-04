source("scripts/config.R")
args <- commandArgs(TRUE)
if(!length(args)||length(args)>2L) stop("Usage: Rscript scripts/download_inputs.R 03|04|05 [Markblokke_year]")
v <- args[1]; info <- version_info(v)
options(timeout=max(7200,getOption("timeout")))
dir.create("Datasets/downloads",recursive=TRUE,showWarnings=FALSE)
get_zip <- function(url,name,md5=NA_character_) {
 dest <- file.path("Datasets/downloads",name)
 check <- function(path) {
   if(!is.na(md5) && tolower(unname(tools::md5sum(path)))!=tolower(md5)) stop("MD5 mismatch: ",path)
   z <- unzip(path,list=TRUE); if(!nrow(z)) stop("Invalid/empty ZIP: ",path)
 }
 if(!file.exists(dest)) {
   tmp <- paste0(dest,".part"); if(file.exists(tmp)) unlink(tmp)
   if(download.file(url,tmp,mode="wb",method="libcurl")!=0L) stop("Download failed: ",url)
   check(tmp); if(!file.rename(tmp,dest)) stop("Cannot rename download")
 }
 check(dest)
 writeLines(c(paste("URL",url),paste("MD5",tools::md5sum(dest)),paste("Checked UTC",format(Sys.time(),tz="UTC",usetz=TRUE))),paste0(dest,".provenance.txt"))
 dest
}
extract <- function(zip,dir,entries=NULL) {
 dir.create(dir,recursive=TRUE,showWarnings=FALSE)
 if(is.null(entries)) unzip(zip,exdir=dir,overwrite=FALSE) else unzip(zip,files=entries,exdir=dir,overwrite=FALSE)
}
z <- get_zip(info$url,paste0("Basemap",v,".zip"),info$md5)
entries <- unzip(z,list=TRUE)$Name
# Extract the detailed raster and its sidecars if the archive uses the expected naming;
# otherwise extract the whole archive so the user can identify the correct layer.
keep <- entries[grepl(paste0("^lu_01_",info$year,"\\.(tif($|\\.)|tfw$|prj$|xml$)"),basename(entries),ignore.case=TRUE)]
if(!any(grepl("\\.tif$",keep,ignore.case=TRUE)) || !any(grepl("\\.dbf$",keep,ignore.case=TRUE))) keep <- NULL
extract(z,file.path("Datasets",paste0("Basemap",v)),keep)
if(length(args)==2L) {
 y <- args[2]; if(!grepl("^20[0-9]{2}$",y)) stop("Specify a four-digit Markblokke year")
 name <- paste0("Markblokke_",y,".zip")
 z <- get_zip(paste0("https://landbrugsgeodata.fvm.dk/Download/Markblokke/",name),name)
 dir <- file.path("Datasets",paste0("Markblokke_",y)); extract(z,dir)
 print(list.files(dir,recursive=TRUE,pattern="\\.(shp|gpkg|gdb)$",ignore.case=TRUE,full.names=TRUE,include.dirs=TRUE))
}
message("Supply Datasets/Subclasses.tif with its category sidecar; no download is known.")
