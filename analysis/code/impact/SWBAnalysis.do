/* SWBAnalysis.do */
* This carries out the disaggregation of swb for the appendix section of the paper
* It is called by ImpactAnalysis.do

local swb_vars "swb_happiness swb_relhappiness swb_swl1 swb_swl2 swb_swl3 swb_lnlns1 swb_lnlns2 swb_lnlns3"

// Regression and figure setup
local if ""
local spec IV
local settings_1 `base_settings' `settings' xtitle("Treatment effect" "(standard deviations)")

foreach yvar in `swb_vars' {
  // Normalize variables
  sum `yvar' if T==0
  replace `yvar'_b = (`yvar'_b-r(mean))/r(sd)
  replace `yvar' = (`yvar'-r(mean))/r(sd)

  if strpos("`yvar'", "lnlns") {
    foreach time in _b "" {
      replace `yvar'`time'= `yvar'`time' * (-1)
    }
  }

  // Generate instrumented var and set baseline
  generate_labeled_var, yvar(`yvar')
  local BaselineVars = "`yvar'_b index_swb_b"

  // Run and store regression
  include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"
  est store `yvar'
}

// Create figure
coefplot `swb_vars', `keep_vars_1' `settings_1' coeflabels(, labsize(medsmall)) ///
  headings(*swl1* = " " *lnlns1* = " ", nogap) yline(3 7, `yline_settings')
graph export "$output/swb_disaggregated.pdf", replace

est clear
