source("scripts/config.R")
a <- commandArgs(TRUE); if(length(a)<2L || length(a)>3L) stop("Usage: Rscript scripts/build.R 03|04|05 Markblokkort_path [Subclasses_path]")
v <- a[1]; info <- version_info(v); files <- find_basemap(v)
subclasses <- if(length(a)==3L) a[3] else "Datasets/Subclasses.tif"
if(!file.exists(subclasses)) stop("Missing forest-nature raster: ",subclasses)
if(!file.exists(a[2])) stop("Missing Markblokkort: ",a[2])
lookup <- "Datasets/Basemap_all_cat_reclass_SN_05_2023.csv"
if(v!="03") {
 lookup <- file.path("Crosswalks",paste0("Basemap",v,"_approved.csv"))
 if(!file.exists(lookup)) stop("Create and review crosswalk first: Rscript scripts/prepare_crosswalk.R ",v)
 x <- read.csv(lookup,check.names=FALSE); vat <- foreign::read.dbf(files$vat,as.is=TRUE)
 valid <- c("ForestDryPoor","ForestWetPoor","ForestDryRich","ForestWetRich","OpenDryPoor","OpenWetPoor","OpenDryRich","OpenWetRich","Exclude")
 if(!all(c("Value1","C_01","C_19","SN_ModelClass","reviewed")%in%names(x)) || !all(c("Value","C_01","C_19")%in%names(vat))) stop("Crosswalk or VAT schema not supported")
 ix <- match(vat$Value,x$Value1)
 if(anyDuplicated(x$Value1)||anyDuplicated(vat$Value)||anyNA(ix)||nrow(x)!=nrow(vat)||!all(x$reviewed %in% TRUE)||!all(x$SN_ModelClass %in% valid)||!identical(as.character(x$C_01[ix]),as.character(vat$C_01))||!identical(as.character(x$C_19[ix]),as.character(vat$C_19))) stop("Every VAT row must have exactly one reviewed, valid mapping with matching C_01/C_19")
 # C_19 meanings (urban, forest, domain) must also be confirmed before execution.
}
p <- list(basemap_version=v,basemap_file=files$tif,basemap_vat_file=files$vat,basemap_reclass_file=lookup,subclasses_file=subclasses,markblokkort_file=a[2],output_dir=file.path("FinalLayers",paste0("Basemap",v)),intermediate_dir=file.path("Intermediates",paste0("Basemap",v)),input_fingerprint="md5")
dir.create(p$output_dir,recursive=TRUE,showWarnings=FALSE)
rmarkdown::render("build_landuse.Rmd",params=p,output_file=paste0("Build_Basemap",v,".html"),output_dir=normalizePath(p$output_dir),envir=new.env(parent=globalenv()))
