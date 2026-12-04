# Crosswalk decisions for Signe and Pil

The full May 2023 table remains the authoritative Basemap03 classification. The proposed series preserves the priority hierarchy and the conversion of `Both` to `Rich`.

| Decision | Evidence and proposal |
|---|---|
| Wet meadow and salt meadows | The same detailed descriptions support the original wet-rich classes where secondary agricultural context or the aggregate has changed. Check the high-area rows first. Basemap05 wet meadow coded `30000100` has about 76,592 ha of probable matches before overlays. |
| Cadastral beach protection | Code `80000300` is a cadastral designation. It accounts for about 793 ha in Basemap04 and 756 ha in Basemap05 before overlays. Retain the lower-priority classification unless habitat evidence supports an ecological assignment. |
| Other unmatched codes | Basemap05 also has hillside, airport security planting, mound and railway-site details with no directly matching primary code. Keep them outside the ecological classes until the original definition can be confirmed. |
| Shorter table exclusions | The shorter table suggests including 11 full-table exclusions. Keep them excluded in the legacy and harmonised definitions unless the authors explicitly approve a methodological change. |
| Basemap05 domain and proxy | Confirm the translation from older settlement and forest groups to the EU ecosystem hierarchy. Confirm the provisional exclusions for coastal lagoons and intertidal flats, which cover about 658 and 568 km² of source raster area. The generic `Land` object explicitly classified as unmapped or unclassified is excluded in all editions. |

See the [2018 exclusion differences](../Crosswalks/Basemap03_exclusion_differences.csv), [2021 area-ranked review](../Crosswalks/Basemap04_expert_focus.csv) and [2024 area-ranked review](../Crosswalks/Basemap05_expert_focus.csv). The [crosswalk guide](../Crosswalks/README.md) explains how to regenerate the complete row-level tables. Areas measure detailed source rows before `Skovnatur`, agriculture and domain masks. Documented source-code changes for bog woodland and alluvial forest are already applied. The remaining entries require an expert decision.
