/* NewsAnalysis.do */
* This carries out the cleaning of news knowledge for the appendix section of the paper
* It is called by ImpactAnalysis.do

********************************************************************************
*** Create distribution figure
********************************************************************************

// Preserve
preserve

// Clean data
collapse true* false* unsure*, by(T)
gen n = _n
reshape long true_ false_ unsure_, i(n) j(question)
keep unsure_ false_ true_ T question
rename (true_ false_ unsure_) (stub1 stub2 stub3)

gen n = _n
reshape long stub, i(n) j(answertype)
rename stub mean
drop if question < 12 | question > 16 // Only keep fake news questions

// Label variables
lab def answertype 1 "True" 2 "False" 3 "Unsure", replace
lab val answertype answertype
lab def question ///
        12 "Feminist poured bleach on manspreaders" ///
        13 "No mass shootings committed by minorities" ///
        14 "Democrats vote down cost of living benefits" ///
        15 "Terrorist Cesar Sayoc was registered Democrat" ///
        16 "George Soros funding immigrant caravan", replace
lab val question question

// Create figures
graph hbar mean, ytitle("Mean") over(T) ///
      graphregion(color(white)) ///
      over(answertype, label(labsize(small))) over(question, label(labsize(small)))
graph export "$output/fakenews_answer_distribution.pdf", replace

// Restore
restore

********************************************************************************
*** Clean news variables
********************************************************************************

// Create averages
foreach time in "" _b { 
    foreach type in true false unsure {
        egen fake_avg`type'`time'      = rowmean(`type'_16`time' `type'_12`time' `type'_14`time' `type'_15`time' `type'_13`time')
        egen realright_avg`type'`time' = rowmean(`type'_5`time' `type'_6`time' `type'_7`time' `type'_8`time' `type'_9`time' `type'_10`time' `type'_11`time')
        egen realwrong_avg`type'`time' = rowmean(`type'_17`time' `type'_18`time' `type'_19`time')
    }
}

foreach type in fake realright realwrong {
    lab var `type'_avgtrue   "Average across these questions"
    lab var `type'_avgfalse  "Average across these questions"
    lab var `type'_avgunsure "Average across these questions"
}

local news_varset       "correct_8 correct_11 correct_7 correct_6 correct_5 correct_10 correct_9 correct_19 correct_18 correct_17"
local fakenews_varset   "correct_15 correct_16 correct_12 correct_13 correct_14  "
local fakenews_true     "true_14 true_13 true_12 true_16 true_15  fake_avgtrue"
local fakenews_false    "false_14 false_13 false_12 false_16 false_15 fake_avgfalse"
local fakenews_unsure   "unsure_14 unsure_13 unsure_12 unsure_16 unsure_15 fake_avgunsure"
local realright_true    "true_8 true_7 true_6 true_10 true_11  true_5  true_9  realright_avgtrue"
local realright_false   "false_8 false_7 false_6 false_10 false_11 false_5 false_9 realright_avgfalse"
local realright_unsure  "unsure_8 unsure_7 unsure_6 unsure_10 unsure_11 unsure_5 unsure_9 realright_avgunsure"
local realwrong_true    "true_17 true_18 true_19 realwrong_avgtrue"
local realwrong_false   "false_17 false_18 false_19 realwrong_avgfalse"
local realwrong_unsure  "unsure_17 unsure_18 unsure_19 realwrong_avgunsure"
local fakenews_types    "strictly_correct_score fake_news_score weakly_correct_score unsure_score"
local issue_varset      "resc_att_trade resc_att_race resc_att_metoo resc_att_kavanaugh resc_att_immigration resc_att_mueller resc_att_gun resc_att_media resc_att_trump"
local leisure_varset    "leisure_dinner leisure_cinema leisure_phone leisure_party leisure_together leisure_shopping leisure_parents leisure_kids leisure_voted leisure_country"
lab var fake_news_score "Unsure 0.5 pts"

// Normalize variables
foreach vset in news_varset fakenews_varset fakenews_true fakenews_false fakenews_unsure realright_true realright_false realright_unsure realwrong_true realwrong_false realwrong_unsure fakenews_types issue_varset leisure_varset {
    foreach yvar in ``vset'' {
        if "`yvar'" != "fake_news_score" { // Fake news score is already normalized
            sum `yvar' if T == 0
            replace `yvar'_b = (`yvar'_b - r(mean)) / r(sd)
            replace `yvar' = (`yvar' - r(mean)) / r(sd)
        }
    }
}

