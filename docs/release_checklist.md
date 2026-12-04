# Zenodo release checklist

1. Confirm all authors, order, affiliations and contribution statements; add ORCIDs if supplied.
2. Confirm separate code and data licenses and source redistribution permissions. Update LICENSE.md and CITATION.cff accordingly.
3. Record Basemap archive hashes, Markblokke year/hash, Subclasses provenance/date/hash and category metadata, crosswalk version, R/GDAL versions and build parameters.
4. Review the 04 and 05 crosswalks and validate all three national outputs, including cell comparison to the historical 03 map, extent, CRS, class areas and overlap audits. Document temporal caveats.
5. Create a versioned GitHub release (e.g. v1.0.0) after clearance. Deposit code, final GeoTIFFs and sidecars, legends, crosswalks and metadata on Zenodo. Do not include restricted raw inputs. Link the GitHub release to the data deposit; GitHub auto-archive alone will not include ignored raster outputs.
6. Add the assigned DOI, release date and version to CITATION.cff and README.Rmd, render README.md, and publish the versioned citation. Do not reuse the DOI of a different dataset.
