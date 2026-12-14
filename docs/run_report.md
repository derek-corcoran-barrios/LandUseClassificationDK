# National build report

The three official Basemap and three annual Markblokke archives were retrieved and validated on 4 December 2026. The archive hashes are recorded in the [source manifest](source_manifest.csv). The six Markblokke agriculture types preserve the original overlay rule. The 2024 archive also contains a solar code that remains excluded from agriculture.

## National outputs

All four builds passed checks for native geometry, class IDs, categorical metadata, area conservation, missing inland cells, cells populated outside the domain and the priority hierarchy. The number of classified cells in each raster equals the sum of its in-domain VAT counts. The maps are 10 m losslessly compressed Cloud Optimized GeoTIFFs with a shared legend and colour palette.

| Build | Domain (km²) | Terrestrial nature (km²) | Agriculture (km²) |
|---|---:|---:|---:|
| 2018 legacy | 42,387.77 | 4,054.14 | 25,104.02 |
| 2018 matched | 42,387.77 | 4,054.14 | 25,796.14 |
| 2021 provisional | 42,405.77 | 4,094.63 | 25,594.00 |
| 2024 provisional | 41,954.32 | 4,251.48 | 24,953.73 |

[All class areas](national_summary.csv) · [National maps](figures/NationalMaps.png)

## Historical reproduction

The reproduced Basemap03 legacy map matches the original national classification on all **423,877,736** classified cells at 10 m. No cells differed in coverage or class. Reference TIFF MD5 `d2a066a74e2a965f5ad403a37aac27ba` identifies the historical output used in the test. The confusion matrix is diagonal and all class-area differences are zero. The classified domain covers **42,387.77 km²**, of which **4,054.14 km²** is ecological nature and **25,104.02 km²** is agriculture. The independent priority and domain validation reported zero mismatches.

## Effect of matching the 2018 agriculture overlay

Changing from the supplied historical agriculture mask to the official 2018 Markblokke polygons changed **10,311,897 cells (1,031.19 km²)** on the identical Basemap03 domain. Mapped agriculture increased by **692.12 km²**. The largest transition was Other to Agriculture (**677.52 km²**). Every changed cell entered or left Agriculture. All eight nature classes retained exactly the same cells. This isolates the effect of replacing the agricultural overlay and shows how the priority hierarchy limits the changes.

## First temporal comparison

The 2018 and 2021 maps agreed on **97.64%** of their common domain. **997.71 km²** changed class on that domain. Separately, **155.41 km²** were classified only in 2018 and **173.40 km²** only in 2021. The native agriculture decrease was **202.14 km²**, of which **127.26 km²** was visible on common coverage. The remainder depends on coverage. Among the largest common-domain transitions were Agriculture to ProductionForest (98.05 km²) and Other to Urban (95.68 km²). Their interpretation must account for the new annual Markblokke layer and Basemap04's changed road and source-object taxonomy.

## Temporal transition summary

| Editions | Agreement on common domain | Changed class on common domain (km²) | Classified only in first edition (km²) | Classified only in second edition (km²) |
|---|---:|---:|---:|---:|
| 2018–2021 | 97.64% | 997.71 | 155.41 | 173.40 |
| 2021–2024 | 96.75% | 1,359.45 | 563.83 | 112.39 |
| 2018–2024 | 95.18% | 2,012.51 | 641.24 | 207.79 |

The counts were made on the Basemap03 comparison grid. The older sources share a 36,828 × 45,995-cell grid. Basemap05 has a 43,091 × 83,342-cell native grid that includes extensive marine coverage. At 10 m nearest-neighbour resolution, all classified 2024 cells are represented on the common comparison grid. This reflects the provisional national domain applied here.

## Interpreting differences involving Basemap05

The 2018 and 2024 maps agreed on **95.18%** of their common domain. **2,012.51 km²** changed class on that domain. Separately, **641.24 km²** were classified only in 2018 and **207.79 km²** only in 2024. The largest common-domain transition was Agriculture to ProductionForest (222.39 km²), a residual forest class rather than a verified conversion to managed forest.

The detailed source rows explain several large ecological shifts. The area available as a `ForestDryRich` candidate increased from 65.11 to 138.92 km² before the shared forest-nature constraint. Mapped Asperulo-Fagetum beech forest increased from 31.44 to 94.22 km² and the mapped oak or oak–hornbeam category increased from 6.20 to 23.66 km². The same candidate definitions produce a mapped `ForestDryRich` increase of about 60.31 km² after `Skovnatur`. `OpenDryRich` fell mainly because the two dry-meadow source codes retained in that class declined from 61.09 to 8.40 km² together. The largest increases for `OpenWetPoor` were humid dune slacks and Northern Atlantic wet heath. These patterns are consistent with changes in habitat delineation or source inputs. They do not establish ecological conversions in the field.

