/* MakeDescriptiveTables.do */
* This file creates descriptive tables
* It is called by ImpactAnalysis.do

tempfile temporary
save `temporary'

local times_tmp "$times"
global times "$\times$"

local sub_newspol_vars = "`varset_sub_time' `varset_social' `varset_sub_news' `varset_news' `varset_voting' `varset_polarize'"
local swbsocial_others_vars = "`varset_swb' `varset_postexp' `varset_fbopinions' `varset_secondary'"
local indices_set = "index_sub_time index_social index_sub_news index_news index_voting index_polarize index_swb index_postexp index_fbopinions"

local mat_length = 0
foreach var in `sub_newspol_vars' {
	local mat_length = `mat_length' + 1
}

foreach matname in count mean Var min max sum range {
  mat `matname'_np = J(1,`mat_length',.)
  mat rownames `matname'_np = `matname'
  mat colnames `matname'_np = `sub_newspol_vars'
}

local mat_length = 0
foreach var in `swbsocial_others_vars' {
	local mat_length = `mat_length' + 1
}

foreach matname in sd count mean Var min max sum range {
  mat `matname'_ss = J(1,`mat_length',.)
  mat rownames `matname'_ss = `matname'
  mat colnames `matname'_ss = `swbsocial_others_vars'
}

local mat_length = 0
foreach var in `indices_set' {
	local mat_length = `mat_length' + 1
}

foreach matname in mean min max sum pvalues {
  mat `matname'_idx = J(1,`mat_length',.)
  mat rownames `matname'_idx = `matname'
  mat colnames `matname'_idx = `indices_set'
}

local mat_length = 0
foreach var in `sub_newspol_vars' `swbsocial_others_vars' {
	local mat_length = `mat_length' + 1
}
mat pvalues = J(1,`mat_length',.)

u "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear

** Compute Sample size counts for Table 1
* Completed pre-screen survey: number of people who answered the last question in the pre-screen survey (fb_minutes_prescreen) and were shown the consent form
* Notice: the variable finished_prescreen is not the right variable for this purpose. That variable also includes giving an answer to the consent form

keep if !mi(fb_minutes_prescreen)
count

* Among those, US resident and at least 18 years old
keep if country_prescreen=="united states of america" & yob_prescreen<2000 & yob_prescreen>1900
count

* Among those, FB minutes >15 and <=600
keep if fb_minutes_prescreen>15 & fb_minutes_prescreen<=600
count

* Among those, consented to participate
keep if consent1=="continue"
count

* Among those, finished BL (note that we had various screening conditions during BL that weeded people out of the survey at various stages)
keep if (consent_final=="yes" | consent_final_confir=="no. i want to remain in the study.")
count

* Among those, had valid BL data (i.e. everyone invited to midline and eligible for a $102 price draw)
keep if qualified==1 & progress_b==100 & lowqual==0
count

* Among those, started Midline
keep if !mi(startdate_midline)
count

* Among those, received a price offer (note bene: in the code, the variable "randomized" is an indicator for "received a price offer". See lines 522-523 of DataPrepMasterFile.do. In Table 1, "were randomized" is defined as having a valid baseline survey and being included in the code that generated the stratified randomization. The two numbers are different for the following reason: some people were included in the code that generated the stratified randomization -- i.e. we had generated a price offer for them -- but dropped out in the midline survey before actually seeing their price offer)
keep if randomized==1
count

* Among those, in impact evaluation sample
count if sample_main==1

* Started Endline, and had been eligible for randomization
count if !mi(startdate)

* Among those, finished EL
count if !mi(startdate) & no_endline==0

* Among those, in impact evaluation sample
count if !mi(startdate) & no_endline==0 & sample_main==1

* Reported post-EL FB mobile app use (and report was valid, i.e. without missing info on whether in hours or minutes)
keep if !mi(mobile_minutes)
count

* Among those, in impact evaluation sample
keep if sample_main==1
count

** Fractions in Figure 1

u "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear

keep if v<102

tab price

tab price2


u "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main==1

** Make descriptive stats of baseline time use
estpost tabstat fb_min_wins_b read_news_wins_b leisure_sm_b leisure_oo_b leisure_tvm_b leisure_nns_b leisure_frf_b mobile_minutes_wins_b, ///
statistics(mean, sd, max, min) columns(statistics)

est store baseline_tab
esttab baseline_tab using "$output/baseline_time_use.tex", ///
label cells((mean(fmt(%8.1fc)) sd(fmt(%8.1fc)) min(fmt(%8.0fc)) max(fmt(%8.0fc)))) ///
collabels("\shortstack{Mean}" "\shortstack{Standard\\deviation}" "\shortstack{Minimum\\value}" "\shortstack{Maximum\\value}") ///
noobs replace nomtitle nonumbers compress

** Make descriptive stats of baseline news use by news source
estpost tabstat news_source_6_b tweets_b news_source_7_b news_source_8_b news_source_3_b news_source_4_b news_source_5_b news_source_1_b news_source_2_b, ///
statistics(mean, sd, max, min) columns(statistics)

est store bl_tab
esttab bl_tab using "$output/baseline_news_use.tex", ///
label cells((mean(fmt(%8.1fc)) sd(fmt(%8.1fc)) min(fmt(%8.0fc)) max(fmt(%8.0fc)))) ///
collabels("\shortstack{Mean}" "\shortstack{Standard\\deviation}" "\shortstack{Minimum\\value}" "\shortstack{Maximum\\value}") ///
noobs replace nomtitle nonumbers compress


** Make descriptive stats and estimate tables

