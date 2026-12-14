# Generated classifications

- `Legacy/` preserves the historical Basemap03 build with the original supplementary rasters.
- `Basemap03/` uses the official 2018 Markblokke archive.
- `Provisional/Basemap04/` and `Provisional/Basemap05/` contain the 2021 and 2024 evaluation builds. The publication-candidate directories `Basemap04/` and `Basemap05/` require reviewed crosswalks.
- `Samples/` contains the small validation runs.
- `Comparisons/` contains transition matrices, disagreements, summary tables and maps.
- `v0.2.0/` contains the 13-class solar edition. Each map's `SolarTransitions.csv` shows how much area moved from each 12-class category into SolarPanels. The 2021 and 2024 maps remain under `Provisional/`. The edition has its own `Comparisons/` folder.
- `v0.3.0/` contains the 14-class edition with InlandWater and a common Danish land and inland-water footprint. `CoverageChanges.csv` records the effect of fixing the boundary for each year. The 2021 and 2024 maps remain under `Provisional/`.

Each completed national output has a GeoTIFF, category sidecar, matching legend, area statistics, validation, metadata, input provenance and build report. Keep the sidecar with the TIFF when sharing an authorized release. Outputs are excluded from Git.
