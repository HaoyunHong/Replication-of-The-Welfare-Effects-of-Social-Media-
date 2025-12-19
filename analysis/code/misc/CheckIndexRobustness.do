********************************************************************************
* CheckIndexRobustness.do
*
* Robustness checks for polarization index
********************************************************************************

********************************************************************************
* Define environment
********************************************************************************
adopath + "../lib/ado"
yaml read YAML using "../config.yaml"
yaml read YAML_user using "../config_user.yaml"
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/SetGlobals.do"

global data "input/data"
global intermediate "input/data_output"
global output "output/Main_specification"
global spec_output "output"

// set graph off
global times "$\times$"
yaml global X = YAML.metadata.regression.X

********************************************************************************
* Polarization index robustness checks
********************************************************************************

* Define variable sets
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/DefineVarsets.do"

* Load data
local sample "main"
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_`sample' == 1
replace weight_`sample' = 1
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/LabelVariables.do"

* Run regressions
foreach spec in IV {
  foreach var in `varset_polarize' {
    local yvar index_`var'
	local BaselineVars "`yvar'_b"
	local if ""
	
    capture gen D_`yvar' = D
    capture gen T_`yvar' = T

    include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"

    est store `var'
  }
}

* Record coefficients
local mat_length = 0
foreach var in `varset_polarize' {
	local mat_length = `mat_length' + 1
}

foreach matname in mean sd max {
  mat my`matname' = J(1,`mat_length',.)
  mat rownames my`matname' = `matname'
  mat colnames my`matname' = `varset_polarize'
}

local mat_counter = 1
foreach yvar in `varset_polarize' {
  est restore `yvar'
  mat mymean[1, `mat_counter'] = _b[D_index_`yvar']
  mat mysd[1, `mat_counter'] = _se[D_index_`yvar']
  local pvalue = 2 * ttail(e(N) - e(df_m), abs(_b[D_index_`yvar']/_se[D_index_`yvar']))
  mat mymax[1, `mat_counter'] = `pvalue'
  local mat_counter = `mat_counter' + 1
}

* Export table
estpost tabstat `varset_polarize', statistics(mean, sd, max) columns(statistics)
foreach value in mean sd max {
  estadd mat `value' = my`value', replace
}
est store polarize_vars
esttab polarize_vars using "$output/polarize_index_robustness.tex", ///
    label cells((mean(fmt(%8.2fc)) sd(fmt(%8.2fc)) max(fmt(%8.2fc)))) ///
    collabels("\shortstack{Treatment\\effect}" "\shortstack{Standard\\error}" "\shortstack{P-value}") ///
    replace nomtitle nonumbers compress
	
********************************************************************************
* Alternative issue polarization calculations
********************************************************************************

* Load data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1

* Clean data
foreach sd in "" _sigma1 {
    sum issue_polar`sd' if T == 0
    foreach time in "" _b {
        replace issue_polar`sd'`time' = (issue_polar`sd'`time' - r(mean)) / r(sd)
	}
}

* Run regressions
foreach yvar in issue_polar issue_polar_sigma1 {
	* IV
	ivreg2 `yvar' $X `yvar'_b index_polarize_b (D = T), robust
	est store est_`yvar'
}

* Export table
esttab est_issue_polar est_issue_polar_sigma1 ///
	using "$output/AlternativeIssueIndex.tex", se replace ///
	mtitle("\shortstack{Primary specification\\(standard deviation\\weighted)}" "\shortstack{Robustness check\\(equally weighted)}") ///
	keep(D) ///
	nostar nonote b(%8.2f) label ///
	stats(N, l("Observations") fmt(%8.0fc))

