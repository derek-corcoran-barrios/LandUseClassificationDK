# Produce a REVIEW DRAFT, never an approved crosswalk.
source("scripts/config.R")
a <- commandArgs(TRUE); if(length(a)!=1L || !a[1] %in% c("04","05")) stop("Usage: Rscript scripts/prepare_crosswalk.R 04|05")
v <- a[1]; files <- find_basemap(v)
vat <- foreign::read.dbf(files$vat,as.is=TRUE)
ref <- read.csv("Datasets/Basemap_all_cat_reclass_SN_05_2023.csv",check.names=FALSE)
# C_01 is a source object code, not the release-specific raster Value.
# Require a unique consistent class for a suggestion, but still review every row.
needed <- c("Value","C_01","C_19")
if(!all(needed %in% names(vat))) { print(names(vat)); stop("VAT schema differs: manually normalize Value, C_01 and C_19 with documented semantics before proceeding.") }
key <- function(x) trimws(as.character(x))
labels <- sub("Both$","Rich",trimws(ref$SN_ModelClass)); labels[is.na(labels)|labels==""] <- "Exclude"
lookup <- split(labels,key(ref$C_01)); lookup <- lapply(lookup,unique)
proposed <- vapply(key(vat$C_01),function(k) { if(is.na(k) || !nzchar(k)) return(NA_character_); z <- lookup[[k]]; if(length(z)==1L) z else NA_character_ },character(1))
out <- data.frame(Value1=vat$Value,C_01=vat$C_01,C_19=vat$C_19,proposed_SN_ModelClass=proposed,SN_ModelClass=proposed,reviewed=FALSE,review_notes="",check.names=FALSE)
extra <- setdiff(names(vat),c(needed,names(out))); out <- cbind(out,vat[,extra,drop=FALSE])
dir.create("Crosswalks",showWarnings=FALSE)
p <- file.path("Crosswalks",paste0("Basemap",v,"_review.csv")); if(file.exists(p)) stop("Review draft already exists: ",p)
write.csv(out,p,row.names=FALSE,na="")
message("Review ALL rows, including proposed Exclude and aggregation codes. Fill SN_ModelClass, reviewed=TRUE and review_notes for changes; save as Basemap",v,"_approved.csv")
