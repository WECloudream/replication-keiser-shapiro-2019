* ============================================================
* 02_figures.do - Figures
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* Generates three sets of event study figures:
*   graphTrends  - Figure 2: pollution trends around 1972 CWA
*   graphImpact  - Figure 3: water quality impact of grants (DDD)
*   graphHousing - Figure 4: housing value impact of grants
* ============================================================

* ------------------------------------------------------------
* graphTrends
* Figure 2: Pre/post 1972 pollution trends
* Runs year-by-year FE regression, plots coefficients over time
* Vertical line at 1972 marks Clean Water Act passage
* ------------------------------------------------------------
cap pr drop graphTrends
pr de graphTrends
	foreach p in "fishable" "do_perc_plusmgl" {

		if "`p'" == "fishable"        u "${data}/water_quality/trendsReg_fishableswimmable.dta", clear 
		if "`p'" == "do_perc_plusmgl" u "${data}/water_quality/trendsReg_do_perc_plusmgl.dta", clear 

		forv y = 1963/2001 {
			g byte year_`y' = year == `y'
			}

		if "`p'" == "fishable"        areg not`p'      year_* $Xtrends, absorb(id_station) cluster(id_watershed) 
		if "`p'" == "do_perc_plusmgl" areg resultvalue year_* $Xtrends, absorb(id_station) cluster(id_watershed) 

		g xb = _b[_cons] in 1
		g ci_hi = _b[_cons] + 1.96*_se[_cons] in 1
		g ci_lo = _b[_cons] - 1.96*_se[_cons] in 1
		forv y = 1963/2001 {
			loc n = `y'-1961
			lincom _cons + year_`y'
			replace xb    = r(estimate) in `n'
			replace ci_hi = r(estimate) + 1.96 * r(se) in `n'
			replace ci_lo = r(estimate) - 1.96 * r(se) in `n'
			}
		g x = _n + 1961 in 1/40

		if "`p'" == "fishable"        loc ytit "Share Not Fishable"
		if "`p'" == "do_perc_plusmgl" loc ytit "Saturation Deficit (Percent)"

		tw (connected xb x in 1/40) ///
			(line ci_hi x in 1/40, lpattern(dash) lcolor(maroon)) ///
			(line ci_lo x in 1/40, lpattern(dash) lcolor(maroon)), ///
			graphr(color(white)) ///
			yscale(noline) ///
			legend(off) ///
			xtit("Year") ///
			ytit("`ytit'") ///
			subtit("") ///
			yline(0, lcolor(black)) ///
			xline(1972) ///
			xlab(1962 1972 1982 1992 2001)
		graph save "${results}/figures/f2_`p'.gph", replace
		graph export "${results}/figures/f2_`p'.wmf", replace
	}
end

* ------------------------------------------------------------
* graphImpact
* Figure 3: Event study of grant impact on water quality
* Key identification: downstream vs upstream monitors (DDD)
* Coefficients normalized to zero at t=-1 to t=-3
* Pre-trends flat = supports parallel trends assumption
* ------------------------------------------------------------
cap pr drop graphImpact
pr de graphImpact
	foreach p in "do_perc_plusmgl" "fishable" {

		if "`p'" != "fishable" u "${data}/water_quality/ddd_`p'.dta", clear
		if "`p'" == "fishable" u "${data}/water_quality/ddd_fishableswimmable.dta", clear

		if "`p'" != "fishable" loc resultvalue resultvalue
		if "`p'" == "fishable" loc resultvalue notfishable
		
		* Triple-difference regression: downstream x facility x basin-year FE
		reghdfe `resultvalue' downstreamXtau_* [aw=Nobs], ///
			absorb(id_facilityXdownstream id_facilityXyear downstreamXid_basinXyear) ///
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
		g       ci_hi = _b[downstreamXtau_m1099] + 1.96 * _se[downstreamXtau_m1099] in 1
		replace ci_hi = _b[downstreamXtau_m0907] + 1.96 * _se[downstreamXtau_m0907] in 2
		replace ci_hi = _b[downstreamXtau_m0604] + 1.96 * _se[downstreamXtau_m0604] in 3
		replace ci_hi = _b[downstreamXtau_m0301] + 1.96 * _se[downstreamXtau_m0301] in 4
		replace ci_hi = _b[downstreamXtau_0002]  + 1.96 * _se[downstreamXtau_0002]  in 5
		replace ci_hi = _b[downstreamXtau_0305]  + 1.96 * _se[downstreamXtau_0305]  in 6
		replace ci_hi = _b[downstreamXtau_0608]  + 1.96 * _se[downstreamXtau_0608]  in 7
		replace ci_hi = _b[downstreamXtau_0911]  + 1.96 * _se[downstreamXtau_0911]  in 8
		replace ci_hi = _b[downstreamXtau_1214]  + 1.96 * _se[downstreamXtau_1214]  in 9
		replace ci_hi = _b[downstreamXtau_1517]  + 1.96 * _se[downstreamXtau_1517]  in 10
		replace ci_hi = _b[downstreamXtau_1820]  + 1.96 * _se[downstreamXtau_1820]  in 11
		replace ci_hi = _b[downstreamXtau_2123]  + 1.96 * _se[downstreamXtau_2123]  in 12
		replace ci_hi = _b[downstreamXtau_2426]  + 1.96 * _se[downstreamXtau_2426]  in 13
		replace ci_hi = _b[downstreamXtau_2729]  + 1.96 * _se[downstreamXtau_2729]  in 14
		replace ci_hi = _b[downstreamXtau_3099]  + 1.96 * _se[downstreamXtau_3099]  in 15
		g       ci_lo = _b[downstreamXtau_m1099] - 1.96 * _se[downstreamXtau_m1099] in 1
		replace ci_lo = _b[downstreamXtau_m0907] - 1.96 * _se[downstreamXtau_m0907] in 2
		replace ci_lo = _b[downstreamXtau_m0604] - 1.96 * _se[downstreamXtau_m0604] in 3
		replace ci_lo = _b[downstreamXtau_m0301] - 1.96 * _se[downstreamXtau_m0301] in 4
		replace ci_lo = _b[downstreamXtau_0002]  - 1.96 * _se[downstreamXtau_0002]  in 5
		replace ci_lo = _b[downstreamXtau_0305]  - 1.96 * _se[downstreamXtau_0305]  in 6
		replace ci_lo = _b[downstreamXtau_0608]  - 1.96 * _se[downstreamXtau_0608]  in 7
		replace ci_lo = _b[downstreamXtau_0911]  - 1.96 * _se[downstreamXtau_0911]  in 8
		replace ci_lo = _b[downstreamXtau_1214]  - 1.96 * _se[downstreamXtau_1214]  in 9
		replace ci_lo = _b[downstreamXtau_1517]  - 1.96 * _se[downstreamXtau_1517]  in 10
		replace ci_lo = _b[downstreamXtau_1820]  - 1.96 * _se[downstreamXtau_1820]  in 11
		replace ci_lo = _b[downstreamXtau_2123]  - 1.96 * _se[downstreamXtau_2123]  in 12
		replace ci_lo = _b[downstreamXtau_2426]  - 1.96 * _se[downstreamXtau_2426]  in 13
		replace ci_lo = _b[downstreamXtau_2729]  - 1.96 * _se[downstreamXtau_2729]  in 14
		replace ci_lo = _b[downstreamXtau_3099]  - 1.96 * _se[downstreamXtau_3099]  in 15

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

		if "`p'" != "fishable" loc ylab "-4 -2 0 2 4"
		if "`p'" == "fishable" loc ylab "-0.06 -0.04 -0.02 0 0.02"

		if "`p'" != "fishable" loc units "Saturation Deficit (Percent)"
		if "`p'" == "fishable" loc units "Share Not Fishable"

		tw (connected xb x in 1/15, lcolor(navy) msymbol(S)) ///
			(line ci_hi x in 1/15, lpattern(dash) lcolor(cranberry)) ///
			(line ci_lo x in 1/15, lpattern(dash) lcolor(cranberry) ), ///
			graphr(color(white)) ///
			yscale(noline) ///
			xlab(1 2 3 4 5 6 7 8 9 10 11 12 13 14 15, valuelabel angle(90)) ///
			ylab(`ylab') ///
			xtit("Years Since Treatment Plant Received a Grant") ///
			subtit("") ///
			ytit("`units'") ///
			legend(off) ///
			yline(0, lcolor(black)) ///
			xline(4.5)
		graph save "${results}/figures/f3_`p'.gph", replace
		graph export "${results}/figures/f3_`p'.wmf", replace
	}
end

* ------------------------------------------------------------
* graphHousing
* Figure 4: Event study of grant impact on housing values
* Uses hedonic pricing logic: water quality capitalized into 
* home values. Two panels: Panel A (full sample), Panel B (matched)
* ------------------------------------------------------------
cap pr drop graphHousing
pr de graphHousing
	foreach panel in A B {
		u "${data}/foia_grants/tausFull_panel`panel'.dta", clear

		reghdfe lnmeanval tau_* housex_* [aw=weight], absorb(id_facility id_basinXyear) vce(cluster id_watershed) 

		cap drop xb ci_hi ci_lo x
		g       xb = _b[tau_m1099] in 1
		replace xb = _b[tau_m0907] in 2
		replace xb = _b[tau_m0604] in 3
		replace xb = _b[tau_m0301] in 4
		replace xb = _b[tau_0002]  in 5
		replace xb = _b[tau_0305]  in 6
		replace xb = _b[tau_0608]  in 7
		replace xb = _b[tau_0911]  in 8
		replace xb = _b[tau_1214]  in 9
		replace xb = _b[tau_1517]  in 10
		replace xb = _b[tau_1820]  in 11
		replace xb = _b[tau_2123]  in 12
		replace xb = _b[tau_2426]  in 13
		replace xb = _b[tau_2729]  in 14
		replace xb = _b[tau_3099]  in 15
		g       ci_hi = _b[tau_m1099] + 1.96 * _se[tau_m1099] in 1
		replace ci_hi = _b[tau_m0907] + 1.96 * _se[tau_m0907] in 2
		replace ci_hi = _b[tau_m0604] + 1.96 * _se[tau_m0604] in 3
		replace ci_hi = _b[tau_m0301] + 1.96 * _se[tau_m0301] in 4
		replace ci_hi = _b[tau_0002]  + 1.96 * _se[tau_0002]  in 5
		replace ci_hi = _b[tau_0305]  + 1.96 * _se[tau_0305]  in 6
		replace ci_hi = _b[tau_0608]  + 1.96 * _se[tau_0608]  in 7
		replace ci_hi = _b[tau_0911]  + 1.96 * _se[tau_0911]  in 8
		replace ci_hi = _b[tau_1214]  + 1.96 * _se[tau_1214]  in 9
		replace ci_hi = _b[tau_1517]  + 1.96 * _se[tau_1517]  in 10
		replace ci_hi = _b[tau_1820]  + 1.96 * _se[tau_1820]  in 11
		replace ci_hi = _b[tau_2123]  + 1.96 * _se[tau_2123]  in 12
		replace ci_hi = _b[tau_2426]  + 1.96 * _se[tau_2426]  in 13
		replace ci_hi = _b[tau_2729]  + 1.96 * _se[tau_2729]  in 14
		replace ci_hi = _b[tau_3099]  + 1.96 * _se[tau_3099]  in 15
		g       ci_lo = _b[tau_m1099] - 1.96 * _se[tau_m1099] in 1
		replace ci_lo = _b[tau_m0907] - 1.96 * _se[tau_m0907] in 2
		replace ci_lo = _b[tau_m0604] - 1.96 * _se[tau_m0604] in 3
		replace ci_lo = _b[tau_m0301] - 1.96 * _se[tau_m0301] in 4
		replace ci_lo = _b[tau_0002]  - 1.96 * _se[tau_0002]  in 5
		replace ci_lo = _b[tau_0305]  - 1.96 * _se[tau_0305]  in 6
		replace ci_lo = _b[tau_0608]  - 1.96 * _se[tau_0608]  in 7
		replace ci_lo = _b[tau_0911]  - 1.96 * _se[tau_0911]  in 8
		replace ci_lo = _b[tau_1214]  - 1.96 * _se[tau_1214]  in 9
		replace ci_lo = _b[tau_1517]  - 1.96 * _se[tau_1517]  in 10
		replace ci_lo = _b[tau_1820]  - 1.96 * _se[tau_1820]  in 11
		replace ci_lo = _b[tau_2123]  - 1.96 * _se[tau_2123]  in 12
		replace ci_lo = _b[tau_2426]  - 1.96 * _se[tau_2426]  in 13
		replace ci_lo = _b[tau_2729]  - 1.96 * _se[tau_2729]  in 14
		replace ci_lo = _b[tau_3099]  - 1.96 * _se[tau_3099]  in 15
		g x = _n in 1/15
		cap la drop x
		la de x 1 "<=-10" 2 "-9 to -7" 3 "-6 to -4" ///
			4 "-3 to -1" 5 "0 to 2" 6 "3 to 5" 7 "6 to 8" 8 "9 to 11" ///
			9 "12 to 14" 10 "15 to 17" 11 "18 to 20" 12 "21 to 23" 13 "24 to 26" ///
			14 "27 to 29" 15 ">=30" 
		la val x x

		* Normalize to pre-treatment period (-3 to -1)
		replace xb    = xb    - _b[tau_m0301]
		replace ci_hi = ci_hi - _b[tau_m0301]
		replace ci_lo = ci_lo - _b[tau_m0301]
		
		if "`panel'" == "A" loc ylab "-0.02 0 0.02 0.04"
		if "`panel'" == "B" loc ylab "-0.005 0 0.005 0.01"

		tw (connected xb x in 1/15, lcolor(navy) msymbol(S)) ///
			(line ci_hi x in 1/15, lpattern(dash) lcolor(cranberry)) ///
			(line ci_lo x in 1/15, lpattern(dash) lcolor(cranberry) ), ///
			graphr(color(white)) ///
			yscale(noline) ///
			xlab(1 2 3 4 5 6 7 8 9 10 11 12 13 14 15, valuelabel angle(90)) ///
			xtit("Years Since Treatment Plant Received a Grant") ///
			subtit("") ///
			ytit("Log Mean Home Values") ///
			ylab(`ylab') ///
			legend(off) ///
			yline(0, lcolor(black)) ///
			xline(4.5)
		graph save "${results}/figures/f4`panel'.gph", replace
		graph export "${results}/figures/f4`panel'.wmf", replace
	}
end

graphTrends
graphImpact
graphHousing