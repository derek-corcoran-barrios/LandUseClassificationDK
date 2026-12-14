
<!-- README.md is generated from README.Rmd. -->

# LandUseClassificationDK: Harmonised terrestrial nature and land-use classification for Denmark

**Derek Corcoran · Pil Birkefeldt Møller Pedersen · Signe Normand**

This repository derives 10 m maps of Danish terrestrial nature and land
use for 2018, 2021 and 2024. Version 0.3.0 has 14 classes and uses a
common land and inland-water footprint for comparison. The 2021 and 2024
ecological crosswalks are provisional. All three maps use the same
supplementary forest-nature layer, so their inputs represent a mix of
dates.

## Definition of nature

Signe Normand’s May 2023 Basemap03 assessment combined vegetation
structure (forest or open), hydrology (dry or wet) and nutrient
availability (poor or rich). The historical analysis consolidated
classes ending in `Both` into `Rich`. Open nature uses the Basemap
ecological classification. Forest nature also requires `Skovnatur` in
the supplied Subclasses raster. See the [methods and excluded-habitat
appendix](docs/methodology.md).

|  ID | Class         |  ID | Class            |
|----:|---------------|----:|------------------|
|   1 | ForestDryPoor |   8 | OpenWetRich      |
|   2 | ForestWetPoor |   9 | Agriculture      |
|   3 | ForestDryRich |  10 | Urban            |
|   4 | ForestWetRich |  11 | ProductionForest |
|   5 | OpenDryPoor   |  12 | Other            |
|   6 | OpenWetPoor   |  13 | SolarPanels      |
|   7 | OpenDryRich   |  14 | InlandWater      |

We assign each cell using this order of priority.

**Nature \> InlandWater \> SolarPanels \> Agriculture \> Urban \>
ProductionForest \> Other**

ProductionForest is a proxy for mapped forest that reaches that step in
the hierarchy. `Other` combines the remaining land uses and cells with
an unassigned use inside the common footprint.

## 1. Open the project and load the packages

Extract the repository to a local folder and open
`LandUseClassificationDK.Rproj` in RStudio Desktop. Open `README.Rmd`
and use the green **Run Current Chunk** button to run each section in
order. You can also select a few lines and run them with **Ctrl+Enter**
on Windows or **Cmd+Enter** on macOS. Run this first chunk once to
install the packages.

``` r
source("run_landuse.R")
install_landuse_packages()
```

Load `terra` to read, display and process the rasters. The project
scripts identify the detailed datasets, read their category tables and
provide the restartable national builds.

``` r
library(terra)
source("run_landuse.R")
source("scripts/config.R")
source("scripts/classification_tables.R")
source("scripts/raster_processing.R")
```

