/* L2Analysis.do */
* This file creates L2 tables
* It is called by ImpactAnalysis.do

***********************************
*** Merge quality table ***
***********************************
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1
sum vote_2018, detail

gen first="yes"
gen middle="no"
gen last="yes"
gen birth="no"
gen zip="no"
gen stt="no"
replace middle="yes" if merge_quality<4 | merge_quality==6 | merge_quality==7
replace birth="yes" if merge_quality<3 | merge_quality==4 | merge_quality>6
replace zip="yes" if merge_quality==1 | (merge_quality>2 & merge_quality<6)
replace stt="yes" if merge_quality==2 | merge_quality==6
foreach y in first middle last birth zip stt {
	replace `y'="" if found_inL2!=1
}

* count additional merges per merge type
gen tot=.
forvalues x=1/8 {
	gen temp=0
	replace temp=1 if merge_quality==`x'
	egen tot_`x'=total(temp)
	drop temp
	replace tot=tot_`x' if merge_quality==`x'
}
duplicates drop merge_quality, force
keep merge_quality first middle last birth zip stt tot

drop if merge_quality==.
sort merge_quality

lab var tot "Additional number \\ of people matched"
lab var merge_quality "Match quality"
lab var first "First name"
lab var middle "Middle initial"
lab var last "Last name"
lab var birth "Birth year"
lab var zip "Zip code"
lab var stt "State"

texsave using "$output/l2_merge_summary.tex", varlabels replace frag

***********************************
*** Testing for merge selection ***
***********************************
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1
lab var found_inL2 "Found a match"

* 1) Regression of merge on treatment indicator
est clear
eststo: reg found_inL2 T, robust
esttab using "$output/l2_merge_selection.tex", replace ///
    b(%8.2f) se(%8.2f) ///
    stats(N, ///
          l("Observations") ///
          fmt(%8.0fc)) ///
    mtitle("Found a match") nonumber ///
    label nostar nogaps nonotes


* 2) Balance table
keep if found_inL2==1
iebaltab age hhld_inc college male white age republican_polar ///
	democrat_polar vote_2018_b, ///
	grpvar(T) order(1 0) pttest vce(robust) stdev grplabels(1 Treatment @ 0 Control)  ///
	savetex("$output/l2_merge_balance.tex") ///
	replace rowvarlabel tblnonote onenrow format(%8.2fc)

***********************************
*** Outcome Regression Robustness ***
***********************************
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1

lab var vote_2018_b "Voted in 2016"

foreach yvar in vote_2018 {
	capture gen D_`yvar'        = D        // Capture in case variable already exists
	capture gen T_`yvar'        = T        // Capture in case variable already exists
	label var D_`yvar'          "Share of time deactivated"
}

* 3 specifications:
est clear
local spec IV
local sample main
replace weight_main = 1
local yvar vote_2018
local BaselineVars "vote_2018_b"
local if ""

forvalues num = 1/3 {
	if `num' == 2 {
		foreach time in "" "_b" {
			replace vote_2018`time'=0 if missing(vote_2018`time') // assume who didn't merge didn't vote
		}
	}
	if `num' == 3 {
		local if "& merge_quality == 1"
	}

	include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"
	est store m`num'
	sum vote_2018 if e(sample) & T == 0
	estadd scalar votemean = r(mean)
}

esttab m1 m2 m3 using "$output/l2_reg_specifications.tex", replace ///
	keep(D_*) b(%8.2f) se(%8.2f) ///
    stats(N votemean, ///
          l("Observations" "Control group mean") ///
          fmt(%8.0fc %8.2fc)) ///
    mtitles("\shortstack{Those with\\match}" "Full sample" "\shortstack{Those with high\\quality match}") ///
    noconstant label nostar nogaps nonotes

***********************************
*** Self-reports vs. administrative records ***
***********************************
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1

keep if unique_merge==1
lab var vote_yesno "Voted (self report)"
lab var vote_2018 "Voted (administrative records)"
tab vote_yesno vote_2018

lab def vote 0 "\shortstack{Administrative records:\\ Didn't vote}" 1 "\shortstack{Administrative records:\\ Did vote}", replace
lab val vote_2018 vote

est clear
estpost tabstat vote_yesno, by(vote_2018) nototal statistics(mean)
esttab using "$output/Voting_self_vs_administrative.tex", replace ///
	cells(mean(label("Mean self-reported voting") fmt(%8.2fc))) nomtitle ///
    nonumber noobs label varlabels(`e(labels)')
