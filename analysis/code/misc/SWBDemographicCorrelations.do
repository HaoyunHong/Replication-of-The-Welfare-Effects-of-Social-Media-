********************************************************************************
* SWBDemographicCorrelations.do
* 
* Estimate regression of baseline SWB on demographics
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

yaml global DemographicVars = YAML.metadata.regression.DemographicVars

********************************************************************************
* Analysis
********************************************************************************

* Load data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1
label var hhld_inc "Income (\\$000s)"

* Normalize baseline SWB index
sum index_swb_b
replace index_swb_b = index_swb_b/r(sd) 

* Run regression 
reg index_swb_b $DemographicVars, robust
est store SWBDemographicCorrelations

* Export table
esttab SWBDemographicCorrelations ///
	using "$output/SWBDemographicCorrelations.tex", replace se label ///
	nomtitles nocons nostar nogaps nonote ///
	b(%8.4f) se(%8.4f) ///
	stats(N, l("Observations") fmt(%8.0fc))
	
* Compare to effect of deactivation on SWB
local deact .09
display `deact' / _b[hhld_inc] 
display `deact' / _b[college]
