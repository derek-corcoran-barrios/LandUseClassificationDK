source("scripts/config.R")
args <- commandArgs(TRUE)
if (!length(args) || length(args) > 2L) {
  stop("Usage: Rscript scripts/download_inputs.R 03|04|05 [matched|2018|2021|2024]")
}
info <- version_info(args[1])
cache <- "Datasets/downloads"
dir.create(cache, recursive = TRUE, showWarnings = FALSE)

get_zip <- function(info, name, select_members) {
  dest <- file.path(cache, paste0(name, ".zip"))
  provenance <- file.path(cache, paste0(name, ".json"))
  retrieval <- file.path(cache, paste0(name, ".retrieved"))
  target <- file.path("Datasets", name, if (name == "Basemap03") "official" else "")
  stamp <- function(path) {
    f <- file.info(path)
    list(bytes = sprintf("%.0f", f$size),
         modified = format(f$mtime, "%Y-%m-%dT%H:%M:%OS6Z", tz = "UTC"))
  }
  same_stamp <- function(previous, path) {
    current <- stamp(path)
    if (is.null(previous) || !identical(as.character(previous$bytes), current$bytes)) return(FALSE)
    if (is.numeric(previous$modified)) {
      # Older local manifests stored mtime as seconds since the Unix epoch.
      return(abs(previous$modified - as.numeric(file.mtime(path))) < 1e-5)
    }
    identical(previous$modified, current$modified)
  }
  old <- if (file.exists(provenance)) jsonlite::read_json(provenance) else NULL
  if (!file.exists(dest)) {
    part <- paste0(dest, ".part")
    status <- system2("curl", c("--fail", "--location", "--retry", "4", "--retry-delay", "2",
                               "--connect-timeout", "30", "--continue-at", "-",
                               "--output", shQuote(part), shQuote(info$url)))
    if (status != 0L) stop("Download incomplete; retained for retry: ", part)
    if (!file.rename(part, dest)) stop("Could not finish download: ", part)
    writeLines(format(Sys.time(), tz = "UTC", usetz = TRUE), retrieval)
  }
  current <- stamp(dest)
  archive_unchanged <- same_stamp(old$archive, dest) && identical(old$url, info$url)
  md5 <- if (archive_unchanged) old$archive_md5 else unname(tools::md5sum(dest))
  if (!is.na(info$md5) && !identical(md5, info$md5)) stop("Archive MD5 mismatch: ", dest)
  index <- utils::unzip(dest, list = TRUE, unzip = "unzip")
  keep <- select_members(index$Name)
  if (!length(keep) || any(grepl("(^/|(^|/)\\.\\.(/|$)|\\\\)", keep)) || anyDuplicated(basename(keep))) {
    stop("Unexpected archive members selected in ", dest)
  }
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  files <- file.path(target, basename(keep))
  fingerprints <- setNames(vector("list", length(keep)), basename(keep))
  for (i in seq_along(keep)) {
    path <- files[i]
    previous <- old$members[[basename(path)]]
    if (archive_unchanged && file.exists(path) && same_stamp(previous$stamp, path)) {
      previous$stamp <- stamp(path)
      fingerprints[[i]] <- previous
      next
    }
    # unzip -p checks the member CRC and keeps the original path untouched until validation.
    part <- tempfile(tmpdir = target)
    status <- system2("unzip", c("-p", shQuote(dest), shQuote(keep[i])), stdout = part)
    if (status != 0L || file.size(part) != index$Length[match(keep[i], index$Name)]) {
      stop("Could not validate archive member: ", keep[i])
    }
    member_md5 <- unname(tools::md5sum(part))
    if (file.exists(path) && identical(unname(tools::md5sum(path)), member_md5)) {
      unlink(part)
    } else if (file.exists(path)) {
      stop("Existing extracted file differs from official archive: ", path,
           ". Official member was staged at ", part)
    } else if (!file.rename(part, path)) stop("Could not install ", path)
    fingerprints[[i]] <- list(member = keep[i], md5 = member_md5, stamp = stamp(path))
  }
  tmp <- tempfile(tmpdir = cache)
  metadata <- c(as.list(info), list(download_date = if (file.exists(retrieval)) readLines(retrieval)[1] else NA,
                                    archive = current, archive_md5 = md5, members = fingerprints))
  jsonlite::write_json(metadata, tmp, auto_unbox = TRUE, pretty = TRUE, na = "null", digits = NA)
  if (!file.rename(tmp, provenance)) stop("Could not save ", provenance)
  message("Validated ", name, " (MD5 ", md5, ")")
}

get_zip(info, paste0("Basemap", info$version), function(entries) {
  names <- basename(entries)
  core <- paste0("lu_01_", info$year, ".tif")
  if (sum(tolower(names) == core) != 1L || sum(tolower(names) == paste0(core, ".vat.dbf")) != 1L) {
    stop("Archive has no unique detailed raster with its VAT. Inspect the archive member list.")
  }
  sidecars <- c(core, paste0(core, c(".aux.xml", ".vat.dbf", ".vat.cpg", ".xml")),
                sub("tif$", "tfw", core))
  entries[tolower(names) %in% sidecars | grepl("(^|_)metadata.*\\.(docx|pdf)$", names, ignore.case = TRUE)]
})
if (length(args) == 2L) {
  mark <- mark_info(if (args[2] == "matched") info$year else args[2])
  get_zip(mark, paste0("Markblokke_", mark$year), function(entries) entries[!endsWith(entries, "/")])
}