local pvalue_counter = 1
foreach varset in sub_newspol_vars swbsocial_others_vars {
  if "`varset'" == "sub_newspol_vars" {
    local suffix np
  }
  else {
    local suffix ss
  }

  local mat_counter = 1
  foreach yvar in ``varset'' {
    est restore `yvar'_nn
    mat count_`suffix'[1, `mat_counter'] = e(N)
    mat mean_`suffix'[1, `mat_counter'] = _b[D_`yvar']
    mat Var_`suffix'[1, `mat_counter'] = _se[D_`yvar']
    local pvalue = 2 * ttail(e(N) - e(df_m), abs(_b[D_`yvar']/_se[D_`yvar']))
    est restore `yvar'
    mat min_`suffix'[1, `mat_counter'] = _b[D_`yvar']
    mat max_`suffix'[1, `mat_counter'] = _se[D_`yvar']
    mat sum_`suffix'[1, `mat_counter'] = `pvalue'
    mat pvalues[1, `pvalue_counter'] = `pvalue'
  	local mat_counter = `mat_counter' + 1
    local pvalue_counter = `pvalue_counter' + 1
  }
}

clear

mat pvalues = pvalues'
svmat float pvalues, name(pval)

include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/SharpenPValues.do"

mkmat bky06_qval, matrix(sharpened_vals)
mat sharpened_vals = sharpened_vals'

u "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main==1
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/LabelVariables.do"

local pvalue_counter = 1
foreach varset in sub_newspol_vars swbsocial_others_vars {
  if "`varset'" == "sub_newspol_vars" {
    local suffix np
  }
  else {
    local suffix ss
  }

  local mat_counter = 1
  foreach yvar in ``varset'' {
    mat range_`suffix'[1, `mat_counter'] = sharpened_vals[1, `pvalue_counter']
  	local mat_counter = `mat_counter' + 1
    local pvalue_counter = `pvalue_counter' + 1
  }

  estpost tabstat ``varset'' if T==0, statistics(mean, sd, max, min, count) columns(statistics)
  foreach value in count {
    estadd mat `value' = `value'_`suffix', replace
  }
  est store `varset'

  estpost tabstat ``varset'', statistics(mean, Var, max, min, sum, range) columns(statistics)
  foreach value in mean Var max min sum range {
    estadd mat `value' = `value'_`suffix', replace
  }
  est store `varset'_reg

  esttab `varset' using "$output/`varset'_descriptive_stats.tex", ///
  label cells((mean(fmt(%8.2fc)) sd(fmt(%8.2fc)) min(fmt(%8.0fc)) max(fmt(%8.0fc)) count(fmt(%8.0fc)))) ///
  collabels("\shortstack{Mean}" "\shortstack{Standard\\deviation}" "\shortstack{Minimum\\value}" "\shortstack{Maximum\\value}" "\shortstack{N in\\regression}") ///
  noobs replace nomtitle nonumbers compress

  esttab `varset'_reg using "$output/`varset'_estimates.tex", ///
  label cells((mean(fmt(%8.2fc)) Var(fmt(%8.2fc)) min(fmt(%8.2fc)) max(fmt(%8.2fc)) sum(fmt(%8.2fc)) range(fmt(%8.2fc)))) ///
  collabels("\shortstack{Treatment\\effect\\(original\\units)}" "\shortstack{Standard\\error\\(original\\units)}" "\shortstack{Treatment\\effect\\(SD units)}" ///
  "\shortstack{Standard\\error\\(SD units)}" "\shortstack{P-value}" "\shortstack{Sharpened\\FDR-\\adjusted\\q-value}") ///
  noobs replace nomtitle nonumbers compress
}

** Make and output index table

local mat_counter = 1
foreach idx in `indices_set' {
  est restore `idx'
  mat mean_idx[1, `mat_counter'] = _b[D_`idx']
  mat min_idx[1, `mat_counter'] = _se[D_`idx']
  local pvalue = 2 * ttail(e(N) - e(df_m), abs(_b[D_`idx']/_se[D_`idx']))
  mat max_idx[1, `mat_counter'] = `pvalue'
  mat pvalues_idx[1, `mat_counter'] = `pvalue'
  local mat_counter = `mat_counter' + 1
}

clear

mat pvalues_idx = pvalues_idx'
svmat float pvalues_idx, name(pval)

include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/SharpenPValues.do"

mkmat bky06_qval, matrix(sharpened_vals_idx)
mat sharpened_vals_idx = sharpened_vals_idx'

local mat_counter = 1
foreach idx in `indices_set' {
  mat sum_idx[1, `mat_counter'] = sharpened_vals_idx[1, `mat_counter']
  local mat_counter = `mat_counter' + 1
}

*************************
** Restore data
*************************

u `temporary', clear

* Make index labels not bold for table
foreach vset in $vset_list {
	if "`vset'" != "secondary" {
		label var index_`vset' "`indexname_`vset''"
	}
}

**********

estpost tabstat `indices_set', statistics(mean, min, max, sum) columns(statistics)
foreach value in mean min max sum {
  estadd mat `value' = `value'_idx, replace
}
est store indices

esttab indices using "$output/indices_estimates.tex", ///
label cells((mean(fmt(%8.2fc)) min(fmt(%8.2fc)) max(fmt(%8.2fc)) sum(fmt(%8.2fc)) )) ///
collabels("\shortstack{Treatment\\effect}" "\shortstack{Standard\\error}" "\shortstack{P-value}" "\shortstack{Sharpened\\FDR-adjusted\\q-value}") ///
noobs replace nomtitle nonumbers compress

est clear

**********

global times "`times_tmp'"
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/LabelVariables.do"

* Rebold index labels
foreach vset in $vset_list {
	if "`vset'" != "secondary" {
		label var index_`vset' "{bf:`indexname_`vset''}"
	}
}
