********************************************************************************
* L2MasterFile.do
*
* Anonymizes L2 data
********************************************************************************

********************************************************************************
* Define environment
********************************************************************************
adopath + "../../lib/ado"
yaml read YAML using "../../config.yaml"
yaml read YAML_user using "../../config_user.yaml"
include "../../lib/stata/SetGlobals.do"

global confidential_external "external/confidential_external"
global output "output"

*****************************************************

****** Anonymize L2 voting Data ***********
*****************************************************

foreach v in WY ND VT DC AK SD DE HI MT RI ID ME NH NM NE WV AR UT NV MS OK KS IA CT KY SC OR AL LA MN CO TN AZ MO MD MA IN WI WA VA GA NC NJ MI OH IL PA CT NY FL TX CA {
	import delim "$confidential_external/L2/`v'.csv", clear varn(1)
	drop voters_namesuffix
	tostring fecdonors_lastdonationdate middlename* lastname* firstname*, replace
	* remove date suffix from vote variables
	capture drop general_19*
	capture drop pri*
	capture drop presidential*
	capture drop consolidated*
	forvalues x=2000/2019 {
		capture ren general_`x'* general_`x'
		**Notice: We assume that if we didn't find somebody, that person didn't vote
		capture replace general_`x'=0 if missing(general_`x')
	}
	if "`v'"!="WY" {
		append using `temp'
	}
	tempfile temp
	save `temp'
}

egen voteid=group(lalvoterid)

* record whether variables match
foreach v in birthdate middlename1 state zip {
	gen `v'_match=0
	replace `v'_match=1 if `v'_x==`v'_y
}
ren state_y state_l2

* anonymize donation date data
gen temp=date(fecdonors_last,"MDY")
format temp %td
drop fecdonors_last
rename temp fec_lastdonationdate
gen fec_donated=0
replace fec_donated=1 if fec_lastdonationdate>date("20181011","YMD") // code donates as "yes" if donated since first day of deactivation period
replace fec_donated=0 if missing(fec_lastdonationdate)

keep id mergetype voteid state_l2 *_match general_* fec_donated

$save "$output/voting_anonymous.dta", replace // export anonymized data
