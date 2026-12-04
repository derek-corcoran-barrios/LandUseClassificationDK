# Generate audit evidence and draft decisions from the source VATs.
source("scripts/config.R", local = TRUE)
source("scripts/classification_tables.R", local = TRUE)

prepare_crosswalk <- function(v, ref, unique_ref) {
  dir.create("Crosswalks", showWarnings = FALSE)

  collapse <- function(x) paste(sort(unique(x[!is.na(x) & x != ""])), collapse = " | ")
  audit_expert <- function() {
    index <- match(unique_ref$Value1, ref$Value)
    if (anyNA(index) || anyDuplicated(unique_ref$Value1)) stop("Unrecognized values in no-duplicates table")
    original <- ref$SN_ModelClass[index]
    changed <- expert_label(unique_ref$SN_ModelClass) != expert_label(original)
    # The supplementary table has one row per selected decision, not one row per VAT value.
    audit <- data.frame(Value1 = unique_ref$Value1, C_01 = unique_ref$C_01,
                        description = unique_ref$C_03, full_SN_ModelClass = original,
                        supplementary_SN_ModelClass = unique_ref$SN_ModelClass,
                        different_after_Both_to_Rich = changed,
                        full_comments = ref$Comments[index], supplementary_comments = unique_ref$Comments)
    write.csv(audit, "Crosswalks/Basemap03_expert_csv_audit.csv", row.names = FALSE, na = "")
    differences <- audit[changed, ]
    differences$source_area_ha <- vapply(differences$C_01,
      function(code) sum(ref$Count[ref$C_01 == code]) / 100, numeric(1))
    differences <- differences[order(-differences$source_area_ha), ]
    write.csv(differences, "Crosswalks/Basemap03_exclusion_differences.csv", row.names = FALSE, na = "")
    groups <- split(seq_len(nrow(ref)), ref$C_01)
    conflict <- groups[vapply(groups, function(i) length(unique(ref$legacy_class[i])) > 1L, logical(1))]
    fields <- c("Value", "Count", "C_01", "C_03", "C_07", "C_09", "C_13", "C_15", "C_19", "C_21",
                "SN_ModelClass", "legacy_class", "Comments")
    write.csv(ref[unlist(conflict), fields], "Crosswalks/Basemap03_source_code_conflicts.csv",
              row.names = FALSE, na = "")
    message(nrow(ref), " full VAT matches; ", nrow(audit), " supplementary rows; ",
            sum(changed), " differences after Both to Rich; ", length(conflict), " conflicting source codes")
  }
  if (v == "03") {
    audit_expert()
    return(invisible(NULL))
  }

  vat <- read_vat(find_basemap(v)$vat)
  aliases <- read.csv("Crosswalks/documented_code_aliases.csv", check.names = FALSE)
  stopifnot(!anyDuplicated(aliases$new_C_01))
  ref_by_code <- split(seq_len(nrow(ref)), ref$C_01)
  unique_by_code <- split(seq_len(nrow(unique_ref)), unique_ref$C_01)
  ref_context <- if (v == "05") paste(ref$C_07, ref$C_13) else
    do.call(paste, ref[c("C_04", "C_07", "C_10", "C_13", "C_16", "C_19")])
  vat_context <- if (v == "05") paste(vat$C_06, vat$C_11) else
    do.call(paste, vat[c("C_04", "C_07", "C_10", "C_13", "C_16", "C_19")])
  ref_dk <- normal_description(ref$C_02)
  ref_en <- normal_description(ref$C_03)
  vat_dk <- normal_description(vat$C_02)
  vat_en <- normal_description(vat$C_03)
  nonempty_match <- function(x, y) !is.na(x) & !is.na(y) & x != "" & x == y
  aggregate_fields <- vat_aggregate(vat, v)
  role <- aggregate_fields$aggregate_role
  ref_role <- vat_aggregate(ref, "03")$aggregate_role

  propose <- function(i) {
    code <- as.character(vat$C_01[i])
    candidates <- ref_by_code[[code]]
    supporting <- unique_by_code[[code]]
    matched <- candidates[nonempty_match(ref_dk[candidates], vat_dk[i]) |
                            nonempty_match(ref_en[candidates], vat_en[i])]
    description_peers <- which(nonempty_match(ref_en, vat_en[i]) & ref$C_01 != vat$C_01[i])
    alias <- match(vat$C_01[i], aliases$new_C_01)
    documented <- integer()
    if (!is.na(alias)) {
      documented <- intersect(description_peers, ref_by_code[[as.character(aliases$Basemap03_C_01[alias])]])
    }
    exact <- matched[ref_context[matched] == vat_context[i] & ref_role[matched] == role[i]]
    pool <- if (length(exact)) exact else if (length(matched)) matched else documented
    alternatives <- unique(ref$legacy_class[pool])
    proposed <- if (length(alternatives) == 1L) alternatives else NA_character_
    status <- "New_source_code"
    reason <- "No Basemap03 primary source code"
    if (length(candidates)) {
      status <- "Changed_description"
      reason <- "Primary code exists but neither documented object description matches"
    }
    if (length(matched)) {
      status <- "Probable"
      reason <- "Primary code and a description match; aggregate or secondary source context differs"
    }
    if (vat$C_01[i] %in% 50600000L && identical(proposed, "Exclude")) {
      status <- "Documented_land_placeholder"
      reason <- "Generic Land source object retains the full-table exclusion across agricultural contexts"
    }
    if (length(exact)) {
      status <- "Exact"
      reason <- "Primary code and description match with the secondary and aggregate code context"
    }
    if (length(documented) && !length(matched)) {
      status <- "Documented_alias"
      reason <- aliases$reasoning[alias]
    }
    if (length(alternatives) > 1L) {
      status <- "Conflict"
      reason <- "Matching Basemap03 contexts disagree after Both to Rich"
    }
    if (is.na(proposed) && role[i] == "Urban_candidate" &&
        grepl("^(Road centreline|Railway|Building)[ ,]", vat$C_03[i], ignore.case = TRUE)) {
      proposed <- "Exclude"
      status <- "Documented_built_feature"
      reason <- "Detailed description explicitly identifies a road, railway or building in the urban aggregate"
    }
    if (role[i] %in% c("Outside_domain", "Inland_freshwater")) {
      proposed <- "Exclude"
      status <- "Operational_exclusion"
      reason <- paste("Source aggregate role:", role[i])
      if (v == "05" && aggregate_fields$aggregate_code[i] %in% c(110101L, 110301L)) {
        status <- "Domain_review"
        reason <- "Provisional exclusion; equivalence to the Basemap03 national boundary requires expert review"
      }
    }
    data.frame(proposed_SN_ModelClass = proposed, SN_ModelClass = proposed,
               confidence = status, reasoning = reason,
               Basemap03_values = collapse(ref$Value[pool]),
               Basemap03_other_codes_same_description = collapse(ref$C_01[description_peers]),
               Basemap03_original_SN = collapse(ref$SN_ModelClass[pool]),
               Basemap03_candidate_classes = collapse(ref$legacy_class[c(candidates, documented)]),
               supplementary_SN = collapse(unique_ref$SN_ModelClass[supporting]),
               supplementary_comments = collapse(unique_ref$Comments[supporting]),
               expert_review_required = !status %in% c("Exact", "Operational_exclusion", "Documented_alias",
                                                     "Documented_built_feature", "Documented_land_placeholder"),
               reviewed = FALSE, review_notes = "")
  }
  out <- cbind(data.frame(Value1 = vat$Value), vat[setdiff(names(vat), "Value")],
               pre_overlay_area_ha = vat$Count * prod(terra::res(terra::rast(find_basemap(v)$tif))) / 1e4,
               agriculture_object_code = if (v == "05") vat$C_06 else vat$C_07,
               built_object_code = if (v == "05") vat$C_11 else vat$C_13,
               aggregate_fields, do.call(rbind, lapply(seq_len(nrow(vat)), propose)))
  write.csv(out, file.path("Crosswalks", paste0("Basemap", v, "_review.csv")), row.names = FALSE, na = "")
  review_fields <- c("C_01", "C_03", "agriculture_object_code", "built_object_code", "aggregate_code", "aggregate_description", "pre_overlay_area_ha", "confidence",
                     "proposed_SN_ModelClass", "Basemap03_candidate_classes", "supplementary_SN", "reasoning")
  review <- out[out$expert_review_required, c("Value1", review_fields)]
  review <- review[order(-review$pre_overlay_area_ha), ]
  write.csv(review, file.path("Crosswalks", paste0("Basemap", v, "_expert_priorities.csv")), row.names = FALSE, na = "")
  focus <- out[out$expert_review_required & (is.na(out$proposed_SN_ModelClass) |
          out$proposed_SN_ModelClass != "Exclude" | out$supplementary_SN != "" |
          out$confidence == "Domain_review"), ]
  focus$proposed_SN_ModelClass[is.na(focus$proposed_SN_ModelClass)] <- "Unresolved"
  focus$C_03 <- trimws(gsub("[[:space:]]+", " ", focus$C_03))
  group <- c("C_01", "C_03", "proposed_SN_ModelClass", "Basemap03_candidate_classes", "confidence")
  focus <- aggregate(list(VAT_rows = rep(1L, nrow(focus)), pre_overlay_area_ha = focus$pre_overlay_area_ha),
                     focus[group], sum)
  focus <- focus[order(-focus$pre_overlay_area_ha), ]
  focus$pre_overlay_area_ha <- round(focus$pre_overlay_area_ha, 2)
  write.csv(focus, file.path("Crosswalks", paste0("Basemap", v, "_expert_focus.csv")), row.names = FALSE, na = "")
  removed <- ref[!ref$C_01 %in% vat$C_01, c("Value", "Count", "C_01", "C_03", "C_19", "SN_ModelClass")]
  write.csv(removed, file.path("Crosswalks", paste0("Basemap", v, "_absent_Basemap03_codes.csv")), row.names = FALSE, na = "")
  summary <- aggregate(list(VAT_rows = rep(1L, nrow(out)), pre_overlay_area_ha = out$pre_overlay_area_ha),
                       list(confidence = out$confidence), sum)
  write.csv(summary, file.path("Crosswalks", paste0("Basemap", v, "_match_summary.csv")), row.names = FALSE)
  write.csv(unique(aggregate_fields), file.path("Crosswalks", paste0("Basemap", v, "_aggregate_roles.csv")), row.names = FALSE)
  print(summary, row.names = FALSE)
  message("Basemap", v, " review tables saved in Crosswalks/")
  invisible(NULL)
}

prepare_landuse_crosswalks <- function(editions = c("03", "04", "05")) {
  if (length(editions) < 1L || !all(editions %in% versions$version)) stop("Use editions '03', '04' or '05'")
  ref <- verified_reference(read_vat(find_basemap("03")$vat))
  ref$legacy_class <- expert_label(ref$SN_ModelClass)
  unique_ref <- read_expert(expert_unique)
  for (edition in unique(editions)) prepare_crosswalk(edition, ref, unique_ref)
  invisible(NULL)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  if (length(args) != 1L) stop("Usage: Rscript scripts/prepare_crosswalk.R 03|04|05")
  prepare_landuse_crosswalks(args[1])
}
