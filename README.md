# LandUseClassificationDK: Harmonised terrestrial nature and land-use classification for Denmark

**Derek Corcoran · Signe Normand · Pil Birkefeldt Møller Pedersen**

Development draft (v0.1.0). This repository documents the data and R workflow for a national 10 × 10 m land-use and land-cover classification for Denmark. The planned series is based on Basemap03 (2018), Basemap04 (2021) and Basemap05 (2024), using a common legend and independently reviewed version-specific mappings. Final maps will be published after validation and approval; no DOI has been assigned.

## Definition of nature

Existing nature is defined by the May 2023 expert reclassification of Basemap03 by Signe Normand. Eight terrestrial nature types combine vegetation structure (open or forested), hydrology (dry or wet) and nutrient availability (poor or rich). Forest nature is distinguished from production forest by the supplementary `Skovnatur` classification. The definition is operational rather than exhaustive: freshwater, some coastal and rocky habitats, scrub, transition mires and other ambiguous or excluded habitats are not explicitly represented as nature. Exclusion does not imply absence of biodiversity value. See [methodology and appendix](docs/methodology.md).

## Software, packages and helper functions

The R workflow uses `terra`, `foreign`, `dplyr`, `readr`, `stringr`, `tibble`, `knitr`, `digest` and `rmarkdown`. Install dependencies and Pandoc before running. The executable analysis is in `build_landuse.Rmd`; it preserves the original classification hierarchy and restartable raster checkpoints.

## Input data and spatial template

| Source | Reference year | Download / location |
|---|---:|---|
| Basemap03 | 2018 | `Datasets/Basemap03/` (official GeoTIFF archive) |
| Basemap04 | 2021 | `Datasets/Basemap04/` (official GeoTIFF archive) |
| Basemap05 | 2024 | `Datasets/Basemap05/` (pinned Zenodo GeoTIFF archive) |
| Expert lookup | May 2023 | `Datasets/Basemap_all_cat_reclass_SN_05_2023.csv` |
| Forest-nature overlay | Confirm vintage | **`Datasets/Subclasses.tif`**, plus `.tif.aux.xml` and `.tfw` |
| Agriculture overlay | Specify vintage | `Datasets/Rast_markblokkort_Croped.tif` with sidecars, or official Markblokke vector |

Each detailed Basemap raster is its own spatial template. The value attribute table (VAT) is required. The pipeline uses nearest-neighbour categorical alignment; excludes sea, unmapped land and Germany via the Basemap aggregation codes; and retains inland water as Other unless a higher-priority overlay applies. No separate national boundary is needed. The missing Subclasses TIFF must be recovered from the original data store; no verified independent download is known. Its labels must include `Skovnatur`. For exact historical replication use the original processed agriculture raster; its vintage has not been confirmed. Markblokke years below are proposed contemporaneous inputs, not evidence of the original vintage.

## Download and prepare the source data

Run commands from the repository root:

```sh
Rscript scripts/install_packages.R
Rscript scripts/download_inputs.R 03 2018
Rscript scripts/download_inputs.R 04 2021
Rscript scripts/download_inputs.R 05 2024
```

The second argument (Markblokke year) is optional. Basemap downloads are cached; Basemap05 is pinned to record 22197260 with its published MD5. Inspect the extracted file lists. If the detailed raster or VAT naming differs, set `BASEMAP_TIF` and `BASEMAP_VAT` to their actual paths. Do not use an aggregated map. Add `Subclasses.tif` and its sidecars to `Datasets/` before building.

## Reclassification and legend

| ID | Class |
|---:|---|
| 1 | ForestDryPoor |
| 2 | ForestWetPoor |
| 3 | ForestDryRich |
| 4 | ForestWetRich |
| 5 | OpenDryPoor |
| 6 | OpenWetPoor |
| 7 | OpenDryRich |
| 8 | OpenWetRich |
| 9 | Agriculture |
| 10 | Urban |
| 11 | ProductionForest |
| 12 | Other |

Priority: **Nature > Agriculture > Urban > ProductionForest > Other**. The production forest class is a proxy, not a verified management inventory. See the detailed rules in [docs/methodology.md](docs/methodology.md).

## Reproduce the maps

```sh
# Basemap03 with original agriculture overlay
Rscript scripts/build.R 03 Datasets/Rast_markblokkort_Croped.tif
# Generate crosswalk proposals for review before building newer versions
Rscript scripts/prepare_crosswalk.R 04
Rscript scripts/prepare_crosswalk.R 05
```

For newer versions, review every row in `Crosswalks/Basemap04_review.csv` and `Basemap05_review.csv`, verify the meaning of C_19 aggregation codes, fill missing/conflicting classes, and save as `Basemap04_approved.csv` and `Basemap05_approved.csv` with `reviewed=TRUE` on approved rows. The build refuses an incomplete or mismatching crosswalk. C_01 exact matches are suggestions only. If VAT schemas differ, normalization must be documented. Use the actual path of each downloaded Markblokke vector, or a confirmed raster. Example commands using shell variables for real paths:

```sh
Rscript scripts/build.R 04 "$MARKBLOKKE_2021_PATH"
Rscript scripts/build.R 05 "$MARKBLOKKE_2024_PATH"
```

The optional third argument selects an alternative, explicitly dated Subclasses raster. If the same Subclasses is used for all dates, the products are not historical snapshots of forest status. Checkpoint and output directories are separate by Basemap version; avoid concurrent runs of the same version.

## Final layers and validation

The workflow produces `FinalLayers/Basemap03/Landuse_Denmark_Basemap03.tif` and analogous paths for 04 and 05. Each folder includes the legend, validation and source-overlap audits, per-class area, crosswalk used, source file hashes, build parameters and session info. Before release, compare Basemap03 with the original raster, confirm all new crosswalks, inspect domain coverage and overlays, and document actual dates and source hashes. The present draft has not been run on the national inputs; 04 and 05 are planned extensions, not validated datasets.

## Citation and data sources

If you use this repository, cite it using [CITATION.cff](CITATION.cff). The planned Zenodo release will include final layers, versioned lookup tables, documentation and reproducible code. See [release checklist](docs/release_checklist.md).

- Levin, G. (2019). *Basemap03*. DCE Technical Report 159. https://dce2.au.dk/pub/TR159.pdf
- Levin, G. (2022). *Basemap04*. DCE Technical Report 252. https://dce2.au.dk/pub/TR252.pdf
- Levin, G. (2025). *Basemap05*. DCE Technical Report 363. https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf. Source GeoTIFF archive: https://doi.org/10.5281/zenodo.22197260
- Official Markblokke archives: https://landbrugsgeodata.fvm.dk/

Basemap is compiled by Aarhus University for Statistics Denmark; cite the relevant technical report. The maps are not legally binding. See [rights and release status](LICENSE.md). Confirm coauthor approval, affiliations, licensing and redistribution permissions before making a public release.
