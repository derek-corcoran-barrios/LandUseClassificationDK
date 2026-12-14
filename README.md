
<!-- README.md is generated from README.Rmd. -->

# LandUseClassificationDK: Harmonised terrestrial nature and land-use classification for Denmark

**Derek Corcoran · Pil Birkefeldt Møller Pedersen · Signe Normand**

Development version 0.3.0 adds inland water and a common Danish
reporting footprint to the 10 m series for Basemap03 (2018), Basemap04
(2021) and Basemap05 (2024). The 2021 and 2024 ecological crosswalks are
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
|   1 | ForestDryPoor |   8 | OpenWetRich      |
|   2 | ForestWetPoor |   9 | Agriculture      |
|   3 | ForestDryRich |  10 | Urban            |
|   4 | ForestWetRich |  11 | ProductionForest |
|   5 | OpenDryPoor   |  12 | Other            |
|   6 | OpenWetPoor   |  13 | SolarPanels      |
|   7 | OpenDryRich   |  14 | InlandWater      |

**Nature \> InlandWater \> SolarPanels \> Agriculture \> Urban \>
ProductionForest \> Other** is the v0.3.0 priority hierarchy.
ProductionForest is a proxy for mapped forest outside the ecological
nature classes after the higher-priority layers have been applied.
`Other` combines the remaining land uses and cells with an unassigned
use inside the fixed footprint.

## Inland water and national coverage

The blue `InlandWater` class uses ID 14. It groups mapped inland
standing and flowing waters. The older maps use `C_19` classes `411000`
(Lake) and `412000` (Stream). Basemap05 uses `C_26` classes `108100`
(Rivers), `108200` (Canals, ditches and drains), `109101` (Lakes and
ponds) and `109201` (Artificial reservoirs). The footprint follows the
final Basemap aggregate in each year. [Basemap03 technical
report](https://dce2.au.dk/pub/TR159.pdf#page=43) · [Basemap04 technical
report](https://dce2.au.dk/pub/TR252.pdf#page=38) · [Basemap05 technical
report](https://dce.au.dk/fileadmin/dce.au.dk/Udgivelser/Tekniske_rapporter_350-400/TR363.pdf).

All three maps use Basemap05’s mapped Danish terrestrial and
inland-water footprint as a common reporting boundary. It includes known
terrestrial land with an unassigned use (`C_26=100000`). Marine areas,
coastal lagoons and intertidal flats are outside this boundary. The
earlier Basemap grids are retained at 10 m. Cells inside the boundary
without a usable annual classification become `Other`, unless the year’s
detailed source identifies inland water. The fixed reference gives all
three maps a common area denominator. The 2024 shoreline and coastal
rules therefore apply to the historical maps in this edition.

| Year | Status      | Domain (km²) | Inland water (km²) | Other (km²) | Area filled as Other (km²) |
|-----:|:------------|-------------:|-------------------:|------------:|---------------------------:|
| 2018 | harmonised  |     42955.51 |            1070.58 |     1479.75 |                     682.83 |
| 2021 | provisional |     42955.51 |            1104.72 |     1406.73 |                     690.52 |
| 2024 | provisional |     42955.51 |            1124.58 |     1611.70 |                    1001.19 |

## Solar panels in version 0.2.0

Version 0.2.0 introduced `SolarPanels` (ID 13, colour `#6847A6`). The
rule assigns solar within the national domain wherever a mapped solar
installation overlaps classes 9–12. Version 0.3.0 carries it forward
with the fixed footprint and inland-water class.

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

### 3. Add solar panels and inland water

After the national builds complete, run these lines in the RStudio
**Console**. If your source data were downloaded with version 0.1.0,
rerun `download_landuse_inputs()` to extract the two dedicated solar
sublayers from the existing archives.

``` r
build_solar_landuse("03")
build_solar_landuse("04", provisional = TRUE)
build_solar_landuse("05", provisional = TRUE)

build_inland_water("03")
build_inland_water("04", provisional = TRUE)
build_inland_water("05", provisional = TRUE)
compare_landuse_series(water = TRUE)
```

The 14-class maps and comparisons are saved in `FinalLayers/v0.3.0/`.
Each map includes `WaterSourceCategories.csv` for the detailed water
lookup, `WaterTransitions.csv` for assignments into InlandWater and
`CoverageChanges.csv` for the effect of fixing the boundary. The
comparison folder contains temporal transition matrices, maps, class
areas and solar and water transition summaries. Use
`compare_landuse_series(solar = TRUE)` for the v0.2.0 series or
`compare_landuse_series()` for the 12-class series. Open `README.Rmd`
and click **Knit** to regenerate this README.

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

The base builds validate each cell against the source VAT and both
aligned overlays. Later editions compare each cell of the completed map
with the preceding validated map, the added source masks and the
applicable domain. These checks cover geometry, class IDs, missing cells
inside the domain, cells populated outside it and class priority. Keep
the `.tif.aux.xml` with the TIFF to preserve GDAL category names.

Temporal transition matrices use the Basemap03 comparison grid. Versions
through 0.2.0 report coverage differences separately. Version 0.3.0 uses
the same fixed domain in every map. The common forest constraint,
differences in source taxonomy and changes in agricultural registration
can affect mapped transitions on that domain. [Temporal
methods](docs/methodology.md#spatial-and-temporal-comparison).

## Citation and release

Use the authors, title and development version in
[CITATION.cff](CITATION.cff). The [Zenodo metadata
draft](docs/zenodo_metadata.json) records the intended dataset
description and source links. The project software uses the [MIT
License](LICENSE). See [dataset rights](LICENSE.md) and [publication
requirements](docs/release_checklist.md) for the permissions that govern
the map data and expert tables.
