# CIRFA22 Arctic Sea-Ice Temperature, Salinity and Density Dataset

**Authors:** Janina Osanen, Evgenii Salganik, Polona Itkin, Jack C. Landy, Johannes Lohse, Dmitry V. Divine, Catherine Taelman, Mats A. Granskog, Christian Zoelly, Eduard Khachatrian, Martina Idžanović, Edel Rikardsen, Marina Durán Moro, Wenkai Guo.

## Overview

This dataset contains measurements of sea-ice temperature, salinity, density, thickness, draft, snow depth, and derived physical properties collected from 11 Arctic sea-ice density cores between 27 April and 5 May 2022. Sampling was conducted during the CIRFA-22 expedition on RV Kronprins Haakon, predominantly on landfast sea ice in the Belgica Bank and Norske Øer Ice Barrier region off northeastern Greenland, and on drifting sea ice in the western Fram Strait (78.68–80.06° N, 6.39–12.20° W).

Sea-ice temperature was measured in situ from six dedicated temperature cores. For three additional cores, temperature profiles were extracted from nearby snow and ice mass balance (SIMBA) buoys with a 2 cm thermistor spacing, using the first available retained profile at least 24 hours after deployment or, where the deployment time was not recorded, at least 24 hours after the first retained post-deployment profile. Only temperatures between the manually identified snow–ice and ice–water interfaces were used. Temperatures were linearly interpolated to the depths of density-section midpoints without extrapolation. Two cores have no associated temperature profile. Bulk salinity was determined from melted ice-core sections using a conductivity meter. Laboratory density was obtained from hydrostatic weighing measurements. Relative brine volume, gas volume, and in-situ ice density were calculated from measured salinity, density, and temperature following established sea-ice property parameterizations. For compact laboratory workbooks, the reported paraffin calibration temperature was used as an estimate of the weighing temperature, pending confirmation.

Two data products are provided. The core-averaged dataset contains one record per ice core (11 records), while the section-level dataset contains measurements from individual ice-core sections (329 records) and preserves the vertical structure of each core. Both products include metadata describing variables, units, and measurement methods. Missing measurements remain missing; native temperature profiles and measurement provenance are provided separately.

## Sampling sites

Sampling locations of the 11 CIRFA22 sea-ice cores in the western Fram Strait off northeastern Greenland (78.68–80.06° N, 6.39–12.20° W). Numbers identify individual cores. Bathymetry is from ETOPO2.

![CIRFA22 sampling sites](figures/site_map/CIRFA_sampling_sites.png)

## Processing

Run `scripts/Run_all.m` in MATLAB. All paths are relative to the repository. A01 processes all five SIMBAs using the original manual picks; A02 processes core measurements and selects the delayed temperature profiles; A03 writes the two Excel and NetCDF products in `export/`. A04 exports eleven individual core figures and three campaign overviews (temperature, salinity and density) at 300 dpi in `figures/profiles/`. Manual and SIMBA temperatures are distinguished by color, line style and marker shape; open markers indicate section-matched temperatures. A05 generates a sampling-site map using [M_Map](https://www.eoas.ubc.ca/~rich/map.html), ETOPO2 bathymetry and intermediate-resolution GSHHS coastlines. A04 and A05 can also be run separately using the existing processed MAT files. Generated MAT files are in `processed/`. Raw data are in `data/raw/`; original interface picks and core metadata are in `metadata/`; the dataset abstract and processing notes are in `docs/`. The raw-data directory contains only files read by A01 or A02; unused SIMBA CSV variants and status files are excluded.

## References

Cox, G.F.N. and Weeks, W.F. (1983). *Equations for determining the gas and brine volumes in sea ice samples*. Journal of Glaciology, 29(102), 306–316. https://doi.org/10.3189/S0022143000008364

Leppäranta, M. and Manninen, T. (1988). *The brine and gas content of sea ice with attention to low salinities and high temperatures*. Finnish Institute of Marine Research Internal Report 2. http://hdl.handle.net/1834/23905

Pustogvar, V. and Kulyakhtin, S. (2016). *Sea ice density determination using hydrostatic weighing*. Cold Regions Science and Technology, 131, 15–24. https://doi.org/10.1016/j.coldregions.2016.09.001

Taelman, C., Landy, J. C., Mallett, R. D. C., and Itkin, P. (2026). *Empirical evidence of overestimated Ku-band sea ice radar freeboards in satellite altimetry*. The Cryosphere, 20, 6181–6219. https://doi.org/10.5194/tc-20-6181-2026

*CIRFA Cruise 2022, 22 April–9 May 2022, RV Kronprins Haakon, IMR cruise ID 2022704: Cruise report*. Sections 1.1, 2.1, 2.3 and 2.7. The report is an external source, not a processing input; transcribed metadata are included in `metadata/core_metadata.csv`. https://doi.org/10.5281/zenodo.7314066

## Sea-ice property profile overview

The figures below summarize the vertical structure of the 11 CIRFA22 sea-ice cores.

Temperature profiles distinguish:
- **manual temperature measurements** from dedicated temperature cores, and
- **SIMBA-derived temperature profiles** extracted from nearby SIMBA buoys.

### Temperature overview

![Temperature overview](figures/profiles/Overview_temperature.png)

### Salinity overview

![Salinity overview](figures/profiles/Overview_salinity.png)

### Density overview

![Density overview](figures/profiles/Overview_density.png)

[Detailed six-panel profiles for individual ice cores](figures/profiles/individual/) are also available, including relative brine and gas volumes and calculated in-situ densities.

## Data and software availability

The scientific dataset is intended for publication through the Norwegian Polar Data Centre (NPDC). The reproducible processing workflow is archived through Zenodo.

## License

The scientific data are licensed under the [Creative Commons Attribution 4.0 International License (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/).

The MATLAB processing scripts are licensed under the [MIT License](https://opensource.org/license/mit).
