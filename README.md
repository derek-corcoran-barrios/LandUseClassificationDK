
<!-- README.md is generated from README.Rmd. -->

# LandUseClassificationDK: Harmonised terrestrial nature and land-use classification for Denmark

**Derek Corcoran · Pil Birkefeldt Møller Pedersen · Signe Normand**

Development version 0.2.0 adds a separate solar panels class to the 10 m
Denmark land-use series for Basemap03 (2018), Basemap04 (2021) and
Basemap05 (2024). The 2021 and 2024 ecological crosswalks are
provisional until expert review. The common forest-nature overlay
represents mixed source dates in all three maps.

## Definition of nature

Signe Normand’s May 2023 Basemap03 assessment assigns open or forest
vegetation, dry or wet conditions, and nutrient-poor or nutrient-rich
conditions. `Both` was consolidated into `Rich` in the historical
analysis. The workflow retains that consolidation. Open nature uses the
Basemap ecological classification. Forest nature also requires
`Skovnatur` from the supplied Subclasses raster. See [the methods and
excluded-habitat appendix](docs/methodology.md).

|  ID | Class         |  ID | Class            |
|----:|---------------|----:|------------------|
|   1 | ForestDryPoor |   7 | OpenDryRich      |
|   2 | ForestWetPoor |   8 | OpenWetRich      |
|   3 | ForestDryRich |   9 | Agriculture      |
|   4 | ForestWetRich |  10 | Urban            |
|   5 | OpenDryPoor   |  11 | ProductionForest |
|   6 | OpenWetPoor   |  12 | Other            |

**Nature \> Agriculture \> Urban \> ProductionForest \> Other** is the
priority hierarchy for the 12-class base maps. The domain mask excludes
sea, unmapped categories and foreign coverage where identified in the
source. Inland freshwater remains in the domain and outside the
ecological classes. ProductionForest is an operational proxy for mapped
forest left after higher-priority assignments.

## Solar panels in version 0.2.0

The new class uses ID `13`, label `SolarPanels` and colour `#6847A6`.
The updated hierarchy is **Nature \> SolarPanels \> Agriculture \> Urban
\> ProductionForest \> Other**. The rule assigns solar within the
national domain wherever a mapped solar installation overlaps classes
9–12. It preserves the eight ecological nature classes and the original
class IDs.

