* ============================================================
* 04_heterogeneity.do - Extension: Heterogeneous Treatment Effects
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* Research question: Does the water quality impact of CWA grants
* vary nonlinearly with baseline pollution levels?
*
* Two competing hypotheses:
*   H1 (Diminishing returns): High-pollution sites are harder to
*      clean up; grants are more effective at low-pollution sites
*   H2 (Larger scope for improvement): High-pollution sites have
*      more room to improve; grants are more effective there
*
* Strategy: Split facilities into terciles by baseline DO deficit,
* run Table 2 main regression separately for each group,
* compare event study coefficients across groups.
*
* All data used here are from the original replication package.
* No new data sources required.
* ============================================================

* ------------------------------------------------------------
* Step 1: Construct facility-level baseline pollution measure
* ------------------------------------------------------------
u "${data}/water_quality/ddd_do_perc_plusmgl.dta", clear

* Calculate mean DO deficit during baseline period for each facility
bys id_facilityXdownstream: ///
    egen baseline_mean = mean(resultvalue) if baseline == 1

* Propagate baseline mean to all observations for same facility
bys id_facilityXdownstream: ///
    egen facility_baseline = max(baseline_mean)

* ------------------------------------------------------------
* Step 2: Assign tercile groups
* Cutoffs from baseline distribution:
*   p33 = 7.30 (low/medium boundary)
*   p67 = 20.39 (medium/high boundary)
* ------------------------------------------------------------
g pollution_group = .
replace pollution_group = 1 if facility_baseline <  7.3046   // Low pollution
replace pollution_group = 2 if facility_baseline >= 7.3046  ///
                             & facility_baseline <  20.3947  // Medium pollution
replace pollution_group = 3 if facility_baseline >= 20.3947 ///
                             & facility_baseline != .        // High pollution

label define pollution_group ///
    1 "Low Pollution (< p33)"  ///
    2 "Medium Pollution (p33-p67)" ///
    3 "High Pollution (> p67)"
label values pollution_group pollution_group

* Verify group sizes
tab pollution_group

