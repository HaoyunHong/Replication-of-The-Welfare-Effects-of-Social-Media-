* L2_merge_confidential_part1

********************************************************************************
* Define environment
********************************************************************************
adopath + "../../lib/ado"
yaml read YAML using "../../config.yaml"
yaml read YAML_user using "../../config_user.yaml"
include "../../lib/stata/SetGlobals.do"

global data_confidential "input/data_confidential"
global main_experiment "input/confidential_main"
global main_experiment_external "external/confidential_external"
global temp "temp"

********************************************************************************
* Pre-process demographic information of our participants
********************************************************************************

*** Add state abbreviations
import delim "$data_confidential/Main/L2/State crosswalk.csv", clear varn(1)
ds, has(type string) 
foreach t in `r(varlist)' { 
    replace `t' = lower(`t')
}
ren state state_prescreen
tempfile state_prescreen
save `state_prescreen'

ren state_prescreen vote_registr
tempfile vote_registr
save `vote_registr'

*** Clean up demographic information of our participants ***
u "$main_experiment_external/baseline_anonymous.dta", clear
ren *, lower
keep id state
tostring id, replace

merge 1:m id using "$main_experiment/midline_anonymous.dta", nogen
drop if id == "1461" & progress == "20"
rename wta1 v
keep id state v

merge 1:1 id using "$main_experiment/endline_anonymous.dta", nogen
keep id t v state vote_registr
rename t T
destring _all, replace

tempfile temp
save `temp'
import delim "$data_confidential/Main/L2/L2_to_merge.csv", clear
drop if id==30000 | id==30001 // drop Luca and Sarah
*clean up names
ds, has(type string) 
foreach t in `r(varlist)' { 
    replace `t' = lower(`t')
	replace `t'=strtrim(`t')
}
foreach var in firstname middlename lastname {
	replace `var' = subinstr(`var', "-", " ",.) 
	replace `var' = subinstr(`var', ".", "",.) 
}

include "../main_experiment/code/confidential_do_files/CleanLastNames_confidential.do"

replace lastname = subinstr(lastname, "le ", "le",.) 
replace lastname = subinstr(lastname, "de ", "de",.) 
replace lastname = subinstr(lastname, "van ", "van",.) 
replace lastname = subinstr(lastname, "von ", "von",.) 

split firstname, p(" ")
split lastname, p(" ")
split middlename, p(" ")

forvalues x=1/3 {
	replace middlename`x'=substr(middlename`x',1,1)
	capture replace lastname`x'="" if lastname`x'=="ii" | lastname`x'=="iii" | lastname`x'=="iv" | lastname`x'=="jr"
}

ren yob_* birthdate
split zip, p("-")
ren zip zip_original
destring zip1 zip2, replace
ren zip1 zip

merge 1:1 id using `temp'
drop if _merge==2
drop _merge

keep if firstname1!="" & lastname1!="" & birthdate!=. & zip!=. & state!=""

keep firstna* middlen* lastn* id zip birthdate state state_prescreen vote_registr
drop firstname middlename lastname

foreach var in state_prescreen vote_registr {
	replace `var'="" if `var'=="none"
	merge m:1 `var' using ``var''
	replace `var'=abbreviation
	drop abbreviation
	drop if _merge==2
	drop _merge
}

export delim "$temp/participants.csv", replace
