expert_full <- "Datasets/Basemap_all_cat_reclass_SN_05_2023.csv"
expert_unique <- "Datasets/Basemap_all_cat_reclass_SN_05_2023_no_duplicates.csv"
nature_classes <- c("ForestDryPoor", "ForestWetPoor", "ForestDryRich", "ForestWetRich",
                    "OpenDryPoor", "OpenWetPoor", "OpenDryRich", "OpenWetRich")
read_expert <- function(path) {
  read.csv(path, fileEncoding = "UTF-8-BOM", check.names = FALSE)
}
expert_label <- function(x) {
  x <- sub("Both$", "Rich", trimws(x))
  x[is.na(x) | x == ""] <- "Exclude"
  if (!all(x %in% c(nature_classes, "Exclude"))) stop("Unrecognized expert class")
  x
}
read_vat <- function(path) {
  x <- foreign::read.dbf(path, as.is = TRUE)
  names(x) <- toupper(names(x))
  number_fields <- match(c("VALUE", "COUNT"), names(x))
  if (anyNA(number_fields)) stop("Basemap VAT lacks Value or Count: ", path)
  names(x)[number_fields] <- c("Value", "Count")
  required <- c("Value", "Count", sprintf("C_%02d", 1:21))
  if (!all(required %in% names(x)) || anyNA(x$Value) || anyDuplicated(x$Value) ||
      anyNA(x$Count) || any(x$Count < 0)) stop("Unexpected Basemap VAT: ", path)
  x
}
normal_description <- function(x) {
  x <- gsub("\\\\r|\\\\n", " ", x)
  tolower(trimws(gsub("[[:space:]]+", " ", x)))
}
verified_reference <- function(vat) {
  full <- read_expert(expert_full)
  index <- match(vat$Value, full$Value1)
  if (nrow(full) != nrow(vat) || anyNA(index) || anyDuplicated(full$Value1) ||
      !all(vat$Count == full$Count[index]) || !all(vat$C_01 == full$C_01[index])) {
    stop("The full expert table does not identify this Basemap03 VAT by value, count and source code")
  }
  cbind(vat, full[index, setdiff(names(full), c("Count", names(vat))), drop = FALSE])
}
aggregate_roles <- function(code, version) {
  role <- rep("Other_or_overlay", length(code))
  if (version == "05") {
    # Basemap05 uses the EU ecosystem hierarchy; C_26 is its final aggregate.
    role[code %in% c(108100L, 108200L, 109101L, 109201L)] <- "Inland_freshwater"
    role[!is.na(code) & code >= 104000L & code < 105000L] <- "ProductionForest_candidate"
    role[!is.na(code) & code >= 101000L & code < 102000L] <- "Urban_candidate"
    role[is.na(code) | code %in% c(100000L, 110101L, 110301L, 112501L, 112601L)] <- "Outside_domain"
  } else {
    role[code %in% c(411000L, 412000L)] <- "Inland_freshwater"
    role[code %in% c(311000L, 312000L)] <- "ProductionForest_candidate"
    role[!is.na(code) & code >= 110000L & code <= 160000L] <- "Urban_candidate"
    role[is.na(code) | code %in% c(420000L, 800000L, 999999L)] <- "Outside_domain"
  }
  role
}

vat_aggregate <- function(vat, version) {
  code_field <- if (version == "05") "C_26" else "C_19"
  name_field <- if (version == "05") "C_27" else "C_21"
  if (!all(c(code_field, name_field) %in% names(vat))) stop("Aggregate fields are missing")
  labels <- unique(vat[c(code_field, name_field)])
  if (anyDuplicated(labels[[code_field]])) stop("Aggregate code labels are inconsistent")
  data.frame(aggregate_code = vat[[code_field]], aggregate_description = vat[[name_field]],
             aggregate_role = aggregate_roles(vat[[code_field]], version))
}
