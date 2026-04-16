* ============================================================
* 04b_export_for_cf.do - Export Data for Causal Forest
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* Prepares and exports the DDD dataset to CSV for use in
* 05_causal_forest.py. Must be run before the Python script.
*
* Input:  data/raw/water_quality/ddd_do_perc_plusmgl.dta
* Output: data/processed/ddd_do_perc_for_cf.csv
* ============================================================

u "${data}/water_quality/ddd_do_perc_plusmgl.dta", clear

* ------------------------------------------------------------
* Construct facility-level baseline pollution measure
* Mean DO deficit during pre-grant baseline period,
* propagated to all observations for the same facility
* ------------------------------------------------------------
bys id_facilityXdownstream: ///
    egen baseline_mean = mean(resultvalue) if baseline == 1
bys id_facilityXdownstream: ///
    egen facility_baseline = max(baseline_mean)

* ------------------------------------------------------------
* Keep variables needed for causal forest
* ------------------------------------------------------------
keep resultvalue downstreamXcumulgrants tmean prcp Nobs ///
    id_watershed id_facilityXdownstream id_facilityXyear ///
    downstreamXid_basinXyear facility_baseline baseline

* ------------------------------------------------------------
* Export to CSV
* ------------------------------------------------------------
cap mkdir "${root}/data/processed"
export delimited using ///
    "${root}/data/processed/ddd_do_perc_for_cf.csv", replace

di "Export complete: data/processed/ddd_do_perc_for_cf.csv"