********************************************************************************
* BEG2018Replication.do
*
* Apply the Brynjolfsson et al. (2018) model to experiment data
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

* Load BEG data
use "$data/BEG_2018/BEG_2018_data.dta", clear

* Convert EUR to USD
preserve
keep price *prof* // Professional sample prices already in USD
tempfile us_sample
save `us_sample'
restore

local exchange_rate = 1.147 // July 2017 EUR-USD exchange rate
keep price *stud* // Student sample prices need to be converted to USD
replace price = price*`exchange_rate'
replace price = round(price)
drop if BDM_students == . & SBDC_students == .
merge 1:1 price using `us_sample'
drop _merge
sort price
tempfile BEG_data
save `BEG_data'

* Load experiment data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear
keep id T v wta2 wta3 price lowqual
keep if v != . & lowqual == 0 // Keep everyone who reported a WTA1

********************************************************************************
* Replicate BEG Figures 5 & 6
********************************************************************************

// Note: Our demand curve looks almost identical to BEG Figures 5 & 6

* Count number of observations
gen ind = 1
sum ind
gen n = r(sum)
drop ind

* Create price vector
gen E = _n
replace E = E - 1
replace E = E[_n-1] + 10 if _n > 2
replace E = E - 1 if _n > 2
replace E = . if E > 580
replace E = 1000 if E[_n-1] == 580
gen keep = .
gen logE = log(E)

gen intercept = 1.49 // From BEG
gen slope = -0.4 // From BEG
gen beg_keep = intercept + slope*logE
replace beg_keep = exp(beg_keep) / (1 + exp(beg_keep))

quietly forvalues x = 1/61 {
	gen ind = 0
	replace ind = 1 if v < E[`x']
	egen temp = total(ind)
	replace keep = (n - temp) / n if _n == `x'
	drop temp ind	
}

tempfile forlater
save `forlater'

drop if E == .
keep E keep logE intercept slope beg_keep

* Merge in BEG data
rename E price
merge 1:1 price using `BEG_data'
drop _merge
rename price E
sort E

foreach var in keep beg_keep BDM_students SBDC_students SBDC_2016_professionals SBDC_2017_professionals {
	replace `var' = `var'*100
}

drop if E > 580

* Plot demand curves
twoway (scatter E keep, msymbol(diamond) connect(l) msize(small))  (scatter E SBDC_2017_professionals, msymbol(circle) msize(medsmall)) ///
	(scatter E BDM_students, msymbol(square) connect(l) lp(dash) msize(small)) (scatter E SBDC_students, msymbol(triangle) connect(none) msize(small)) ///
	, ytitle("Price ($)") xlabel(0(10)100) ylabel(0(50)600, angle(0)) ///
	graphregion(color(white)) xtitle("Percent who keep Facebook")  ///
	legend(symxsize(small) size(small) rows(2) label(1 "Our sample")  label(2 "BEG (2018) US online panel, TIOLI") label(3 "BEG (2018) European students, BDM") label(4 "BEG (2018) European students, TIOLI") )
graph export "$spec_output/BEG_replication/BEGDemandCurves.pdf", replace

********************************************************************************
* Replicate BEG Figure 9
********************************************************************************

// Load data
use `forlater', clear

foreach var in keep beg_keep {
	replace `var' = `var'*100
}

// Compute percent who prefer to keep FB at $50

* Keep only participants who reported WTA2
drop if wta2 == . 

* Switch to 2 observations per participant: 4-week horizon and 8-week horizon
expand 2, gen(dup)
gen horizon = 1
replace horizon = 2 if dup == 1
lab define hor 1 "4 weeks" 2 "8 weeks"
lab value horizon hor

* Compute 8-week WTA
gen sum = v + wta2 // This is technically a bit different from 8-week WTA b/c it's 4-week WTA plus marginal WTA for additional 4 weeks
replace sum = . if v >= price // 8-week WTA is only elicited for those who are asked to deactivate in first 4 weeks

* Create indicator for whether participant prefers to keep FB when offered $50
gen keep_at_50 = 0
replace keep_at_50 = 1 if v > 50 // This group won't accept $50 for 4 weeks (and thus also not 8 weeks)
replace keep_at_50 = 1 if horizon == 2 & sum > 50 & sum != . // This group won't accept $50 for 8 weeks, but will accept for 4 weeks
replace keep_at_50 = . if horizon == 2 & v <= 50 & sum == .  // This group we don't know, need to interpolate

