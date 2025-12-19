********************************************************************************
* MakeTablesAndFigures.do
*
* Create descriptive tables and figures
* (YAML removed, fully manual & reproducible version)
********************************************************************************

********************************************************************************
* Define environment
********************************************************************************

* Always work from project root
cd "/Users/haoyunhong/Desktop/MetricsFinal"

* Load final cleaned dataset
use "data/output/final_data.dta", clear

* -------------------------
* Output directories
* -------------------------
global analysis_output "analysis/output"
global tables  "$analysis_output/tables"
global figures "$analysis_output/figures"

cap mkdir "$analysis_output"
cap mkdir "$tables"
cap mkdir "$figures"

* -------------------------
* Key experiment dates (hard-coded, same as data stage)
* -------------------------
global start_experiment = date("2018-09-27","YMD")
global midline          = date("2018-10-11","YMD")
global endline          = date("2018-11-08","YMD")

* -------------------------
* Demographic controls (formerly YAML.metadata.regression.DemographicVars)
* -------------------------
global DemographicVars ///
    age female male college white black hhld_inc_under50 ageunder30

********************************************************************************
** What Americans think about Facebook
********************************************************************************

* Histogram of baseline Facebook habit belief
use "data/output/final_data.dta", clear
replace fb_habit_b = -1 * fb_habit_b

hist fb_habit_b, discrete percent ///
    graphregion(color(white)) ///
    xtitle("Definitely disagree                         Neutral                          Definitely agree") ///
    note("To what extent do you agree or disagree with the following statement:" ///
         "If people spent less time on Facebook, they would soon realize that they don't miss it?")

graph export "$figures/BaselineFBOpinion_Habit.pdf", replace

********************************************************************************
** Baseline Facebook opinion histograms
********************************************************************************

use "data/output/final_data.dta", clear

label var fb_soclife_b "Improves or worsens people's social lives"
label var fb_goodbad_b "Is good or bad for you"
label var fb_society_b "Is good or bad for society"
label var fb_happy_b   "Makes people more or less happy"
label var fb_polarize_b "Makes people more or less politically polarized"
label var fb_betterfollownews_b "Helps people follow the news better"
label var fb_morefakenews_b "Exposure to fake news"
label var fb_habit_b  "People would miss Facebook"

local i = 1
foreach var in fb_soclife_b fb_goodbad_b fb_society_b fb_happy_b ///
             fb_polarize_b fb_betterfollownews_b fb_morefakenews_b fb_habit_b {

    quietly summarize `var', detail
    local lbl : variable label `var'

    hist `var', ///
        xline(`r(mean)', lpattern(dash)) ///
        xline(`r(p50)', lpattern(shortdash)) ///
        xtitle("`lbl'") ///
        fraction ///
        name(g`i', replace) ///
        xlabel(-5(1)5, valuelabel) ///
        graphregion(color(white))

    local ++i
}

graph combine g1 g2 g3 g4, ycommon ///
    note("Long-dashed line = mean, short-dashed line = median") ///
    graphregion(color(white))
graph export "$figures/BaselineFBOpinions1.pdf", replace

graph combine g5 g6 g7 g8, ycommon ///
    note("Long-dashed line = mean, short-dashed line = median") ///
    graphregion(color(white))
graph export "$figures/BaselineFBOpinions2.pdf", replace

********************************************************************************
** Changes in opinions by treatment status (Fig. 8)
********************************************************************************

use "data/output/final_data.dta", clear
keep if sample_main == 1

label var fb_habit       "People would miss Facebook"
label var fb_deact_good  "Deactivation was good for you"

foreach var in fb_habit fb_deact_good {
    local lbl : variable label `var'
    twoway ///
        (hist `var' if T==0, discrete color(gs12)) ///
        (hist `var' if T==1, discrete fcolor(none) lcolor(maroon)), ///
        graphregion(color(white)) ///
        legend(label(1 "Control") label(2 "Treatment")) ///
        xtitle("`lbl'") ///
        name(`var', replace)
}

graph combine fb_habit fb_deact_good, graphregion(color(white))
graph export "$figures/FBOpinions_TC.pdf", replace
graph drop _all

********************************************************************************
** Sample demographics table (Table 2)
********************************************************************************

use "data/output/final_data.dta", clear
keep if sample_main == 1

estpost tabstat hhld_inc_under50 college male white ageunder30 republican democrat fb_min_wins_b, ///
    statistics(mean) columns(statistics)
est store sample_col

* Facebook users benchmark
replace hhld_inc_under50 = 0.4067
replace college = 0.3312
replace white = 0.7272
replace male = 0.4431
replace ageunder30 = 0.2552
replace fb_min_wins_b = 45

estpost tabstat hhld_inc_under50 college male white ageunder30 fb_min_wins_b, ///
    statistics(mean) columns(statistics)
est store fb_col

* US population benchmark
replace hhld_inc_under50 = 0.4209
replace college = 0.2941
replace white = 0.7397
replace male = 0.4871
replace ageunder30 = 0.2142
replace republican = 0.2612
replace democrat = 0.1952

estpost tabstat hhld_inc_under50 college male white ageunder30 republican democrat, ///
    statistics(mean) columns(statistics)
est store us_col

esttab sample_col fb_col us_col using "$tables/Sample_demographics.tex", ///
    cells("mean(fmt(%8.2fc))") ///
    mtitle("\shortstack{Impact\\evaluation\\sample}" ///
           "\shortstack{Facebook\\users}" ///
           "\shortstack{US\\population}") ///
    coeflabels( ///
        hhld_inc_under50 "Income under \$50,000" ///
        college "College" ///
        male "Male" ///
        white "White" ///
        ageunder30 "Age under 30" ///
        republican "Republican" ///
        democrat "Democrat" ///
        fb_min_wins_b "Facebook minutes") ///
    noobs replace

est clear

********************************************************************************
** Balance table (no YAML)
********************************************************************************

use "data/output/final_data.dta", clear
keep if sample_main == 1

iebaltab ///
    $DemographicVars fb_min_wins_b news_source_6_b fb_activepassive, ///
    grpvar(T) order(1 0) ///
    stats(desc(sd) pair(p)) ///
    vce(robust) ///
    grplabels(1 Treatment @ 0 Control) ///
    savetex("$tables/Balance_fullsample.tex") ///
    replace rowvarlabel format(%8.2fc)

********************************************************************************
* End of file
********************************************************************************
