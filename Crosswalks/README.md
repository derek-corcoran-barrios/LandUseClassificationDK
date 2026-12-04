# Basemap classification review

The authoritative May 2023 CSV determines all original Basemap03 ecological assignments. After running `source("run_landuse.R")` in the RStudio Console, `prepare_landuse_crosswalks("03")` creates an audit matching the supplementary CSV against the original. In the generated expert CSV audit, filter `different_after_Both_to_Rich` for the eleven decisions requiring discussion.

For newer editions, `prepare_landuse_crosswalks(c("04", "05"))` writes a full `_review.csv`, row-level `_expert_priorities.csv`, and grouped `_expert_focus.csv`. The grouped file prioritizes unresolved and ecological decisions by source area, while the full file retains every detailed value and context. Each run also writes the aggregate roles, match summary and Basemap03 primary codes absent in that edition.

- `Exact` requires a common primary code and description with compatible secondary context and operational role.
- `Probable` preserves the unique original class when recognizable primary evidence has a changed secondary or aggregate context.
- `Documented_alias` applies the explicit `documented_code_aliases.csv` evidence. Bog woodland (91D0) is proposed as `ForestWetPoor`, and alluvial forest (91E0) as `ForestWetRich`. The workflow applies both mappings. The Skovnatur condition still applies.
- `Conflict`, `Changed_description` and `New_source_code` need interpretation. If the draft has no ecological proposal, a provisional build applies the remaining priority rules.
- `Operational_exclusion` covers verified water or domain roles. `Documented_built_feature` and `Documented_land_placeholder` preserve exclusion for explicit built or generic land objects. `Domain_review` covers the unresolved treatment of coastal lagoons and intertidal flats in Basemap05.

To approve an edition, save a copy of the full draft as `Basemap04_approved.csv` or `Basemap05_approved.csv` after review. Keep the VAT identifiers and aggregate code intact, fill `SN_ModelClass` with a single allowed decision per row, set `reviewed` to true for expert decisions and record the reviewer and reasons in `review_notes`. The build accepts unchanged, documented decisions automatically, while uncertain and modified assignments require expert review. `reviewed` records human review only. Commit approved crosswalks only with the authors’ permission.

Record any agreed domain changes in the edition-specific rules and regenerate the draft before approval.