/*
For participants with v <= $50, but v >= price, we need to estimate 
their valuation for 8 weeks, using the distribution of 8-week valuations 
among those with v < $50 and v < price
*/
gen ind = .
replace ind = 0 if v <= 50 & v < price & horizon == 2
replace ind = 1 if sum > 50 & v < price & horizon == 2 & sum != .
sum ind
gen share = r(mean) // Compute share of participants whose 8-week valuation is >$50, among those with v < $50 who were assigned to 4-week deactivation

replace ind = .
replace ind = 1 if v <= 50 & v >= price & horizon == 2
sum ind
gen nn = r(sum) // Number of participants with v <= $50 who weren't assigned to 4-week deactivation
gen one = nn*share // Estimated number of above mentioned participants who have 8-week valuation > $50
gen temp = 0
bysort ind: replace temp = 1 if _n < one
replace keep_at_50 = temp if horizon == 2 & v <= 50 & sum == .
drop temp ind nn one share

* Calculate true rejection rate
bysort horizon: egen mean_true = mean(keep_at_50)
duplicates drop horizon, force
keep horizon mean_true /* log_* b_* */

// Fitted logit model of valuation as function of time
/* 
Brynjolfson et al. study:
    sample:  online survey participants (including those with no FB account)
    setting: hypothetical take-it-or-leave-it offer of $50
	         in exchange for FB deactivation for varying time frames 
    model:   reject_i = b_0 + b_1*log(time_i)+ b_2*[log(time_i)]^2
    note: 	 we cannot re-run their logit estimation because we only have 
             2 time points (and thus cannot estimate a quadratic in time)
*/

* Parameter estimates from BEG
gen b_0 = -1.650
gen b_1 = .137
gen b_2 = .025
		
* Convert our time horizon to days as opposed to months, and create log and quadratic terms
gen time	   = horizon*30
gen log_time   = log(time)
gen log_time_2 = log_time^2
drop horizon

* Adjust intercept b_0 to fit our acceptance rate at $50 for 4 weeks of deactivation
sum mean_true if time == 30
local tt = r(mean) // This is our target
sort time
gen rhs = b_1*log_time + b_2*log_time_2
replace rhs = . if time == 60

mata: mata clear  
mata 
function myfunc(p) return((exp(p) / (1 + exp(p))) - `tt')

mm_root(p = ., &myfunc(), -100, 100, 0, 1000)  // Range 0 to +100
p // .3917363022
M = p
st_numscalar("tmp", M)

end

gen b_0_adj = tmp - rhs
sort b_0_adj
replace b_0_adj = b_0_adj[_n-1] if b_0_adj == .

* Caculate model-estimated rejection rate at $50 for all sorts of time horizons
expand 363 if time == 30, gen(dup)
replace mean_true = . if dup == 1
sort dup
replace time = _n if _n > 2
replace time = time - 2 if _n > 2
replace time = 363 if time == 30 & dup == 1
replace time = 364 if time == 60 & dup == 1
replace log_time = log(time)
replace log_time_2 = log_time^2
replace rhs = b_0_adj + b_1*log_time + b_2*log_time_2 // Need to transform back to fractions
gen mean_model = exp(rhs) / (1+exp(rhs))
replace rhs = b_0 + b_1*log_time + b_2*log_time_2 // Let's do the original model, too
gen mean_model_unadjusted = exp(rhs)/(1 + exp(rhs))

sort time

sum mean_true mean_model if time == 60

/*
Take-away: 
  - Our slope/convexity is much more pronounced than that in BEG
  - This mis-match makes sense, since their sample includes those who don't
    have FB and thus are insensitive to the time horizon
*/

* Export figure
twoway (line log_time mean_model_unadjusted) (line log_time mean_model) (scatter log_time mean_true) ///
	, xtitle("% keep FB at price $50") ///
	ylabel(0 "1" 0.69 "2" 1.61 "5" 2.3 "10" 3 "20" 3.91 "50" 5.3 "200") ///
	graphregion(color(white)) ytitle("Time in days (log)") ///
	legend(label(1 "Unadjusted model") label(2 "Intercept-adjusted model") label(3 "Data"))
graph export "$spec_output/BEG_replication/fig9_demand_by_duration.pdf", replace

// Note: BEG don't allow for convexity to be a function of E