Accepted Markblokke polygons report 2.753 million ha in 2018, 2.735 million ha in 2021 and 2.673 million ha in 2024 before rasterization and priority overlays. The `ING` category alone fell from about 61,583 to 21,464 ha between 2018 and 2024. These administrative areas provide context for the agriculture differences, with polygon overlap, revised field blocks and higher-priority nature all affecting the final raster.

## Solar edition 0.2.0

The solar edition assigns SolarPanels (13) on the same national grids as the 12-class base maps documented above. Mapped solar facilities cover 730.00 ha in 2018, 1,208.46 ha in 2021 and 2,055.93 ha in 2024. The native-grid increase is 478.46 ha from 2018 to 2021 and 847.47 ha from 2021 to 2024.

| Year | SolarPanels (ha) | From Agriculture (ha) | From Urban (ha) | From ProductionForest (ha) | From Other (ha) |
|---|---:|---:|---:|---:|---:|
| 2018 | 730.00 | 399.35 | 320.00 | 0.00 | 10.65 |
| 2021 (provisional) | 1,208.46 | 806.38 | 376.12 | 0.00 | 25.96 |
| 2024 (provisional) | 2,055.93 | 208.40 | 689.72 | 0.50 | 1,157.31 |

These are transfers from the 12-class map of the same year. The solar rule retained 4.36 ha of ecological nature within the source footprint in 2018, 6.20 ha in 2021 and 6.10 ha in 2024. The 2024 field blocks also overlapped 0.09 ha outside the national domain, which remained excluded.

The explicit Basemap05 cells contributed 881.32 ha of the 2024 solar class. They shared 23.05 ha with Markblokke `SOL`. After removing that overlap and applying the domain and nature rules, Markblokke added 1,174.61 ha. Of that added area, 1,157.31 ha carried the class Other on the 2024 base map. The added field-block source is a major driver of the higher 2024 estimate, and its footprints can include land around the installations. [Solar source definitions](../README.md#7-add-mapped-solar-installations).

On the Basemap03 comparison grid, the solar transitions below use the cells classified in both years. `SolarTemporalChanges.csv` also reports coverage changes separately.

| Editions | Remained solar (ha) | Entered SolarPanels (ha) | Left SolarPanels (ha) | Net change on common coverage (ha) |
|---|---:|---:|---:|---:|
| 2018–2021 | 692.08 | 497.66 | 37.52 | +460.14 |
| 2021–2024 | 621.97 | 1,410.56 | 582.85 | +827.71 |
| 2018–2024 | 418.11 | 1,606.98 | 307.58 | +1,299.40 |

Between 2021 and 2024, 1,342.41 ha moved from Agriculture to SolarPanels and 530.75 ha moved from SolarPanels to Agriculture. Both directions are changes in mapped classes. The switch from a dedicated Basemap04 layer to Basemap05 object codes plus Markblokke field-block registration changes which sites the workflow can identify.

## Inland water and common coverage in version 0.3.0

The 14-class edition uses the Basemap05 land and inland-water footprint for all three years. It covers **429,555,144 cells at 10 m**, or **42,955.51 km²**. The previously unassigned terrestrial cells and any other gaps in the annual classification inside this footprint enter Other, unless annual Basemap evidence identifies inland water. The same 2024 coastline and coastal-water exclusions apply across the series.

| Edition | InlandWater (km²) | Other (km²) | Previous coverage gaps filled as Other (km²) |
|---|---:|---:|---:|
| 2018 | 1,070.58 | 1,479.75 | 682.83 |
| 2021 (provisional) | 1,104.72 | 1,406.73 | 690.52 |
| 2024 (provisional) | 1,124.58 | 1,611.70 | 1,001.19 |

The edition separates mapped inland standing and flowing waters. Water takes priority over overlapping agriculture, urban land, solar panels and production forest. In the 2018 and 2021 maps, 210.81 km² and 219.09 km² respectively moved from the same year's Agriculture class to InlandWater. These are differences between classification rules applied to the same year. `WaterTransitions.csv` records these reassigned cells by previous class. [Inland water and source coverage](../README.md#8-add-inland-water-and-fix-the-reporting-footprint).

The transition matrices for 2018–2021, 2021–2024 and 2018–2024 each cover all **429,555,144** reference cells. Each pair has zero one-sided coverage differences. `CoverageChanges.csv` records the change from each year's original reporting boundary.

## Review and publication

The full expert table and the supplied land-use hierarchy remain the reference. The transfer applies the documented bog woodland and alluvial forest source-code aliases. The remaining ecological and domain choices are recorded in [the expert-review issue](https://github.com/derek-corcoran-barrios/LandUseClassificationDK/issues/1). Until review, Basemap04 and Basemap05 are provisional. The [release checklist](release_checklist.md) records rights and deposit requirements. The local metadata draft contains no assigned DOI.
