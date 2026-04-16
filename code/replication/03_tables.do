* ============================================================
* 03_tables.do - Tables
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* Generates all six tables in the paper:
*   tableTrends   - Table 1: pollution trends 1962-2001
*   tableImpact   - Table 2: causal impact of CWA grants (main result)
*   tableCosteff  - Table 3: cost-effectiveness analysis
*   tablePassthru - Table 4: pass-through of federal grants to local spending
*   tableHousing  - Table 5: housing value capitalization
*   tableCB       - Table 6: cost-benefit analysis
* ============================================================

* ------------------------------------------------------------
* tableTrends
* Table 1: Long-run pollution trends
* Regresses pollution on year dummies and weather controls
* Two specs: linear trend vs pre/post 1972 slope change
* ------------------------------------------------------------
cap pr drop tableTrends
pr de tableTrends
	foreach p in "do_perc_plusmgl" "fishable" "bod" "fecalcoliform" "swimmable" "tss" {
		if "`p'" == "fishable" | "`p'" == "swimmable" u "${data}/water_quality/trendsReg_fishableswimmable.dta", clear
		if "`p'" != "fishable" & "`p'" != "swimmable" u "${data}/water_quality/trendsReg_`p'.dta", clear

		g post_1972       = year >= 1972
		g cyear           = year - 1971
		g cyearXpost_1972 = cyear * post_1972

		if "`p'" == "fishable" | "`p'" == "swimmable" g resultvalue = not`p'

		reghdfe resultvalue year $Xtrends, absorb(id_station) vce(cluster id_watershed) 
			est store m1
		qui su resultvalue if year >= 1962 & year <= 1971
			estadd scalar ymean19621971 = r(mean)

		reghdfe resultvalue cyear cyearXpost_1972 $Xtrends, ///
			absorb(id_station) vce(cluster id_watershed) 
			est store m2
		lincom cyear*29 + cyearXpost_1972*29
			loc r_estimate = r(estimate)
			estadd scalar r_estimate = `r_estimate'
			loc r_se = r(se)
			estadd scalar r_se = `r_se'

		if "`p'" == "do_perc_plusmgl" loc replaceappend replace
		if "`p'" != "do_perc_plusmgl" loc replaceappend append

		estout m1 m2 ///
		using "${results}/tables/t1.txt", ///
			cells( b(star fmt(%9.3f)) se(par(`"="("'`")""'))) ///
			title("table 1") style(tab) keep(year cyear*) ///
			stats(r_estimate r_se N N_clust ymean19621971, fmt(3 3 0 0 3)) label collabels(, none) ///
			starlevels(* .10 ** .05 *** .01) `replaceappend'
		estout m1 m2 ///
		using "${results}/tables/t1_4decs.txt", ///
			cells( b(star fmt(%9.4f)) se(par(`"="("'`")""'))) ///
			title("table 1: 4 decimals") style(tab) keep(year cyear*) ///
			stats(r_estimate r_se N N_clust ymean19621971, fmt(3 3 0 0 3)) label collabels(, none) ///
			starlevels(* .10 ** .05 *** .01) `replaceappend'
		estimates clear	
	}
end

* ------------------------------------------------------------
* tableImpact
* Table 2: Main causal result - CWA grant impact on water quality
* Triple-difference: downstream x facility FE x basin-year FE
* Key coefficient: downstreamXcumulgrants
* Identifies grants' effect by comparing downstream vs upstream
* monitors before and after grant receipt, within facility-basin
* ------------------------------------------------------------
cap pr drop tableImpact
pr de tableImpact
	foreach p in "fishable" "swimmable" "bod" "do_perc_plusmgl" "fecalcoliform" "tss" {

		if "`p'" == "fishable" | "`p'" == "swimmable" u "${data}/water_quality/ddd_fishableswimmable.dta", clear
		if "`p'" != "fishable" & "`p'" != "swimmable" u "${data}/water_quality/ddd_`p'.dta", clear

		if "`p'" == "fishable" | "`p'" == "swimmable" g resultvalue = not`p'	
		
		reghdfe resultvalue downstreamXcumulgrants tmean prcp [aw=Nobs], ///
			absorb(id_facilityXdownstream id_facilityXyear downstreamXid_basinXyear) ///
			vce(cluster id_watershed) 
			est store m1_`p'
		su resultvalue if e(sample) & baseline == 1
			estadd scalar ymean = r(mean)
		}

	estout m1_* ///
	using "${results}/tables/t2.txt", ///
		cells( b(star fmt(%9.3f)) se(par(`"="("'`")""'))) ///
		title("table 2: `p'") style(tab) keep(downstreamXcumulgrants) ///
		stats(N N_clust ymean, fmt(0 0 3) labels(N "Clusters")) label collabels(, none) ///
		starlevels(* .10 ** .05 *** .01) replace
	estimates clear	
end

* ------------------------------------------------------------
* tableCosteff
* Table 3: Cost-effectiveness of CWA grants
* Converts treatment effect into miles of fishable/swimmable water
* Divides total program cost by water quality improvement
* ------------------------------------------------------------
cap pr drop tableCosteff
pr de tableCosteff
	mat M = J(25,25,.)

	foreach col in 1 3 5 {
		
		u "${data}/combined/cost_effectiveness.dta", clear
		
		if `col' == 1 keep if plantswPollData == 1
		if `col' == 3 keep if plantswLatLon == 1
		if `col' == 5 replace lengthmiles = 25

		replace lengthmiles = 25 if lengthmiles > 25 & lengthmiles < .
			
		loc b  = .024
		loc se = .005
		
		g miles_made_fishable     = lengthmiles * Ngrants * `b'
		g miles_made_fishable_lo  = lengthmiles * Ngrants * (`b' - (1.96*`se'))
		g miles_made_fishable_hi  = lengthmiles * Ngrants * (`b' + (1.96*`se'))

		loc b  = 0.681
		loc se = 0.206
		
		g miles_made_doPct     = lengthmiles * Ngrants * `b' / 10 
		g miles_made_doPct_lo  = lengthmiles * Ngrants * (`b' - (1.96*`se')) / 10
		g miles_made_doPct_hi  = lengthmiles * Ngrants * (`b' + (1.96*`se')) / 10

		collapse (sum) *_real miles_made_*

		g muni_copay_real = foia_localfed_dollars_real - foia_dollars_real
		egen cost = rowtotal(foia_localfed_dollars_real om_real)

		foreach v in cost foia_dollars_real muni_copay_real om_real {
			replace `v' = `v' * 1000
			}
		
		mat M[1,`col']   = cost[1]/(30*miles_made_fishable[1])
		mat M[2,`col']   = cost[1]/(30*miles_made_fishable_hi[1])
		mat M[2,`col'+1] = cost[1]/(30*miles_made_fishable_lo[1])
		mat M[4,`col']   = cost[1]/(30*miles_made_doPct[1])
		mat M[5,`col']   = cost[1]/(30*miles_made_doPct_hi[1])
		mat M[5,`col'+1] = cost[1]/(30*miles_made_doPct_lo[1])
		mat M[7,`col']  = cost[1]
		mat M[8,`col']  = foia_dollars_real[1]
		mat M[9,`col']  = muni_copay_real[1]
		mat M[10,`col'] = om_real[1]
		mat M[12,`col']   = miles_made_fishable[1]
		mat M[15,`col']   = miles_made_doPct[1] 
	}

	set linesize 255
	svmat M
	format M* %25.2f
	log using "${results}/tables/t3.txt", replace t
	l M*, clean
	log c
end

* ------------------------------------------------------------
* tablePassthru
* Table 4: Fiscal pass-through of federal grants
* Tests whether federal CWA grants crowd out or stimulate
* local sewerage capital spending (flypaper effect)
* ------------------------------------------------------------
cap pr drop tablePassthru
pr de tablePassthru
	u "${data}/local_gvt_finance/local_gvt_finance_combined.dta", clear

	xi: areg seweragecapoutlay_cumul foia_dollars_cumul i.year ///
		, absorb(id_city) cluster(id_city)
		est store m1
	xi: areg seweragecapoutlay_real_cumul foia_dollars_real_cumul i.year ///
		, absorb(id_city) cluster(id_city)
		est store m2
	xi: areg seweragecapoutlay_real_cumul foia_dollars_real_cumul i.id_city ///
		, absorb(id_basinXyear) cluster(id_city)
		est store m3
	xi: areg seweragecapoutlay_real_cumul foia_dollars_real_cumul i.id_city ///
		[pw=1/propensityScore], absorb(id_basinXyear) cluster(id_city)
		est store m4
	xi: areg seweragecapoutlay_cumul foia_localfed_dollars_cumul i.year ///
		, absorb(id_city) cluster(id_city)
		est store m5
	xi: areg seweragecapoutlay_real_cumul foia_localfed_dollars_real_cumul i.year ///
		, absorb(id_city) cluster(id_city)
		est store m6
	xi: areg seweragecapoutlay_real_cumul foia_localfed_dollars_real_cumul i.id_city ///
		, absorb(id_basinXyear) cluster(id_city)
		est store m7
	xi: areg seweragecapoutlay_real_cumul foia_localfed_dollars_real_cumul i.id_city ///
		[pw=1/propensityScore], absorb(id_basinXyear) cluster(id_city)
		est store m8
		
	estout m* ///
	using "${results}/tables/t4.txt", ///
		cells( b(star fmt(%9.2f)) se(par(`"="("'`")""'))) ///
		title("table 4") style(tab) keep(foia_*) ///
		stats(N N_clust ymean, fmt(0 0 3) labels(N "Clusters")) label collabels(, none) ///
		starlevels(* .10 ** .05 *** .01) replace
end

* ------------------------------------------------------------
* tableHousing
* Table 5: Housing value capitalization of water quality
* Hedonic pricing: cleaner water downstream capitalized into
* property values. Identifies WTP for water quality improvement.
* ------------------------------------------------------------
cap pr drop resHousing
pr de resHousing
	if `2' == 1 reghdfe `1' hasgrant_cumul          [aw = weight_`1'], absorb(id_facility id_basinXyear) vce(cluster id_watershed) 
	if `2' >= 2 reghdfe `1' hasgrant_cumul housex_* [aw = weight_`1'], absorb(id_facility id_basinXyear) vce(cluster id_watershed) 
end

cap pr drop tableHousing
pr de tableHousing
	loc i = 1
	foreach depVar in lnmeanval lnmeanrent lntothsun lntotval {
	forv column = 1/4 {
		u "${data}/combined/homevalues.dta", clear
		keep if column == `column'
		resHousing `depVar' `column'
			est store m`i'
			loc i = `i' + 1
	}
	}

	estout m* ///
	using "${results}/tables/t5.txt", ///
		cells( b(star fmt(%9.6f)) se(par(`"="("'`")""'))) ///
		title("table 5: `p'") style(tab) keep(hasgrant_cumul) ///
		stats(N N_clust, fmt(0 0 3 3 3) labels(N "Clusters")) label collabels(, none) ///
		starlevels(* .10 ** .05 *** .01) replace
end

* ------------------------------------------------------------
* tableCB
* Table 6: Cost-benefit analysis
* Compares total program cost to housing value benefits
* Discount rate 7.85%, 30-year horizon
* ------------------------------------------------------------
cap pr drop tableCB
pr de tableCB
	mat M = J(100,100,.)

	forv col = 1/4 {

		if `col' == 1 loc b  = 0.002486
		if `col' == 1 loc se = 0.001271
		if `col' >= 2 loc b = 0.00024
		if `col' >= 2 loc se = 0.000328
		if `col' >= 3 loc b_rental = -0.00012
		if `col' >= 3 loc se_rental = 0.000158

		u "${data}/combined/costbenefit.dta", clear
		keep if column == `col'
		
		g benefit    = homevalues *  `b'  * hasgrant / 1000000000
		g benefit_se = homevalues *  `se' * hasgrant / 1000000000 

		replace benefit    = 0 if benefit >= .
		replace benefit_se = 0 if benefit_se >= .

		if `col' >= 3 {
			g rental_payout = (rents * hasgrant / 1000000000)  
			g rental_pdv    = rental_payout * ((1-(1.0785^(-30)))/0.0785) * `b_rental' 
			g rental_pdv_se = rental_payout * ((1-(1.0785^(-30)))/0.0785) * `se_rental'
			replace benefit    = benefit + rental_pdv 
			replace benefit_se = sqrt(benefit_se^2 + rental_pdv_se^2)
			}

		g df = 1
		collapse (sum) benefit benefit_se cost_fed cost_loc cost_om cost df

		g ratio    = benefit    / cost
		g ratio_se = benefit_se / cost
		
		su df
		loc df = r(mean)

		mat M[1,`col']  = ratio[1]
		mat M[2,`col']  = ratio_se[1]
		loc tstat0 =  ratio[1]   /ratio_se[1]
		loc tstat1 = (ratio[1]-1)/ratio_se[1]
		mat M[3,`col']  = 2 * ttail(`df'-1,abs(`tstat0'))
		mat M[4,`col']  = 2 * ttail(`df'-1,abs(`tstat1'))
		mat M[6, `col']  = benefit[1]
		mat M[8,  `col']  = cost_fed[1] 
		mat M[9,  `col']  = cost_loc[1]
		mat M[10, `col']  = cost_om[1] 
		mat M[11, `col']  = cost[1]

		loc col = `col' + 1
	}

	svmat M
	keep M*
	format * %25.2fc
	keep in 1/12
	outsheet using "${results}/tables/t6.txt", replace
end

tableTrends
tableImpact
tableCosteff
tablePassthru
tableHousing
tableCB