Use a current 64-bit version of R and allow room for rasters and
checkpoints. The downloads occupy about 4.2 GiB and the extracted
Basemap05 raster alone is about 6.8 GiB. On Windows, choose a drive that
supports large files, such as NTFS. RStudio supplies Pandoc for the
build reports and **Knit**. Knitting regenerates the GitHub README and
reads available report tables. The processing chunks run when you select
them in RStudio. [Verified software
versions](docs/software_versions.csv) · [Pandoc in
RStudio](https://rmarkdown.rstudio.com/docs/reference/find_pandoc.html).

## 2. Download and open the detailed maps

| Detailed source | Reference year | Markblokke archive | Documentation                                                                                                                                                       |
|-----------------|---------------:|-------------------:|---------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Basemap03       |           2018 |               2018 | [Levin (2019), DCE 159](https://dce2.au.dk/pub/TR159.pdf)                                                                                                           |
| Basemap04       |           2021 |               2021 | [Levin (2022), DCE 252](https://dce2.au.dk/pub/TR252.pdf)                                                                                                           |
| Basemap05 v2    |           2024 |               2024 | [Levin (2025), DCE 363](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf) · [Zenodo data](https://zenodo.org/records/22197260) |

Aarhus University documents the three Basemap reference years. The
official Markblokke portal provides a matching annual archive for each
year. Add the supplementary rasters and their category metadata to
`Datasets/` using the [input guide](Datasets/README.md). [Aarhus
University Basemap
portal](https://envs.au.dk/om-instituttet-1/faglige-omraader/samfund-miljoe-og-ressourcer/arealanvendelse-og-gis/basemap)
· [Official Markblokke downloads](https://landbrugsgeodata.fvm.dk/).

``` r
download_landuse_inputs("03")
download_landuse_inputs("04")
download_landuse_inputs("05")
```

The downloader checks archive hashes and reuses validated files. If a
download stops, rerun its line. For a first look with 2018, run the 2018
download and the lines that read Basemap03. Archive links, dates,
citations and hashes are in the [source
manifest](docs/source_manifest.csv).

The detailed `lu_01` raster stores a value for each combination of
source categories. Its value-attribute table (VAT) explains those values
and gives their cell counts. Opening the rasters with `rast()` leaves
the national grids on disk.

``` r
input03 <- find_basemap("03")
basemap03 <- rast(input03$tif)
vat03 <- read_vat(input03$vat)

res(basemap03)
head(vat03[c("Value", "Count", "C_01", "C_03", "C_19")])
```

``` r
input04 <- find_basemap("04")
basemap04 <- rast(input04$tif)
vat04 <- read_vat(input04$vat)

input05 <- find_basemap("05")
basemap05 <- rast(input05$tif)
vat05 <- read_vat(input05$vat)

res(basemap04)
res(basemap05)
head(vat05[c("Value", "Count", "C_01", "C_03", "C_26")])
```

## 3. Reclassify the ecological categories

First we match the full 2023 expert CSV to Basemap03. All 1,606 rows
agree on raster value, cell count and primary source object code. The
supplementary table has 185 selected rows. Using its decisions in place
of the full CSV would reinstate 11 full-table exclusions after
consolidating `Both` to `Rich`.

``` r
expert03 <- read_expert(expert_full)
expert_rows <- match(vat03$Value, expert03$Value1)
stopifnot(nrow(vat03) == nrow(expert03), !anyNA(expert_rows),
          !anyDuplicated(expert03$Value1),
          all(vat03$Count == expert03$Count[expert_rows]),
          all(vat03$C_01 == expert03$C_01[expert_rows]))

vat03$nature_class <- sub("Both$", "Rich", trimws(expert03$SN_ModelClass[expert_rows]))
vat03$nature_class[is.na(vat03$nature_class) | vat03$nature_class == ""] <- "Exclude"
table(vat03$nature_class)
```

For Basemap04 and Basemap05 we compare source codes and descriptions,
secondary source context and the aggregate roles. The raster value is a
key within each edition. Basemap04 retains the earlier aggregate
meanings in `C_19`. Basemap05 uses the newer system in `C_26`. The
[crosswalk guide](Crosswalks/README.md) explains the matching rules and
review fields.

``` r
prepare_landuse_crosswalks("03")
prepare_landuse_crosswalks("04")
prepare_landuse_crosswalks("05")
```

The review tables keep the original classification, proposed class,
confidence and estimated area before overlays. This example opens the
largest Basemap05 proposals and shows why they need an expert decision.
Use the corresponding Basemap04 CSV to inspect 2021.

``` r
review05 <- read.csv("Crosswalks/Basemap05_expert_priorities.csv")
review05 <- review05[order(review05$pre_overlay_area_ha, decreasing = TRUE), ]
head(review05[c("C_01", "C_03", "proposed_SN_ModelClass", "confidence",
                "pre_overlay_area_ha", "reasoning")])
```

In provisional builds, unresolved cells proceed to the lower-priority
classes. Save reviewed `Basemap04_approved.csv` and
`Basemap05_approved.csv` according to the [crosswalk
guide](Crosswalks/README.md) before building those editions with
`provisional = FALSE`.

## 4. Identify forest nature and agriculture

The category table tells us which value means `Skovnatur`. We read the
value from the table so the workflow can use another documented edition
of the forest overlay if one becomes available. The project uses the
supplied Subclasses raster for all three years. [Forest-nature
provenance](docs/methodology.md#forest-nature-provenance).

``` r
subclasses <- rast("Datasets/Subclasses.tif")
subclass_categories <- cats(subclasses)[[1]]
subclass_categories
skovnatur_id <- subclass_categories[[1]][subclass_categories[[2]] == "Skovnatur"]
stopifnot(length(skovnatur_id) == 1L)
```

For legacy reproduction we use the original processed agriculture
raster. The historical workflow documents 2021 Markblokke. The supplied
raster’s table gives `INT_AGG` and `PGR`, the code for permanent
grassland. The matched builds use the annual polygons and assign
agriculture to the accepted block types at Basemap cell centres. `LDP`
and `SOL` are outside the agricultural selection. [Markblokke
provenance](docs/methodology.md#markblokke).

``` r
legacy_agriculture <- rast("Datasets/Rast_markblokkort_Croped.tif")
legacy_categories <- cats(legacy_agriculture)[[1]]
legacy_categories
legacy_agriculture_ids <- legacy_categories[[1]][legacy_categories[[2]] %in% mark_types_included]
```

``` r
mark2018 <- mark_inventory(find_mark(2018), "MB_TYPE")
mark2021 <- mark_inventory(find_mark(2021), "MB_TYPE")
mark2024 <- mark_inventory(find_mark(2024), "MB_TYPE")

mark_types_included
mark2018
mark2021
mark2024
```

## 5. Try the historical rules on a small map

Take a 5.12 km wide window in central Jutland. Within it, use the three
source rasters to see how the original priority works. Align the two
categorical overlays to the Basemap grid using nearest neighbour. The
resulting logical masks indicate the cells eligible for forest nature
and agriculture.

``` r
sample_extent <- ext(557440, 562560, 6217440, 6222560)
basemap_tile <- crop(basemap03, sample_extent)
forest_tile <- project(subclasses, basemap_tile, method = "near")
agriculture_tile <- project(legacy_agriculture, basemap_tile, method = "near")
levels(forest_tile) <- NULL
levels(agriculture_tile) <- NULL

is_skovnatur <- forest_tile %in% skovnatur_id
is_agriculture <- agriculture_tile %in% legacy_agriculture_ids
plot(is_skovnatur, main = "Skovnatur on the Basemap03 grid")
```

Read just the cropped cells and look them up in the Basemap03 table.
Start from the fallback classes, then assign agriculture and eligible
nature in order so the higher-priority class wins. Leave sea, unmapped
areas and Germany outside the legacy domain. The national build uses the
same rules in blocks on disk.

``` r
nature_id <- match(vat03$nature_class, nature_classes)
fallback_id <- rep(12L, nrow(vat03))
fallback_id[vat03$C_19 >= 110000 & vat03$C_19 <= 160000] <- 10L
fallback_id[vat03$C_19 %in% c(311000L, 312000L)] <- 11L
fallback_id[vat03$C_19 %in% c(420000L, 800000L, 999999L)] <- NA_integer_

tile_rows <- match(values(basemap_tile, mat = FALSE), vat03$Value)
tile_nature <- nature_id[tile_rows]
tile_classes <- fallback_id[tile_rows]
inside <- !is.na(tile_classes)
eligible_nature <- tile_nature %in% 5:8 |
  (tile_nature %in% 1:4 & values(is_skovnatur, mat = FALSE) %in% 1L)
tile_classes[inside & values(is_agriculture, mat = FALSE) %in% 1L] <- 9L
tile_classes[inside & eligible_nature] <- tile_nature[inside & eligible_nature]
landuse_tile <- setValues(rast(basemap_tile), tile_classes)

plot(landuse_tile, main = "Legacy land-use classes in the test window")
freq(landuse_tile)
```

## 6. Reproduce the legacy map and build the matched maps

Run the legacy build first. It writes the national reproduction to
`FinalLayers/Legacy/`, including the legend, areas and validation. The
three matched builds then rasterize their annual Markblokke on the
Basemap grids, apply the same priority and generate the 12-class base
maps.

``` r
build_landuse("03", mode = "legacy")
```

``` r
build_landuse("03")
build_landuse("04", provisional = TRUE)
build_landuse("05", provisional = TRUE)
```

These national runs write results in blocks and reuse completed
checkpoints. Find progress in each build’s `stages.log` under
`Intermediates/`. Add `sample = TRUE` to the legacy call for a
checkpointed sample build, or `prepare_only = TRUE` to prepare the
source layers. Supply `subclasses = "path/to/Subclasses.tif"` for a
documented replacement forest overlay. Use `replace = TRUE` when you
intend to replace existing generated outputs. [Detailed build and
validation code](build_landuse.Rmd) · [Legacy reproduction and the
effect of matching 2018
Markblokke](docs/run_report.md#historical-reproduction).

## 7. Add mapped solar installations

Version 0.2.0 introduced `SolarPanels` (ID 13, colour `#6847A6`). The
rule assigns solar within the national domain wherever a mapped solar
installation overlaps classes 9–12.

| Reference year | Mapped solar source                                                                                                                                                                                                                                    |
|----------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 2018           | Basemap03 energy sublayer, `C_01=50990104` (Solar energy), stored raster value `509901040`. [Basemap03 technical report](https://dce2.au.dk/pub/TR159.pdf#page=36)                                                                                     |
| 2021           | Basemap04 solar sublayer, `C_01=50990104` (Technical area, Solar power), stored raster value `50990104`. [Basemap04 technical report](https://dce2.au.dk/pub/TR252.pdf#page=33)                                                                        |
| 2024           | Basemap05 detailed raster and annual Markblokke `MB_TYPE=SOL` polygons. [Basemap05 technical report](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf) · [Markblokke downloads](https://landbrugsgeodata.fvm.dk/) |

In 2024 we can see the solar candidates directly in the detailed VAT.
The first test identifies the primary technical solar category. The
second identifies the agricultural solar context. From the annual block
types, only the 2024 archive has `SOL` (96 blocks). The polygons can
include land around the panels. The build combines the sources and
counts overlapping coverage once.

``` r
technical_solar <- vat05$C_01 == 50990104 &
  normal_description(vat05$C_03) == "technical area, solar power"
block_solar <- vat05$C_06 == 61000800 &
  normal_description(vat05$C_08) == "field block, solar panels"
subset(vat05, technical_solar | block_solar, c(Value, Count, C_01, C_03, C_06, C_08))
subset(mark2024, types == "SOL")
```

``` r
build_solar_landuse("03")
build_solar_landuse("04", provisional = TRUE)
build_solar_landuse("05", provisional = TRUE)
```

These builds write the 13-class version 0.2.0 maps. Annual solar
differences reflect changes in mapped facilities and in the inputs used
to delineate them. [Solar source audit and changes by
year](docs/run_report.md#solar-edition-020).

## 8. Add inland water and fix the reporting footprint

`InlandWater` (ID 14) groups inland standing and flowing waters. The
2018 and 2021 maps use the `C_19` classes `411000` (Lake) and `412000`
(Stream). The 2024 map uses the `C_26` classes `108100` (Rivers),
`108200` (Canals, ditches and drains), `109101` (Lakes and ponds) and
`109201` (Artificial reservoirs). The annual water maps come from those
codes in the detailed VATs. [Basemap03 technical
report](https://dce2.au.dk/pub/TR159.pdf#page=43) · [Basemap04 technical
report](https://dce2.au.dk/pub/TR252.pdf#page=38) · [Basemap05 technical
report](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf).

``` r
aggregate05 <- vat_aggregate(vat05, "05")
water_rows05 <- aggregate05$aggregate_role == "Inland_freshwater"
unique(aggregate05[water_rows05, c("aggregate_code", "aggregate_description")])
```

All three outputs use Basemap05’s mapped Danish terrestrial and
inland-water footprint. It includes known terrestrial land with an
unassigned use (`C_26=100000`). Marine areas, coastal lagoons and
intertidal flats are outside it. We retain the native 10 m grids and
align this footprint to the older grids. The fixed area denominator
applies the 2024 shoreline and coastal rules to all three dates.

To see the last overlay on a real example, crop Basemap05 and the 2024
solar edition around Arresø. Use the reporting footprint to fill
unclassified cells with 12 (`Other`). Assign 14 where the water lookup
applies and the cell is outside ecological classes 1–8. Give cells
outside the footprint a missing value.

``` r
lake_centre <- project(vect(cbind(12.09, 55.98), crs = "EPSG:4326"), crs(basemap05))
lake_xy <- crds(lake_centre)[1, ]
lake_extent <- ext(lake_xy[1] + c(-2000, 2000), lake_xy[2] + c(-2000, 2000))
basemap05_tile <- crop(basemap05, lake_extent)

domain_rows05 <- aggregate05$aggregate_role != "Outside_domain" |
  aggregate05$aggregate_code %in% 100000L
tile_values05 <- values(basemap05_tile, mat = FALSE)
inside05 <- tile_values05 %in% vat05$Value[domain_rows05]
water05 <- tile_values05 %in% vat05$Value[water_rows05]

solar_folder05 <- "FinalLayers/v0.2.0/Basemap05"
if (!dir.exists(solar_folder05)) {
  solar_folder05 <- "FinalLayers/v0.2.0/Provisional/Basemap05"
}
solar_file05 <- file.path(solar_folder05, "Landuse_Denmark_Basemap05.tif")
solar_tile <- crop(rast(solar_file05), basemap05_tile)
stopifnot(compareGeom(basemap05_tile, solar_tile))

classes05 <- values(solar_tile, mat = FALSE)
classes05[inside05 & is.na(classes05)] <- 12L
classes05[inside05 & water05 & !(classes05 %in% 1:8)] <- 14L
classes05[!inside05] <- NA_integer_
final_tile <- setValues(rast(basemap05_tile), classes05)

plot(final_tile, main = "Inland water and other land uses around Arresø")
freq(final_tile)
```

``` r
build_inland_water("03")
build_inland_water("04", provisional = TRUE)
build_inland_water("05", provisional = TRUE)
```

The 14-class outputs go to `FinalLayers/v0.3.0/`. Each edition includes
`WaterSourceCategories.csv` for the detailed water lookup,
`WaterTransitions.csv` for assignments into InlandWater and
`CoverageChanges.csv` for the effect of fixing the boundary. Keep each
`.tif.aux.xml` with its TIFF to preserve GDAL category names.

## 9. Compare years and check the national outputs

We compare the three maps at 10 m on the Basemap03 comparison grid. The
comparison writes transition matrices, maps, class areas and solar and
water transition summaries. Run the base comparison as well to quantify
the effect of replacing the legacy agriculture layer. Add `solar = TRUE`
to compare the 13-class version 0.2.0 maps.

``` r
compare_landuse_series()
compare_landuse_series(water = TRUE)
```

For the 14-class comparison, the national summary gives counts,
hectares, square kilometres and percentages by class. Here we extract
the inland-water area from that table.

``` r
comparison_folder <- "FinalLayers/v0.3.0/Comparisons"
class_areas <- read.csv(file.path(comparison_folder, "NationalSummary.csv"))
subset(class_areas, class == "InlandWater", c(year, hectares, square_kilometres, percent))
```

The base builds validate each cell against the source VAT and both
aligned overlays. The solar and water editions validate each cell
against the preceding map, the added source masks and the applicable
footprint. The checks cover geometry, class IDs, missing cells inside
the footprint, populated cells outside it and class priority. [Run
results and validation](docs/run_report.md).

| Year | Status      | Domain (km²) | Nature (km²) | Solar (km²) | Inland water (km²) | Other (km²) | New Other (km²) | Priority mismatches |
|-----:|:------------|-------------:|-------------:|------------:|-------------------:|------------:|----------------:|--------------------:|
| 2018 | harmonised  |     42955.51 |      4042.59 |        7.30 |            1070.58 |     1479.75 |          682.83 |                   0 |
| 2021 | provisional |     42955.51 |      4074.25 |       12.08 |            1104.72 |     1406.73 |          690.52 |                   0 |
| 2024 | provisional |     42955.51 |      4251.48 |       20.53 |            1124.58 |     1611.70 |         1001.19 |                   0 |

<figure>
<img src="docs/figures/NationalMaps.png"
alt="National land-use classifications by reference year for the 14-class edition" />
<figcaption aria-hidden="true">National land-use classifications by
reference year for the 14-class edition</figcaption>
</figure>

The common footprint makes the area totals comparable. The shared forest
constraint, changes in source taxonomy and differences in agricultural
registration can still contribute to mapped transitions. See [temporal
methods](docs/methodology.md#spatial-and-temporal-comparison) and the
[national comparison
results](docs/run_report.md#inland-water-and-common-coverage-in-version-030).

## Citation and release

Cite version 0.3.0 using the authors and title in
[CITATION.cff](CITATION.cff). The derived land-use dataset is offered
under the [Creative Commons Attribution 4.0 International licence (CC BY
4.0)](https://creativecommons.org/licenses/by/4.0/) for the rights the
project can grant. The original R code and associated software
documentation use the [MIT License](LICENSE). See [scope and
attribution](LICENSE.md) and the [publication
checklist](docs/release_checklist.md).

The [Zenodo metadata draft](docs/zenodo_metadata.json) contains the
dataset description, licence, author order and source citations. After
building and comparing the three maps, this chunk assembles an internal
release draft with a SHA-256 manifest.

``` r
stage_landuse_release(out = "FinalLayers/ReleaseDraft-v0.3.0")
```