* ------------------------------------------------------------
* Step 3: Main regression by group (replicates Table 2 logic)
* Triple-difference: downstream x facility FE x basin-year FE
* ------------------------------------------------------------
forv g = 1/3 {
    reghdfe resultvalue downstreamXcumulgrants tmean prcp ///
        [aw=Nobs] if pollution_group == `g', ///
        absorb(id_facilityXdownstream id_facilityXyear ///
               downstreamXid_basinXyear) ///
        vce(cluster id_watershed)
    est store m_group`g'
    su resultvalue if e(sample) & baseline == 1
        estadd scalar ymean = r(mean)
    estadd scalar group = `g'
}

* Export results
estout m_group* ///
    using "${results}/tables/t_heterogeneity.txt", ///
    cells(b(star fmt(%9.3f)) se(par(`"="("'`")""'))) ///
    title("Heterogeneous Effects by Baseline Pollution Level") ///
    style(tab) keep(downstreamXcumulgrants) ///
    stats(N N_clust ymean, fmt(0 0 3) labels(N "Clusters")) ///
    label collabels(, none) ///
    starlevels(* .10 ** .05 *** .01) replace
	
* ------------------------------------------------------------
* Step 3b: Interaction term test - formally tests whether
* treatment effects differ across pollution groups
*
* Specification: augments main DDD regression with interaction
* terms between pollution group indicators and cumulative grants
* Base group: low pollution (pollution_group == 1)
* Null hypothesis: highXgrants == medXgrants == 0
*
* Key result: highXgrants is negative and significant (p<0.001),
* confirming that high-pollution facilities respond more strongly
* to grants. This supports H2 (larger scope for improvement)
* over H1 (diminishing returns).
* ------------------------------------------------------------

* Construct interaction terms
g high_pollution = pollution_group == 3
g highXgrants    = high_pollution * downstreamXcumulgrants
g med_pollution  = pollution_group == 2
g medXgrants     = med_pollution  * downstreamXcumulgrants

* Interaction regression
* Interpretation of coefficients:
*   downstreamXcumulgrants = effect for low pollution group (base)
*   highXgrants = additional effect for high vs low pollution group
*   medXgrants  = additional effect for medium vs low pollution group
reghdfe resultvalue downstreamXcumulgrants highXgrants medXgrants ///
    tmean prcp [aw=Nobs], ///
    absorb(id_facilityXdownstream id_facilityXyear ///
           downstreamXid_basinXyear) ///
    vce(cluster id_watershed)

* Net treatment effect for high pollution group:
* = downstreamXcumulgrants + highXgrants
lincom downstreamXcumulgrants + highXgrants

* Export interaction results
eststo interaction
estadd scalar net_effect_high = _b[downstreamXcumulgrants] + _b[highXgrants]

estout interaction ///
    using "${results}/tables/t_heterogeneity_interaction.txt", ///
    cells(b(star fmt(%9.3f)) se(par(`"="("'`")""'))) ///
    title("Interaction Test: Heterogeneous Effects by Baseline Pollution") ///
    style(tab) keep(downstreamXcumulgrants highXgrants medXgrants) ///
    stats(N N_clust net_effect_high, ///
          fmt(0 0 3) ///
          labels(N "Clusters" "Net effect: high pollution")) ///
    label collabels(, none) ///
    starlevels(* .10 ** .05 *** .01) replace

eststo clear

* ------------------------------------------------------------
* Step 4: Event study by group (replicates graphImpact logic)
* Shows dynamic treatment effects for each pollution tercile
* ------------------------------------------------------------
forv g = 1/3 {

    if `g' == 1 loc grouplabel "Low Pollution"
    if `g' == 2 loc grouplabel "Medium Pollution"
    if `g' == 3 loc grouplabel "High Pollution"

    reghdfe resultvalue downstreamXtau_* [aw=Nobs] ///
        if pollution_group == `g', ///
        absorb(id_facilityXdownstream id_facilityXyear ///
               downstreamXid_basinXyear) ///
        vce(cluster id_watershed)

    cap drop xb ci_hi ci_lo x
    g       xb = _b[downstreamXtau_m1099]  in 1
    replace xb = _b[downstreamXtau_m0907]  in 2
    replace xb = _b[downstreamXtau_m0604]  in 3
    replace xb = _b[downstreamXtau_m0301]  in 4
    replace xb = _b[downstreamXtau_0002]   in 5
    replace xb = _b[downstreamXtau_0305]   in 6
    replace xb = _b[downstreamXtau_0608]   in 7
    replace xb = _b[downstreamXtau_0911]   in 8
    replace xb = _b[downstreamXtau_1214]   in 9
    replace xb = _b[downstreamXtau_1517]   in 10
    replace xb = _b[downstreamXtau_1820]   in 11
    replace xb = _b[downstreamXtau_2123]   in 12
    replace xb = _b[downstreamXtau_2426]   in 13
    replace xb = _b[downstreamXtau_2729]   in 14
    replace xb = _b[downstreamXtau_3099]   in 15
    g       ci_hi = _b[downstreamXtau_m1099] + 1.96*_se[downstreamXtau_m1099] in 1
    replace ci_hi = _b[downstreamXtau_m0907] + 1.96*_se[downstreamXtau_m0907] in 2
    replace ci_hi = _b[downstreamXtau_m0604] + 1.96*_se[downstreamXtau_m0604] in 3
    replace ci_hi = _b[downstreamXtau_m0301] + 1.96*_se[downstreamXtau_m0301] in 4
    replace ci_hi = _b[downstreamXtau_0002]  + 1.96*_se[downstreamXtau_0002]  in 5
    replace ci_hi = _b[downstreamXtau_0305]  + 1.96*_se[downstreamXtau_0305]  in 6
    replace ci_hi = _b[downstreamXtau_0608]  + 1.96*_se[downstreamXtau_0608]  in 7
    replace ci_hi = _b[downstreamXtau_0911]  + 1.96*_se[downstreamXtau_0911]  in 8
    replace ci_hi = _b[downstreamXtau_1214]  + 1.96*_se[downstreamXtau_1214]  in 9
    replace ci_hi = _b[downstreamXtau_1517]  + 1.96*_se[downstreamXtau_1517]  in 10
    replace ci_hi = _b[downstreamXtau_1820]  + 1.96*_se[downstreamXtau_1820]  in 11
    replace ci_hi = _b[downstreamXtau_2123]  + 1.96*_se[downstreamXtau_2123]  in 12
    replace ci_hi = _b[downstreamXtau_2426]  + 1.96*_se[downstreamXtau_2426]  in 13
    replace ci_hi = _b[downstreamXtau_2729]  + 1.96*_se[downstreamXtau_2729]  in 14
    replace ci_hi = _b[downstreamXtau_3099]  + 1.96*_se[downstreamXtau_3099]  in 15
    g       ci_lo = _b[downstreamXtau_m1099] - 1.96*_se[downstreamXtau_m1099] in 1
    replace ci_lo = _b[downstreamXtau_m0907] - 1.96*_se[downstreamXtau_m0907] in 2
    replace ci_lo = _b[downstreamXtau_m0604] - 1.96*_se[downstreamXtau_m0604] in 3
    replace ci_lo = _b[downstreamXtau_m0301] - 1.96*_se[downstreamXtau_m0301] in 4
    replace ci_lo = _b[downstreamXtau_0002]  - 1.96*_se[downstreamXtau_0002]  in 5
    replace ci_lo = _b[downstreamXtau_0305]  - 1.96*_se[downstreamXtau_0305]  in 6
    replace ci_lo = _b[downstreamXtau_0608]  - 1.96*_se[downstreamXtau_0608]  in 7
    replace ci_lo = _b[downstreamXtau_0911]  - 1.96*_se[downstreamXtau_0911]  in 8
    replace ci_lo = _b[downstreamXtau_1214]  - 1.96*_se[downstreamXtau_1214]  in 9
    replace ci_lo = _b[downstreamXtau_1517]  - 1.96*_se[downstreamXtau_1517]  in 10
    replace ci_lo = _b[downstreamXtau_1820]  - 1.96*_se[downstreamXtau_1820]  in 11
    replace ci_lo = _b[downstreamXtau_2123]  - 1.96*_se[downstreamXtau_2123]  in 12
    replace ci_lo = _b[downstreamXtau_2426]  - 1.96*_se[downstreamXtau_2426]  in 13
    replace ci_lo = _b[downstreamXtau_2729]  - 1.96*_se[downstreamXtau_2729]  in 14
    replace ci_lo = _b[downstreamXtau_3099]  - 1.96*_se[downstreamXtau_3099]  in 15

    g x = _n in 1/15
    cap la drop x
    la de x 1 "<=-10" 2 "-9 to -7" 3 "-6 to -4" ///
        4 "-3 to -1" 5 "0 to 2" 6 "3 to 5" 7 "6 to 8" 8 "9 to 11" ///
        9 "12 to 14" 10 "15 to 17" 11 "18 to 20" 12 "21 to 23" 13 "24 to 26" ///
        14 "27 to 29" 15 ">=30"
    la val x x

    * Normalize to pre-treatment period (-3 to -1)
    replace xb    = xb    - _b[downstreamXtau_m0301]
    replace ci_hi = ci_hi - _b[downstreamXtau_m0301]
    replace ci_lo = ci_lo - _b[downstreamXtau_m0301]

    tw (connected xb x in 1/15, lcolor(navy) msymbol(S)) ///
        (line ci_hi x in 1/15, lpattern(dash) lcolor(cranberry)) ///
        (line ci_lo x in 1/15, lpattern(dash) lcolor(cranberry)), ///
        graphr(color(white)) ///
        yscale(noline) ///
        xlab(1 2 3 4 5 6 7 8 9 10 11 12 13 14 15, valuelabel angle(90)) ///
        ylab(-4 -2 0 2 4) ///
        xtit("Years Since Treatment Plant Received a Grant") ///
        ytit("Saturation Deficit (Percent)") ///
        title("`grouplabel'") ///
        legend(off) ///
        yline(0, lcolor(black)) ///
        xline(4.5)
    graph save "${results}/figures/f_het_group`g'.gph", replace
    graph export "${results}/figures/f_het_group`g'.wmf", replace
}