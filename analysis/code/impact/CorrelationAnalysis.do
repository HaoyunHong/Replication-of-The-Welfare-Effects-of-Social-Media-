/* CorrelationAnalysis.do */
* This file compares the experimental SWB results to conditional correlations. 
* It is called by ImpactAnalysis.do

foreach x in "" 0 1 {
	local vs_swb`x' "swb_happy`x' swb_swl`x' swb_lns`x' swb_eurhappsvy_4`x' swb_eurhappsvy_5`x' swb_eurhappsvy_6`x' swb_eurhappsvy_7`x' happy_sms_summary`x' pos_emotion_sms_summary`x' lonely_sms_summary`x' index_swb`x'"
}

*** Get effect on FB minutes per day
est restore fb_min_wins // this should be the following reg: ivreg2 fb_min_wins $X fb_min_wins_b index_sub_time_b (D=T) if sample_main==1, robust
gen InSampleTemp = e(sample) // This ensures that we're using the same sample for the correlation analysis as we do for the experimental analysis

*** Get baseline FB minutes normalized by effect size
gen fb_min_wins_b_n = fb_min_wins_b / _b[D]

*** Run regressions to get correlations
foreach var in `vs_swb' { 
	* Confirm that the baseline variables are also normalized.
		* Note that SD isn't exactly 1 because these are normalized by Control group endline SD. For text messages, there is noise at baseline, so the SD is larger -- around 1.4
	sum `var'_b if InSampleTemp==1
	assert r(sd) > 0.6 & r(sd) < 1.5

	*Standardize names
	capture gen D_`var' = fb_min_wins_b_n
	replace D_`var' = fb_min_wins_b_n
	local label : variable label `var'
	label var D_`var' "`label'"

	* Regression
	reg `var'_b D_`var', robust, if InSampleTemp==1
	est store `var'0
	reg `var'_b D_`var' $DemographicVars, robust, if InSampleTemp==1
	est store `var'1
}

coefplot (`vs_swb', label("Experimental" "estimates") mcolor(dknavy)) ///
     	 (`vs_swb0', label("Unconditional" "correlations") msymbol(D) mlcolor(maroon) mfcolor(white)) ///
		 (`vs_swb1', label("Conditional" "correlations") msymbol(S) mlcolor(green) mfcolor(white)), ///
		 keep(D*) coeflabels(, labsize(medsmall)) graphregion(color(white)) legend(cols(3) size(small)) ///
		 xtitle("Treatment effect (standard deviations)", size(medsmall)) xline(0, lwidth(thin)) xscale(range(-.2 .3)) xlabel(-.2(.1).3) 
graph export "$output/Correlation_analysis.pdf", replace
