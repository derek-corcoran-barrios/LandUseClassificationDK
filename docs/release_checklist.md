# GitHub and Zenodo release preparation

The local release structure holds the metadata draft and identifies the future payload. Use CC BY 4.0 for the derived dataset and MIT for the original software and associated software documentation. Zenodo assigns the DOI when the deposit is published. [Licence scope and attribution](../LICENSE.md).

In the RStudio Console, run `source("run_landuse.R")` and then `stage_landuse_release()` to assemble the version 0.3.0 internal payload and SHA-256 manifest. Supply an output folder with `out` if a draft already exists. The draft keeps provisional products labelled and leaves original source files with their providers.

## Zenodo draft

Use the [metadata draft](zenodo_metadata.json) to populate a **Dataset** record after the publication requirements below are met. Enter **0.3.0** as the version and **Denmark** as the spatial coverage. The reference years are 2018, 2021 and 2024. The DOI and publication date are set at deposit. If LandUseClassificationDK already has a published record, use **New version** on that record. [Create a Zenodo draft](https://help.zenodo.org/docs/deposit/create-new-upload/) · [Zenodo versioning](https://help.zenodo.org/docs/deposit/manage-versions/).

Use the dataset ZIP for the map deposit. The national GeoTIFFs, legends, validation and comparisons are assembled locally outside Git. Keep the filenames and category sidecars together inside the archive. [Zenodo file preparation](https://help.zenodo.org/docs/deposit/manage-files/).

## Proposed deposit files

- `Basemap03/`, `Basemap04/`, `Basemap05/` with each categorical TIFF, its TIFF auxiliary XML, legend, class areas, water and solar source and transition tables, fixed-footprint coverage report, metadata, validation and input provenance.
- `Legacy/` with the reproduced raster, legend, provenance and agreement report, subject to derived-data rights.
- `Comparisons/` with transition matrices, maps, class-area summaries and a description of the common grid and coverage.
- Reviewed edition crosswalks, classification methods and source attribution. Include the expert source tables only after the authors approve redistribution.
- README, R Markdown build, R scripts, software versions, MIT software license, CC BY 4.0 dataset notice, citation and a manifest of deposit files and checksums.

## Publication requirements

- Have Signe and Pil confirm the Basemap04 and Basemap05 decisions, especially unmatched or changed ecological types and the 2024 domain and aggregate roles. The shortlist is ranked by source raster area before overlays.
- Confirm interest in changing the 11 exclusions that differ between the full and supplementary Basemap03 tables. The current method preserves the full table.
- Confirm permission to redistribute inputs and approved derived products separately. Obtain source-specific conditions for older Basemap and Markblokke and permission for expert tables and the supplied forest-nature input and its derivatives.
- Confirm authority to license any employer-owned code before publishing. Retain the MIT notice with the software and select Creative Commons Attribution 4.0 International in the Zenodo dataset record. [Licence scope and attribution](../LICENSE.md) · [Zenodo licence guidance](https://help.zenodo.org/docs/deposit/describe-records/licenses/) · [Danish Copyright Act, section 59](https://www.retsinformation.dk/eli/lta/2023/1093).
- Enter the creators in this order in Zenodo and verify the citation preview. Derek Corcoran, Pil Birkefeldt Møller Pedersen, Signe Normand. Use version 0.3.0 for the inland water edition. Add affiliations or ORCIDs only when the authors supply or confirm them. Supply the publication date and any DOI at deposit time.
- Keep raw archives, rasters, vectors, extraction files and checkpoints outside Git. Keep provisional outputs outside the publication payload. Assemble the final deposit only after approvals, then verify the payload hashes and categorical sidecars.
- Obtain explicit approval before publishing the GitHub release or Zenodo record. Check the [metadata draft](zenodo_metadata.json) and verify the licence and creator order in Zenodo before submission. [Zenodo metadata documentation](https://developers.zenodo.org/).
