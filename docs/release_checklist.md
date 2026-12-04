# GitHub and Zenodo release preparation

The local release structure holds the metadata draft and identifies the future payload. The current record has no DOI or assigned code or dataset license. The previous publication supplied a model for workflow structure and documentation. Its identifiers and licenses are independent.

In the RStudio Console, run `source("run_landuse.R")` and then `stage_landuse_release()` to assemble an internal payload and SHA-256 manifest. Give `stage_landuse_release()` a different output folder if a draft already exists. The draft keeps provisional products labelled and leaves original source files with their providers.

## Proposed deposit files

- `Basemap03/`, `Basemap04/`, `Basemap05/` with each categorical TIFF, its TIFF auxiliary XML, legend, `AreaStatistics.csv`, `Metadata.json`, validation and input provenance.
- `Legacy/` with the reproduced raster, legend, provenance and agreement report, subject to derived-data rights.
- `Comparisons/` with transition matrices, maps, class-area summaries and a description of the common grid and coverage.
- Reviewed edition crosswalks, classification methods and source attribution. Include the expert source tables only after the authors approve redistribution.
- README, R Markdown build, R scripts, software versions, citation and a manifest of deposit files and checksums.

## Publication requirements

- Have Signe and Pil confirm the Basemap04 and Basemap05 decisions, especially unmatched or changed ecological types and the 2024 domain and aggregate roles. The shortlist is ranked by source raster area before overlays.
- Confirm interest in changing the 11 exclusions that differ between the full and supplementary Basemap03 tables. The current method preserves the full table.
- Confirm permission to redistribute inputs and approved derived products separately. Obtain source-specific conditions for older Basemap and Markblokke and permission for expert tables and the supplied forest-nature input and its derivatives.
- Agree on the software license and on the data license for any Zenodo upload. If the software and data licenses differ, consider separate records with a related identifier.
- Check author names, version and rights metadata. Add affiliations or ORCIDs only when the authors supply or confirm them. Supply the publication date and any DOI at deposit time.
- Keep raw archives, rasters, vectors, extraction files and checkpoints outside Git. Keep provisional outputs outside the publication payload. Assemble the final deposit only after approvals, then verify the payload hashes and categorical sidecars.
- Obtain explicit approval before public GitHub publication or Zenodo record creation. The [local metadata draft](zenodo_metadata.json) omits license and publication date intentionally. Zenodo can apply default licenses, so enter the approved license explicitly before submission. [Zenodo metadata documentation](https://developers.zenodo.org/).
