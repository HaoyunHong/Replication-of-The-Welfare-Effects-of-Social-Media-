********************************************************************************
* CheckMobileMinutes.do
*
* Robustness checks for mobile minutes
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

********************************************************************************
* Analysis
********************************************************************************

* Load data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1
keep if fb_app == "yes"

* Clean data
foreach x in _b "" {
	gen mobile_minutes_ipho`x' = cond(mm_from_battery`x' == 1, mobile_minutes_wins`x', .)
}

gen mobile_minutes_wins_sample = 1
gen mobile_minutes_ipho_sample = 0
replace mobile_minutes_ipho_sample = 1 if mm_from_battery_b == 1 // In iPhone sample if reported FB hours from iPhone settings app at midline

* Run regressions
foreach yvar in mobile_minutes_wins mobile_minutes_ipho { // Effects on non-normalized mobile minutes
	* IV
	ivreg2 `yvar' $X `yvar'_b (D = T), robust
	est store est_`yvar'

	sum `yvar' if T == 0
	estadd scalar ControlMean = r(mean)

	leebounds `yvar' T, cieffect, if `yvar'_sample == 1 // Note: heterogeneous selection direction across strata, so we don't tighten on $X
	mat b = e(b)
	local lee_lower = b[1,1]
	local lee_upper = b[1,2]

	local ci_lower = e(cilower)
	local ci_upper = e(ciupper)

	* ITT
	reg `yvar' T $X `yvar'_b, robust, if `yvar'_sample == 1
	est store ITT_`yvar'

	sum `yvar' if T==0
	estadd scalar ControlMean = r(mean)

	estadd scalar lee_lower = `lee_lower'
	estadd scalar lee_upper = `lee_upper'

	estadd scalar CILB = `ci_lower'
	estadd scalar CIUB = `ci_upper'
}

esttab est_mobile_minutes_wins ITT_mobile_minutes_wins est_mobile_minutes_ipho ITT_mobile_minutes_ipho ///
	using "$output/Mobile_minutes.tex", se replace ///
	mtitle("\shortstack{Full\\sample\\LATE}" "\shortstack{Full\\sample\\ITT}" ///
	"\shortstack{iPhone\\only\\LATE}" "\shortstack{iPhone\\only\\ITT}") ///
	keep(D T) ///
	nostar nonote b(%8.2f) label ///
	stats(N ControlMean lee_lower lee_upper CILB CIUB, l("Observations" "Control group endline mean" ///
	"Lee (2009) treatment effect lower bound" "Lee (2009) treatment effect upper bound" /// 95\% confidence interval lower bound
	"Lee (2009) 95\% confidence interval lower bound" "Lee (2009) 95\% confidence interval upper bound") ///
	fmt(%8.0fc %8.1f %8.2f %8.2f %8.2f))
