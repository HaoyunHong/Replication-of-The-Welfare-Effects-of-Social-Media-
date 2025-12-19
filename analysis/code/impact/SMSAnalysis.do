/* SMSAnalysis.do */
* This file produces all ATE and HTE figures for SMS results
* It is called by ImpactAnalysis.do

*******************************************************************************
*** Main regressions
*******************************************************************************

// Run regressions
foreach spec in IV IV_Usage {
	foreach var in happy_sms pos_emotion_sms lonely_sms  {
		foreach ptime in peak offpeak {
			rename `var'_`ptime'   `var'_temp // Change name to plot peak/offpeak together
			rename `var'_`ptime'_b `var'_temp_b

			local yvar `var'_temp
			generate_labeled_var, yvar(`yvar')

			local BaselineVars = "`yvar'_b index_swb_b" // Have baseline and index
			local if ""
			include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"

			rename `var'_temp   `var'_`ptime' // Change name back
			rename `var'_temp_b `var'_`ptime'_b

			est store `var'_`ptime'
		}
	}

	coefplot (happy_sms_offpeak pos_emotion_sms_offpeak lonely_sms_offpeak, label(Off-peak times) mlcolor(navy) mfcolor(white)) ///
			 (happy_sms_peak pos_emotion_sms_peak lonely_sms_peak, label(Peak use times) msymbol(S) mcolor(maroon)), ///
			 `keep_vars_1' `base_settings' coeflabels(, labsize(medsmall)) legend(size(small)) ///
			 xtitle("Treatment effect (standard deviations)", size(small)) ytitle(" ", height(16) orientation(vertical))
	export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("gph") root("sms") suffix("_HTE_combined")

	graph combine "$spec_output/`spec'/`weights'/use_`spec'_HTE_combined.gph"  ///
	              "$spec_output/`spec'/`weights'/news_`spec'_HTE_combined.gph" ///
		          "$spec_output/`spec'/`weights'/ap_`spec'_HTE_combined.gph"   ///
				  "$spec_output/`spec'/`weights'/sms_`spec'_HTE_combined.gph", ///
		          cols(1) graphregion(color(white)) ysize(9)
	export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("HTE_combined") suffix("")

	graph combine "$spec_output/`spec'/`weights'/age_`spec'_HTE_combined.gph"  ///
	              "$spec_output/`spec'/`weights'/wta_`spec'_HTE_combined.gph"  ///
		          "$spec_output/`spec'/`weights'/pol_`spec'_HTE_combined.gph" ///
							"$spec_output/`spec'/`weights'/weight_`spec'_HTE_combined.gph", ///
		          cols(2) graphregion(color(white)) ysize(11) xsize(16)
	export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("HTE_secondary_combined") suffix("")

	est clear
}

*******************************************************************************
*** Weekly averages
*******************************************************************************

foreach spec in IV {
	foreach var in happy pos_emotion lonely {
		forvalues x = 1/4 {
			foreach ptime in "" _peak _offpeak {
				rename `var'_sms`ptime'`x'   `var'_temp`x' // Change name to plot peak/offpeak together
				rename `var'_sms`ptime'`x'_b `var'_temp`x'_b

				local yvar `var'_temp`x'
				generate_labeled_var, yvar(`yvar')

				local BaselineVars = "`yvar'_b index_swb_b" // Have baseline and index
				local if ""
				include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"

				rename `var'_temp`x'   `var'_sms`ptime'`x' // Change name back
				rename `var'_temp`x'_b `var'_sms`ptime'`x'_b

				est store `var'`ptime'`x'
			}
		}

		if "`var'" == "happy" {
			local title  = "SMS happiness"
			local xtitle = `"xtitle("")"'
			local legend = "legend(off)"
		}
		if "`var'" == "pos_emotion" {
			local title  = "SMS positive emotion"
			local xtitle = `"xtitle("")"'
			local legend = "legend(off)"
		}
		if "`var'" == "lonely" {
			local title  = "SMS not lonely"
			local xtitle = "xtitle(Weeks after beginning of deactivation period)"
			local legend = `"legend(order(2 4) lab(2 "Received during off-peak usage") lab(4 "Received during peak usage"))"'
		}

		coefplot `var'1 `var'2 `var'3 `var'4, ///
		         vertical `keep_vars_1' nooffsets mcolor(navy) ciopts(lcolor(navy)) ///
				 graphregion(color(white)) bgcolor(white) coeflabels(, labsize(small)) legend(off) ///
				 title(`title', size(medium) color(black)) `xtitle' yline(0) ytitle("Effect (std dev)")
		graph save "$output/SMS_`var'.gph", replace

		coefplot (`var'_offpeak1 `var'_offpeak2 `var'_offpeak3 `var'_offpeak4, mlcolor(navy) mfcolor(white)) ///
				 (`var'_peak1 `var'_peak2 `var'_peak3 `var'_peak4, msymbol(S) mcolor(maroon)), ///
				 vertical `keep_vars_1' ///
				 graphregion(color(white)) bgcolor(white) coeflabels(, labsize(small)) `legend' ///
				 title(`title', size(medium) color(black)) `xtitle' yline(0, lwidth(vthin)) ytitle("Effect (std dev)")
		graph save "$output/SMS_`var'_HTE.gph", replace
	}

	graph combine "$output/SMS_happy.gph"       ///
	              "$output/SMS_pos_emotion.gph" ///
				  "$output/SMS_lonely.gph",     ///
		  cols(1) graphregion(color(white))
	export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("SMS") suffix("")

	graph combine "$output/SMS_happy_HTE.gph"       ///
	              "$output/SMS_pos_emotion_HTE.gph" ///
				  "$output/SMS_lonely_HTE.gph",     ///
		  cols(1) graphregion(color(white)) ysize(9)
	export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("SMS") suffix("_HTE")
}