********************************************************************************
*** Main regressions
********************************************************************************

foreach spec in IV_Usage IV {
    foreach vset in news_varset fakenews_varset fakenews_true fakenews_false fakenews_unsure realright_true realright_false realright_unsure realwrong_true realwrong_false realwrong_unsure fakenews_types issue_varset leisure_varset {
        // Run regressions
		foreach yvar in ``vset'' {
            generate_labeled_var, yvar(`yvar')

            if inlist("`vset'", "news_varset") {
                local BaselineVars = "news_score_norm_b index_news_b"
            }
			else if inlist("`vset'", "fakenews_varset", "fakenews_types") {
                local BaselineVars = "fake_score_norm_b index_news_b"
            }
			else if ((strpos("`vset'","true") != 0 | strpos("`vset'", "false") != 0 | strpos("`vset'", "unsure") !=0)) & strpos("`yvar'", "avg") == 0 {
				local BaselineVars = "fake_score_norm_b index_news_b"
			}
			else if strpos("`yvar'", "avg") != 0 {
                local BaselineVars = "`yvar'_b fake_score_norm_b index_news_b"
            }
			else if "`vset'" == "issue_varset" {
                local BaselineVars = "`yvar'_b index_polarize_b"
            }
            else {
                local BaselineVars = "`yvar'_b index_social_b"
            }

            include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/Regression.do"
            est store `yvar'
        }
    }
    
    // Figure settings
    local settings_1 `base_settings' `settings' xtitle("Treatment effect" "(standard deviations)") 
    local plot_settings_1 `settings_1' coeflabels(, labsize(medsmall)) 
    local plot_settings_2 `settings_1' coeflabels(, wrap(15) labsize(medsmall)) 

    // Create figures
    coefplot `news_varset' `fakenews_varset',  ///
             group(*10* *11* *_5* *_9* *_6* *_7* *_8* *_18* *_17* *_19* = `""News" "knowledge""' *_16* *12* *14* *15* *13* = `""Fake news" "knowledge""', labcolor(black)) ///
             `keep_vars_1' `plot_settings_1' yline(11, `yline_settings') ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("news_knowledge") suffix("")

    coefplot `fakenews_true'  `fakenews_false' `fakenews_unsure',  ///
             group(*true* = `""Believes" "true"' *false* = `""Believes" "false""' *unsure* = `""Is" "unsure""', labcolor(black)) ///
             `keep_vars_1' `plot_settings_1' yline(7 14, `yline_settings') ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("fakenews_truefalseunsure") suffix("")

    coefplot `realright_true'  `realright_false' `realright_unsure',  ///
             group(*true* = `""Believes" "true"' *false* = `""Believes" "false""' *unsure* = `""Is" "unsure""', labcolor(black)) ///
             `keep_vars_1' `plot_settings_1' yline(9 18, `yline_settings') ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("realnews_truefalseunsure") suffix("")

    coefplot `realwrong_true'  `realwrong_false' `realwrong_unsure',  ///
             group(*true* = `""Believes" "true"' *false* = `""Believes" "false""' *unsure* = `""Is" "unsure""', labcolor(black)) ///
             `keep_vars_1' `plot_settings_1' yline(5 10, `yline_settings') ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("realnews_madeup_truefalseunsure") suffix("")

    coefplot `fakenews_types', `keep_vars_1' `plot_settings_2' ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("fakenewsscores") suffix("")

    coefplot `issue_varset', `keep_vars_1' `plot_settings_1' ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("issue") suffix("")

    coefplot `leisure_varset', `keep_vars_1' `plot_settings_1' ysize(10) xsize(20)
    export_graph, baseline("standard_baseline_controls") spec(`spec') weights(`weights') type("pdf") root("leisure") suffix("")

    est clear
}
