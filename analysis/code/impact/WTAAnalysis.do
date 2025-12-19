/* WTAAnalysis.do */
* This carries out the analysis for the final section of the paper, on willingness-to-accept to deactivate.
* It is called by ImpactAnalysis.do

********************************************************************************
*** Histogram of month 1 WTA
********************************************************************************

// Import data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_wta == 1

// Calculate mean
sum v_wins, d
sum v_wins [aw = weight_wta], d

// Create histogram (Fig. 11)
replace v = 525 if v >= 525 & v != .
hist v, discrete graphregion(color(white)) ///
        xtitle("Willingness-to-accept for four-week deactivation (\$)") ytitle("Percent of sample")
graph export "$output/WTAHistogram.pdf", replace // Fig. 11

********************************************************************************
*** Bar chart with change in WTA (Fig. 12)
********************************************************************************

// Import data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_wta == 1

// Clean data
foreach w in v wta2 wta3 {
    drop `w'_wins
    gen `w'_wins = min(`w', 170) if `w' != .
}

expand 3, gen(which_wta)
replace v = v_wins
replace v = wta2_wins if which_wta == 1
bysort id (which_wta): replace which_wta = 2 if _n == _N
bysort id (which_wta): replace v = wta3_wins if which_wta == 2

*lab def which_wta 0 "Month 1" 1 "Month 2 at midline" 2 "Month 2 at endline", replace
lab def which_wta 0 "Weeks 1-4" 1 "Weeks 5-8 at midline" 2 "Weeks 5-8 at endline", replace
lab val which_wta which_wta

// Create bar chart
cibar v if sample_main == 1 & no_endline == 0, over1(T) over2(which_wta) ///
           barcolor(gray maroon) ciopts(lc(black)) gap(80) ///
           graphopts(ytitle("Mean WTA") yscale(range(0)) ylabel(#6) graphregion(color(white)))
graph export "$output/WTA_change.pdf", replace // Fig. 12

********************************************************************************
*** Misprediction regression table (Table 6)
********************************************************************************
* Note that the log specification drops 53 observations where one or more WTAs equal zero. 
// Import data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1

// Clean data
foreach w in v wta2 wta3 {
    drop `w'_wins
    gen `w'_wins = min(`w', 170) if `w' != .
}

gen endline_wta_update = wta3_wins - wta2_wins
gen ln_endline_wta_update = ln(wta3_wins)-ln(wta2_wins)
gen ln_v_wins = ln(v_wins)

// Alternative winsorization
foreach win in 1000 {
    foreach w in v wta2 wta3 {
        gen `w'_win`win' = min(`w', `win') if `w' != .
    }
    gen endline_wta_update`win' = wta3_win`win' - wta2_win`win'
	gen ln_endline_wta_update`win' = ln(wta3_win`win')-ln(wta2_win`win')
	gen ln_v_win`win' = ln(v_win`win')
}


// Run regressions for table
*label var D "Share of time deactivated $times (-1)
eststo clear
eststo: ivreg2 endline_wta_update v_wins $X (D = T), robust, if sample_main == 1
*eststo: ivreg2 ln_endline_wta_update ln_v_wins $X (D = T), robust, if sample_main == 1
    sum wta2_wins if e(sample) & T == 1
    estadd scalar WTA2mean = r(mean)
    estadd scalar WinMax = 170
eststo: ivreg2 endline_wta_update1000 v_win1000 $X (D = T), robust, if sample_main == 1
*eststo: ivreg2 ln_endline_wta_update1000 ln_v_win1000 $X (D = T), robust, if sample_main == 1
    sum wta2_win1000 if e(sample) & T == 1
    estadd scalar WTA2mean = r(mean)
    estadd scalar WinMax = 1000

// Create table (Table 6)
esttab using "$output/WTA_change.tex", replace ///
    b(%8.2f) se(%8.2f) ///
    stats(N WinMax WTA2mean, /// 
          l("Observations" "Winsorized maximum WTA" "Treatment mean weeks 5-8 WTA at midline" ) ///
          fmt(%8.0fc %8.0fc)) ///
    nomtitles ///
    noconstant label keep(D) ///
    nostar nogaps nonotes
