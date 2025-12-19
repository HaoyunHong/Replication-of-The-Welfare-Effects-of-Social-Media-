/* PolarizationAnalysis.do */
* This carries out the creation of the issue polarization PDFs
* It is called by ImpactAnalysis.do

// Import data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1
keep if democrat_polar == 1 | republican_polar == 1

// Rescale Democrats back to the same scale as Republicans
gen issue_opinion = issue_polar
replace issue_opinion = -1 * issue_polar if democrat_polar == 1

// Normalize with control standard deviation
sum issue_opinion if T == 0
replace issue_opinion = issue_opinion / r(sd)

// Record treatment and control means for Republicans and Democrats
forvalues treat = 0/1 {
    foreach type in republican democrat {
        sum issue_opinion if T == `treat' & `type'_polar == 1
        local mean_T`treat'_`type' = r(mean)
    }
}

local control_diff = (`mean_T0_republican' - `mean_T0_democrat')
local treat_diff = (`mean_T1_republican' - `mean_T1_democrat')
local t_c_diff = ((`control_diff' - `treat_diff') / `control_diff') * 100
display `t_c_diff' `control_diff'
local control_diff : di %9.2f `=`control_diff''
local t_c_diff : di %9.0f `=`t_c_diff''
display `t_c_diff' 
display `treat_diff'
display `control_diff'

// Create figures (Fig. 4)
program kdensity_plot
    syntax, [xtitle(string)]
    
    kdensity issue_opinion if T == 0 & republican_polar == 1, lcolor(red)  title("") lpattern(dash) ///
    plot((kdensity issue_opinion if T == 1 & republican_polar == 1, lcolor(red)  title("")) || ///
         (kdensity issue_opinion if T == 0 & democrat_polar   == 1, lcolor(blue) title("") lpattern(dash)) || ///
         (kdensity issue_opinion if T == 1 & democrat_polar   == 1, lcolor(blue) title(""))) ///
         graphregion(color(white)) xtitle("`xtitle'") ///
         legend(label(1 "Control Republican") label(2 "Treatment Republican") label(3 "Control Democrat") label(4 "Treatment Democrat") rows(2) order(4 2 3 1)) 
end 
         
kdensity_plot, xtitle("Issue opinions (in units of Control group standard deviations)")
graph export "$output/Issue_polar_pdfs.pdf", replace // Fig. 4

replace republican_polar = 0 if repdem == 5 | repdem == 6
replace democrat_polar = 0 if repdem == 3 | repdem == 2

kdensity_plot, xtitle("")
graph export "$output/Issue_polar_extremeRepDem_pdfs.pdf", replace
