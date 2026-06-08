* ============================================================
* Dependencies
* ============================================================
cap ssc install reghdfe
cap ssc install tuples
cap ssc install renvars
cap ssc install eclplot
cap ssc install estout

* ============================================================
* Control variables
* ============================================================
gl X       "miss_hour hour hour_2 hour_3 doy_1 doy_2 doy_3 prcp tmean lnflownhd_cfs lnvelocitynhd_fps"
gl Xid     "miss_hour hour hour_2 hour_3 doy_1 doy_2 doy_3 prcp tmean"
gl Xtrends "miss_hour hour hour_2 hour_3 doy_1 doy_2 doy_3"

* ============================================================
* Stata memory settings
* ============================================================
set matsize 10000
set maxvar  10000

* ============================================================
* Set working directory and output paths
* ============================================================
gl data    "${root}/data/raw"
gl results "${root}/output/results"

* Create output directories if they don't exist
cap mkdir "${results}"
cap mkdir "${results}/maps"
cap mkdir "${results}/figures"
cap mkdir "${results}/tables"
