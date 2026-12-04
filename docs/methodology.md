# Operational definition of nature

Existing nature is based on the May 2023 Signe Normand expert reclassification of Basemap03 (2018). Eight terrestrial classes combine open/forest, dry/wet and poor/rich; legacy `Both` becomes `Rich`. Forest nature also requires `Subclasses == Skovnatur` in the default national land-use workflow. The classification is an analytical land-use baseline, not a legal protection or conservation-status map. The map describes existing land cover; it is not a map of potential habitat suitability.

## Exact classification rules

1. Nature: lookup of `Value1` to `SN_ModelClass`, joined to Basemap VAT `Value`; open nature accepted directly, forest nature subject to the `Skovnatur` mask.
2. Agriculture: Markblokkort labels `OMD`, `PGR`, `ING`, `PAF`, `MIX`, `VKS`, `INT_AGG`.
3. Urban: Basemap `C_19` from 110000 to 160000 inclusive.
4. ProductionForest: Basemap `C_19` 311000 or 312000, unless overridden by a higher priority. This is a proxy, not verified forest management status.
5. Other: remaining domain.

Priority is nature > agriculture > urban > production forest > other. Sea (420000), unmapped (800000), Germany (999999), and missing C_19 are excluded from the final domain. Freshwater is generally Other, not an explicit nature type. Agriculture can override urban: see source audit. The original workflow allows `all_sn_forest` as an explicit alternative, not the default; Subclasses remains required for auditing.

## Appendix: habitats outside the eight modelled nature types

Aquatic ecosystems (lakes, fishponds, rivers, marine areas); beaches, drift-line vegetation, stony banks, vegetated coastal cliffs, bare rock and siliceous rocky slopes; unspecified wetlands, transition mires and quaking bogs, scrub, hillsides and unspecified open areas; unspecified forest and certain generic tree-species categories. Some exclusions were based on ambiguity or low relevance to conversion of agricultural land. Urban green space, gravel pits and other anthropogenic classes may contain local biodiversity. Exclusion is not evidence of zero biodiversity or lack of nature. Forest areas excluded as current nature can still be assigned ProductionForest and potentially restored to a modelled forest type.

## Temporal comparability
The 2018 expert classification is the reference. Basemap04 (2021) and Basemap05 (2024) require reviewed mappings of source object codes to the eight ecological classes and confirmation of aggregation-code semantics. Markblokke and Subclasses are separate overlays with their own vintages. A shared overlay does not reconstruct historical changes in its coverage; report the actual overlay dates for each output. No automatic claim of temporal comparability is made.
