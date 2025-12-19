/* UnivariateAnalysis.do */
* This file runs regressions on selected outcomes
* It is called by ImpactAnalysis.do

// Preserve
preserve

// Import data
use "/Users/haoyunhong/Desktop/MetricsFinal/analysis/input/data_output/final_data.dta", clear, if sample_main == 1

// Define outcomes
local outcomes_of_interest "index_polarize index_swb index_postexp index_fbopinions news_knowledge_score"
local outcomes_T_only "fb_deact_good"

// Rename normalized variables to run regressions
foreach yvar in `outcomes_of_interest' `outcomes_T_only' {
	if strpos("`yvar", "`index'") == 0 {
		rename `yvar' `yvar'_nn // Add suffix to non-normalized variables
		rename `yvar'_nm `yvar' // Remove suffix from normalized variables
	}
}

include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/LabelVariables.do"

lab var tweets_b "Tweets"
lab var hhld_inc "Income"
lab var educyears "Education"

foreach time in "" _b {
	lab var index_polarize`time' "Political polarization index"
	lab var index_swb`time' "Subjective well-being index"
	lab var index_postexp`time' "Post-experiment use index"
	lab var index_fbopinions`time' "Facebook opinions index"
	lab var index_social`time' "Social interaction index"
	lab var index_sub_news`time' "Substitute news sources index"
	lab var index_news`time' "News knowledge index"
}

// Set feature sets
local demo_features "hhld_inc educyears male white age repdem"
local index_features "index_social_b index_sub_news_b index_news_b index_polarize_b index_swb_b index_fbopinions_b"

local sub_features "fb_min_wins_b leisure_sm_b leisure_oo_b leisure_tvm_b leisure_nns_b leisure_frf_b index_sub_time_b friends_met_number_b leisure_offline_b leisure_diverse_b index_social_b news_source_6_b tweets_b news_source_7_b news_source_8_b news_source_3_b news_source_4_b news_source_5_b news_source_1_b news_source_2_b index_sub_news_b"
local news_pol_features "follow_politics_b follow_trump_b read_news_wins_b news_knowledge_score_b fake_news_score_b index_news_b vote_2018_b party_thermo_b trump_thermo_b party_anger_b party_understand_b issue_polar_b belief_polar_b vote_polar_b index_polarize_b"
local swb_features "swb_happy_b swb_swl_b swb_lns_b swb_eurhappsvy_4_b swb_eurhappsvy_5_b swb_eurhappsvy_6_b swb_eurhappsvy_7_b happy_sms_summary_b pos_emotion_sms_summary_b lonely_sms_summary_b index_swb_b"
local postexp_opinion_features "mobile_minutes_wins_b fb_soclife_b fb_goodbad_b fb_society_b fb_happy_b fb_polarize_b fb_betterfollownews_b fb_morefakenews_b fb_habit_b fb_posimp_log_b fb_negimp_log_b index_fbopinions_b"

local outcomes "`outcomes_of_interest' `outcomes_T_only'"
local all_features "`demo_features' `sub_features' `news_pol_features' `swb_features' `postexp_opinion_features'"
local selected_features "`demo_features' `index_features'"

// Set graph specifications
local fulltitle = `"xtitle("Moderation coefficient" "(standard deviation of outcome" "per standard deviation of moderator)", size(medsmall))"'
local blanktitle = `"xtitle("")"'

local index_swb_specs = `"`fulltitle' ytit("Subjective" "well-being" "index", height(5.5) orientation(vertical))"'
local fb_deact_good_specs = `"`fulltitle' ytit("Deactivation" "bad", height(12.75) orientation(vertical))"'
local index_polarize_specs = `"`blanktitle' ytit("Political" "polarization" "index", height(30) orientation(vertical))"'
local index_fbopinions_specs = `"`blanktitle' ytit("Facebook" "opinions" "index", height(8) orientation(vertical))"'
local index_postexp_specs = `"`blanktitle' ytit("Post-experiment" "use" "index", height(8) orientation(vertical))"'
local news_knowledge_score_specs = `"`blanktitle' ytit("News" "knowledge", height(8) orientation(vertical))"'

// Choose whether to run all, subset, or both
local feature_set "selected_features"

foreach features in `feature_set' {
  local mat_length = 0
  foreach feature in ``features'' {
    sum `feature'
    replace `feature' = (`feature' - r(mean))/r(sd)
    local label: variable label `feature'
    capture gen T`feature' = T * `feature'
    capture gen D`feature' = D * `feature'
    lab var D`feature' "`label'"

    local mat_length = `mat_length' + 1
  }

  foreach outcome in `outcomes' {

    tempfile temporary
    save `temporary'

    mat betas = J(`mat_length',1,.)

    local counter = 1
    foreach feature in ``features'' {
      if strpos("`outcomes_T_only'", "`outcome'") != 0 {
        reg `outcome' `feature' if T==1, robust
        mat betas[`counter', 1] = _b[`feature']
      }
      else {
        ivreg2 `outcome' $X `outcome'_b `feature' (D D`feature' = T T`feature'), robust first
        mat betas[`counter', 1] = _b[D`feature']
      }
      est store `feature'
      local counter = `counter' + 1
    }

    clear
    svmat betas

    gen names="tmp"
    local counter=1
    foreach feature in ``features'' {
      if strpos("`outcomes_T_only'", "`outcome'") != 0 {
        replace names = "`feature'" in `counter'
      }
      else {
        replace names = "D`feature'" in `counter'
      }
      local counter = `counter' + 1
    }

    gen sorter = -abs(betas1)
    sort sorter

    local vars_to_keep ""
    forvalues i = 1/5 {
        local var_to_keep = names[`i']
        local vars_to_keep `vars_to_keep' `var_to_keep'
    }

    u `temporary', clear

    // Graph figures
		coefplot ``features'', keep(`vars_to_keep') ///
			bgcolor(white) graphregion(color(white)) xline(0, lwidth(thin)) nooffsets ///
			mcolor(navy) ciopts(lcolor(navy)) grid(w) legend(off) ///
			coeflabels(, labsize(medsmall)) xlabel(, labsize(medsmall)) ///
			``outcome'_specs'
		graph save "$output/`outcome'_uni.gph", replace

		if "`outcome'" == "index_swb" {
			coefplot ``features'', keep(`vars_to_keep') ///
				bgcolor(white) graphregion(color(white)) xline(0, lwidth(thin)) nooffsets ///
				mcolor(navy) ciopts(lcolor(navy)) grid(w) legend(off) ///
				coeflabels(, labsize(medsmall)) xlabel(, labsize(medsmall)) ///
				xtitle("") ytitle("Subjective" "well-being" "index", height(11.5) orientation(vertical))
			graph save "$output/index_swb_uni_notitle.gph", replace
		}

    est clear
  }

  graph combine "$output/news_knowledge_score_uni.gph" ///
                "$output/index_polarize_uni.gph" ///
                "$output/index_swb_uni.gph", ///
                cols(1) graphregion(color(white)) xsize(9) ysize(8)
  graph export "$output/univariate_combined_1_`features'.pdf", replace

  graph combine "$output/index_postexp_uni.gph" ///
                "$output/index_fbopinions_uni.gph" ///
                "$output/fb_deact_good_uni.gph", ///
                cols(1) graphregion(color(white)) xsize(9) ysize(8)
  graph export "$output/univariate_combined_2_`features'.pdf", replace

  graph combine "$output/news_knowledge_score_uni.gph" ///
                "$output/index_polarize_uni.gph" ///
                "$output/index_swb_uni_notitle.gph" ///
                "$output/index_postexp_uni.gph" ///
                "$output/index_fbopinions_uni.gph" ///
                "$output/fb_deact_good_uni.gph", ///
                cols(1) graphregion(color(white)) xsize(5) ysize(8)
  graph export "$output/univariate_combined_`features'.pdf", replace // Fig. 10
}

// Restore
restore
