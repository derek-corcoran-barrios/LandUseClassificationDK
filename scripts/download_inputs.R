source("scripts/config.R", local = TRUE)

get_zip <- function(info, name, select_members) {
  cache <- "Datasets/downloads"
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)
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
    # Keep incomplete transfers available so the next run can resume them.
    resume <- TRUE
    for (attempt in seq_len(4L)) {
      transfer <- curl::multi_download(info$url, part, resume = resume, connecttimeout = 30,
                                       failonerror = TRUE)
      if (isTRUE(transfer$success) || is.na(transfer$success) ||
          transfer$status_code %in% c(400, 403, 404, 416)) break
      # An HTTP 200 response to a resume request means the server requires a new transfer.
      resume <- !(transfer$resumefrom > 0 && transfer$status_code %in% 200)
      if (attempt < 4L) Sys.sleep(2)
    }
    if (!isTRUE(transfer$success) && !transfer$status_code %in% 416) {
      stop("Download incomplete for ", name, ". Run download_landuse_inputs() again to resume. ",
           if (!is.na(transfer$error)) transfer$error else "", call. = FALSE)
    }
    if (!file.exists(part) || !identical(unname(tools::md5sum(part)), info$md5)) {
      if (file.exists(part)) {
        rejected <- tempfile(paste0(name, "-invalid-"), tmpdir = cache, fileext = ".part")
        if (!file.rename(part, rejected)) stop("Could not set aside the invalid transfer: ", part)
      }
      stop("Downloaded archive does not match the recorded checksum for ", name,
           ". Run download_landuse_inputs() again to retry.", call. = FALSE)
    }
    if (!file.rename(part, dest)) stop("Could not finish download: ", part)
    writeLines(format(Sys.time(), tz = "UTC", usetz = TRUE), retrieval)
  }
  current <- stamp(dest)
  archive_unchanged <- same_stamp(old$archive, dest) && identical(old$url, info$url)
  md5 <- if (archive_unchanged) old$archive_md5 else unname(tools::md5sum(dest))
  if (!is.na(info$md5) && !identical(md5, info$md5)) stop("Archive MD5 mismatch: ", dest)
  index <- zip::zip_list(dest)
  keep <- select_members(index$filename)
  if (!length(keep) || any(grepl("(^/|^[A-Za-z]:|(^|/)\\.\\.(/|$)|\\\\)", keep)) || anyDuplicated(tolower(basename(keep)))) {
    stop("Unexpected archive members selected in ", dest)
  }
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  files <- file.path(target, basename(keep))
  fingerprints <- setNames(vector("list", length(keep)), basename(keep))
  staged_dir <- tempfile("extract-", tmpdir = target)
  on.exit(unlink(staged_dir, recursive = TRUE), add = TRUE)
  for (i in seq_along(keep)) {
    path <- files[i]
    previous <- old$members[[basename(path)]]
    if (archive_unchanged && file.exists(path) && same_stamp(previous$stamp, path)) {
      previous$stamp <- stamp(path)
      fingerprints[[i]] <- previous
      next
    }
    # Extract to a staging folder and verify the member before installing it.
    dir.create(staged_dir, showWarnings = FALSE)
    zip::unzip(dest, files = keep[i], junkpaths = TRUE, exdir = staged_dir)
    part <- file.path(staged_dir, basename(keep[i]))
    size <- index$uncompressed_size[match(keep[i], index$filename)]
    if (!file.exists(part) || file.size(part) != size) {
      stop("Could not validate archive member: ", keep[i])
    }
    member_md5 <- unname(tools::md5sum(part))
    if (file.exists(path) && identical(unname(tools::md5sum(path)), member_md5)) {
      unlink(part)
    } else if (file.exists(path)) {
      stop("Existing extracted file differs from the official archive: ", path,
           ". Move it aside if you want to extract a fresh copy.", call. = FALSE)
    } else if (!file.rename(part, path)) stop("Could not install ", path)
    fingerprints[[i]] <- list(member = keep[i], md5 = member_md5, stamp = stamp(path))
  }
  tmp <- tempfile(tmpdir = cache)
  metadata <- c(as.list(info), list(download_date = if (file.exists(retrieval)) readLines(retrieval)[1] else NA,
                                    archive = current, archive_md5 = md5, members = fingerprints))
  jsonlite::write_json(metadata, tmp, auto_unbox = TRUE, pretty = TRUE, na = "null", digits = NA)
  if (file.exists(provenance) && identical(readLines(tmp), readLines(provenance))) {
    unlink(tmp)
  } else if (!file.rename(tmp, provenance)) stop("Could not save ", provenance)
  message("Validated ", name, " (MD5 ", md5, ")")
}

download_landuse_inputs <- function(editions = c("03", "04", "05"), markblokke = "matched") {
  if (length(editions) < 1L || !all(editions %in% versions$version)) stop("Use editions '03', '04' or '05'")
  if (!is.null(markblokke) && (length(markblokke) != 1L ||
      !markblokke %in% c("matched", as.character(versions$year)))) {
    stop("Use markblokke = 'matched' or an archive year of 2018, 2021 or 2024")
  }
  for (edition in unique(editions)) {
    info <- version_info(edition)
    get_zip(info, paste0("Basemap", info$version), function(entries) {
      names <- basename(entries)
      core <- paste0("lu_01_", info$year, ".tif")
      if (sum(tolower(names) == core) != 1L || sum(tolower(names) == paste0(core, ".vat.dbf")) != 1L) {
        stop("Archive has no unique detailed raster with its VAT. Inspect the archive member list.")
      }
      sidecars <- c(core, paste0(core, c(".aux.xml", ".vat.dbf", ".vat.cpg", ".xml")),
                    sub("tif$", "tfw", core))
      solar <- info$solar_member
      solar_members <- if (!is.na(solar)) c(solar, paste0(solar, c(".aux.xml", ".vat.dbf", ".vat.cpg", ".xml")),
                                               sub("tif$", "tfw", solar))
      entries[tolower(names) %in% sidecars | entries %in% solar_members |
                grepl("(^|_)metadata.*\\.(docx|pdf)$", names, ignore.case = TRUE)]
    })
    if (!is.null(markblokke)) {
      mark <- mark_info(if (markblokke == "matched") info$year else markblokke)
      get_zip(mark, paste0("Markblokke_", mark$year), function(entries) entries[!endsWith(entries, "/")])
    }
  }
  invisible(NULL)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  if (!length(args) || length(args) > 2L) {
    stop("Usage: Rscript scripts/download_inputs.R 03|04|05 [matched|2018|2021|2024]")
  }
  download_landuse_inputs(args[1], markblokke = if (length(args) == 2L) args[2] else NULL)
}