| Reference year | Mapped solar source                                                                                                                                                                                                                                                                                                                                                                              |
|----------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 2018           | Basemap03 energy sublayer, `C_01=50990104` (Solar energy), stored raster value `509901040`. [Basemap03 technical report](https://dce2.au.dk/pub/TR159.pdf#page=36)                                                                                                                                                                                                                               |
| 2021           | Basemap04 solar sublayer, `C_01=50990104` (Technical area, Solar power), stored raster value `50990104`. [Basemap04 technical report](https://dce2.au.dk/pub/TR252.pdf#page=33)                                                                                                                                                                                                                  |
| 2024           | Basemap05 detailed raster with primary `C_01=50990104` (Technical area, Solar power) or agricultural context `C_06=61000800` (Field block, solar panels), combined with annual Markblokke `MB_TYPE=SOL` polygons. [Basemap05 technical report](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf) · [Markblokke downloads](https://landbrugsgeodata.fvm.dk/) |

SolarPanels represents mapped ground-based facilities. Of the three
Markblokke archives, only 2024 contains `SOL` (96 field blocks). Those
blocks can include land around the panels. The workflow rasterizes them
at the centres of Basemap cells and counts shared source coverage once.
Annual differences reflect changes in mapped facilities and in the
inputs used to delineate them. The 2021 solar layer and base map use
equivalent ETRS89 / UTM zone 32N definitions and coincident grids, so
coordinates are used directly.

| Year | Status      | Hectares | Square kilometres |
|-----:|:------------|---------:|------------------:|
| 2018 | harmonised  |   730.00 |              7.30 |
| 2021 | provisional |  1208.46 |             12.08 |
| 2024 | provisional |  2055.93 |             20.56 |

## Sources and reference years

| Detailed source | Reference year | Markblokke archive | Documentation                                                                                                                                                       |
|-----------------|---------------:|-------------------:|---------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Basemap03       |           2018 |               2018 | [Levin (2019), DCE 159](https://dce2.au.dk/pub/TR159.pdf)                                                                                                           |
| Basemap04       |           2021 |               2021 | [Levin (2022), DCE 252](https://dce2.au.dk/pub/TR252.pdf)                                                                                                           |
| Basemap05 v2    |           2024 |               2024 | [Levin (2025), DCE 363](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf) · [Zenodo data](https://zenodo.org/records/22197260) |

Aarhus University confirms the three Basemap reference years. The
official Markblokke portal provides each matching annual archive. This
project uses the detailed `lu_01` rasters and associated value-attribute
tables (VATs). Source URLs, citations, release information, retrieval
dates, archive checksums and rights status are recorded in [the source
manifest](docs/source_manifest.csv). [Aarhus University Basemap
portal](https://envs.au.dk/om-instituttet-1/faglige-omraader/samfund-miljoe-og-ressourcer/arealanvendelse-og-gis/basemap)
· [Official Markblokke downloads](https://landbrugsgeodata.fvm.dk/).

The legacy raster uses the supplied agriculture mask. The historical
workflow documents Markblokke 2021 and identifies `INT_AGG` and `PGR`
(permanent grassland) as its two classes. The annual vectors preserve
`OMD`, `PGR`, `ING`, `PAF`, `MIX` and `VKS` as agriculture. The
agricultural mask excludes `LDP` and `SOL`. The forest overlay’s
`Skovnatur` value is read from the supplied category table. In the
supplied file it is 3. See [input preparation and
provenance](docs/methodology.md#markblokke).

## Reclassification and review

The full expert table matches all 1,606 Basemap03 VAT rows by value,
count and source object code. The shorter table has 185 selected rows.
It would reinstate 11 full-table exclusions after consolidation of
`Both` to `Rich`. The original decisions are preserved. [Crosswalk
guide](Crosswalks/README.md).

Basemap04 retains the earlier aggregate meanings. Basemap05 uses a new
classification and moves the final aggregate to `C_26`. The review files
compare semantic source codes and descriptions, secondary source
context, and edition-specific aggregate roles. Probable matches and
unresolved cells remain visible. In provisional runs, unresolved cells
proceed to the lower-priority classes under the original hierarchy.

## Run the workflow in RStudio

Extract the project to a local folder and open
`LandUseClassificationDK.Rproj` in RStudio Desktop. Use a current 64-bit
version of R. RStudio supplies Pandoc for the build reports. On Windows,
use a drive that supports large files, such as NTFS. The archives occupy
about 4.2 GiB and the extracted Basemap05 raster alone is about 6.8 GiB.
Allow additional space for intermediate and final rasters. [Verified
software versions](docs/software_versions.csv) · [Pandoc in
RStudio](https://rmarkdown.rstudio.com/docs/reference/find_pandoc.html).

### 1. Prepare the inputs

Paste these lines into the **Console** in RStudio. Run them in order.

``` r
source("run_landuse.R")
install_landuse_packages()
download_landuse_inputs()
prepare_landuse_crosswalks()
```

The first line loads the project functions. Downloads and extraction run
through R packages. The download step fetches the three Basemap editions
and their matching Markblokke archives, verifies their checksums and
reuses validated files. If a download is interrupted, run
`download_landuse_inputs()` again. To start with 2018 alone, use
`download_landuse_inputs("03")` and `prepare_landuse_crosswalks("03")`.
The supplementary rasters and their category metadata go in
[`Datasets/`](Datasets/README.md).

### 2. Try a small build, then make the national maps

Run the first line on its own. It creates a 512 × 512-cell test in
`FinalLayers/Samples/Legacy`. Once that completes, run the four national
builds one at a time.

``` r
build_landuse("03", mode = "legacy", sample = TRUE)

build_landuse("03", mode = "legacy")
build_landuse("03")
build_landuse("04", provisional = TRUE)
build_landuse("05", provisional = TRUE)
```

The countrywide builds can take several minutes per stage. The workflow
resumes from completed checkpoints. Progress is written to each build’s
`stages.log` under `Intermediates/`. To stop after preparing the source
layers, add `prepare_only = TRUE`. Set `replace = TRUE` when you intend
to replace an earlier generated raster. Use
`subclasses = "path/to/Subclasses.tif"` to choose another forest
overlay. To build publication candidates for Basemap04 and Basemap05,
save a reviewed `<edition>_approved.csv` as described in the [crosswalk
guide](Crosswalks/README.md), then run the build with
`provisional = FALSE`.

### 3. Make the solar edition, comparisons and figures

After the national builds complete, run these lines in the RStudio
**Console**. If your source data were downloaded with version 0.1.0,
rerun `download_landuse_inputs()` to extract the two dedicated solar
sublayers from the existing archives.

``` r
build_solar_landuse("03")
build_solar_landuse("04", provisional = TRUE)
build_solar_landuse("05", provisional = TRUE)
compare_landuse_series(solar = TRUE)
```

The maps and transition matrices are saved in `FinalLayers/v0.2.0/`.
Each map includes a `SourceAudit.csv` with the source footprint and any
overlap with nature or the domain boundary. Its `SolarTransitions.csv`
shows how much area was reassigned from each 12-class category. The
comparisons include `SolarTemporalChanges.csv`, which summarises mapped
solar gains, losses and persistence on common coverage. To regenerate
the original comparison series, run `compare_landuse_series()`. To
regenerate this README, open `README.Rmd` and click **Knit** in RStudio.

## National maps, areas and validation

See [the national build report](docs/run_report.md) for the 12-class
reproduction and temporal comparison results. The table and national map
below document those base maps.

| Build            | Domain (km²) | Nature (km²) | Agriculture (km²) | Priority mismatches |
|:-----------------|-------------:|-------------:|------------------:|--------------------:|
| Basemap03 legacy |     42387.77 |      4054.14 |          25104.02 |                   0 |
| 2018 matched     |     42387.77 |      4054.14 |          25796.14 |                   0 |
| 2021 provisional |     42405.77 |      4094.63 |          25594.00 |                   0 |
| 2024 provisional |     41954.32 |      4251.48 |          24953.73 |                   0 |

<figure>
<img src="docs/figures/NationalMaps.png"
alt="National land-use classifications by reference year" />
<figcaption aria-hidden="true">National land-use classifications by
reference year</figcaption>
</figure>

Validation compares the assigned class cell by cell with a calculation
from the source VAT and both aligned overlays. It checks geometry, class
IDs, cells missing inside the domain, cells populated outside the domain
and the priority hierarchy. The completed COG is opened again to verify
its layout, categories and colour table. Keep the `.tif.aux.xml` with
the TIFF to preserve GDAL category names.

Temporal transition matrices use the Basemap03 comparison grid and
separate cells classified in just one edition from the common-domain
analysis. Native area totals reflect each edition’s own domain. The
common forest constraint, the broader marine coverage of Basemap05, the
changed aggregate taxonomy and changes in agricultural registration can
all affect mapped differences. [Temporal
methods](docs/methodology.md#spatial-and-temporal-comparison).

## Citation and release

Use the authors, title and development version in
[CITATION.cff](CITATION.cff). The [Zenodo metadata
draft](docs/zenodo_metadata.json) records the intended dataset
description and source links. The project software uses the [MIT
License](LICENSE). See [dataset rights](LICENSE.md) and [publication
requirements](docs/release_checklist.md) for the permissions that govern
the map data and expert tables.
