# Municipal Amalgamations and Boundary Changes, 2009–2026

Crosswalks between South African local municipal boundaries, 2009–2026, from Municipal Demarcation Board (MDB) shapefiles.

## Background

Observing outcomes for a single municipality across multiple datasets is often complicated by administrative boundary changes. As outcomes are linked to municipal codes/names and these name change, this crosswalk attempts to simplify the unification of your outcomes to a single municipal border vintage.

## Data

MDB boundaries in `data/mdb-{year}/`, as downloaded from the [MDB Spatial Hub](https://spatialhub-mdb-sa.opendata.arcgis.com/). The 2021 file is named `LocalMunicipalities2018_Final` (as per the download).

## Output

**Results from 2009-2011 and 2011-2016 crosswalks:**

![Crosswalk 2009-2016](output/changes_2009-2016.png)

Changes between 2009 and 2011 were mostly the incorporation of the 20 district management areas (sparsely populated farmland and conservation land) into neighbouring municipalities (MDB Notice 1022 of 2008). Changes between 2009 and 2016 checked against the 2016 *Local Government Handbook*

## Licence

Code and outputs: CC BY-NC 4.0.
MDB boundary files: public use; no sale or commercial use.

## Related work

- [Harmonised Local Authorities EW](https://github.com/amastrosavvas/Harmonised-Local-Authorities-EW): harmonised local authorities, England and Wales.
- [Weir-Smith (2016)](https://scielo.org.za/pdf/sajs/v112n3-4/21.pdf): Discusses changing EA and magisterial district boundaries, resulting in modifiable areal unit problems.

<!-- paste sessionInfo() at release -->
