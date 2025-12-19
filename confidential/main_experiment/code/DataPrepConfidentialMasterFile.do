********************************************************************************
* DataPrepConfidentialMasterFile.do
*
* Anonymizes all datasets
********************************************************************************

/*
Note 1: This code carries out Step 1 as described in the README.md file. 
It is not called in the replication routine, because it takes as input PII data.
We have included it here to increase transparency.

Note 2: The do-files ending in "_confidential.do" contain snippets of code with PII,
such as a participant's email address or phone number. To maintain the privacy
of our participants, we have cut these snippets of PII code out and placed them
in separate do-files that are not included in the replication archive.
*/

********************************************************************************
* Define environment
********************************************************************************
adopath + "../../lib/ado"
yaml read YAML using "../../config.yaml"
yaml read YAML_user using "../../config_user.yaml"
include "../../lib/stata/SetGlobals.do"

global data_confidential "input/data_confidential"
global data_fec "external/data_fec"
global data "input/data"
global output_local = "output_local"

********************************************************************************
* Define programs
********************************************************************************
program code_friend_text
    gen temp = friends1
    replace friends1 = subinstr(friends1, " ", ",",.)
    replace friends1 = subinstr(friends1, ".", ",",.)
    replace friends1 = subinstr(friends1, ";", ",",.)
    replace friends1 = subinstr(friends1, ", ,", ",",.)
    replace friends1 = subinstr(friends1, ",,,,", ",",.)
    replace friends1 = subinstr(friends1, ",,,", ",",.)
    replace friends1 = subinstr(friends1, ",,", ",",.)
    replace friends1 = substr(friends1, 1, length(friends1) - 1) if substr(friends1, -1, 1) ==  ","
    egen friends1_number = noccur(friends1) , string(",")

    replace friends1_number=friends1_number+1
    replace friends1_number=. if temp==""
    replace friends1_number=0 if strpos(friends1, "none")>0 | (friends1=="" & temp!="")
    replace friends1_number = log(1 + friends1_number)
    ren friends1_number friends_met_number
    drop friends1 temp
end

program code_party_anger_text
	foreach t in rep dem {
        gen `t'_angry_length=0
        replace `t'_angry_length=. if `t'_angry2_1==""

        gen `t'_angry2 = `t'_angry2_1 + `t'_angry2_2 + `t'_angry2_3 + `t'_angry2_4 + `t'_angry2_5

        replace `t'_angry2 = subinstr(`t'_angry2, " ", "",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "n\a", "none",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "n/a", "none",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "yes", "none",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "idon'tknow", "none",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "ican'trecall", "none",.)
        replace `t'_angry2 = subinstr(`t'_angry2, "none", "",.)
        replace `t'_angry_length=strlen(`t'_angry2) if `t'_angry2_1!=""
        replace `t'_angry_length=0 if strpos(`t'_angry2,"nothing")>0
    }

	drop dem_angry2* rep_angry2*
end

program drop_text_variables
	cap drop useragent // baseline
	cap drop studytopic // endline
	cap drop extratime fbuse_change reactivate_other_reason // postendline 
	cap drop reactivate_app reactivate_other_reason //reasons reactivate
end

*****************************************************
****** Anonymize Baseline Data ***********
*****************************************************

import delim "$data_confidential/Main/Consent_complete.csv", clear varn(1) case(lower) // import baseline consent
keep startdate enddate finished responseid country_prescreen state_prescreen yob_prescreen educ_prescreen fb_minutes_prescreen consent1 ipaddress demgroup referer
drop if strpos(enddate, "2018")==0 // drop the gibberish rows
ren responseid rid_consent
drop if rid_consent==""
ren startdate startdate_prescreen
ren enddate enddate_prescreen
ren finished finished_prescreen
ren ipaddress ipaddress_prescreen
ren referer referer_prescreen
tempfile temp
save `temp'

import excel using "$data_confidential/Main/Baseline_complete.xlsx", firstrow clear case(lower) // import baseline
ren *startdate startdate // fix weird startdate name
drop if strpos(enddate, "2018")==0 // drop the gibberish rows
drop if (emailaddress=="saraeich@stanford.edu" | emailaddress=="lb@g.com" | emailaddress=="sarah.eichmeyer@gmx.de") & rid_consent==""
count if rid_consent=="" // check whether Stata reads the data in correctly: should not have any obs with missing link to consent form

merge m:1 rid_consent using `temp'
tab _merge
ren _merge merge_consent

drop if emailaddress=="saraeich@stanford.edu" | emailaddress=="lucabrag@stanford.edu"  | emailaddress=="sarah.eichmeyer@gmx.de"  | emailaddress=="lb@g.com" | emailaddress=="lucabraghieri@gmail.com"
drop if status=="Survey Preview"
tab merge_consent

*clean up phone numbers
egen phone = sieve(phone_number), keep(numeric)
ren phone_number phone_number_original
ren phone phone_number
replace phone_number = "1" + phone_number if phone_number!="" // add the country code

*change phone numbers and email addresses of 3 participants (per their request)
include "code/confidential_do_files/ChangePhoneEmail_confidential.do"

*clean up fb urls
replace fb_url = subinstr(fb_url," ","",.)

*clean up emails
replace emailaddress = subinstr(emailaddress," ","",.)

*clean up twitter
replace twitter=lower(twitter)
replace twitter = subinstr(twitter," ","",.)
replace twitter = subinstr(twitter,"'@","",.)
replace twitter = subinstr(twitter,"#","",.)
replace twitter = "" if twitter==`""none""'
replace twitter = "" if !(strpos(twitter, "ihaveonebuti")==0)
replace twitter = subinstr(twitter,"www.twitter.com/","",.)
replace twitter = subinstr(twitter,"twitter.com/","",.)
replace twitter = "" if twitter=="none"
replace twitter = "" if twitter=="non"
replace twitter = "" if twitter=="nonr"
replace twitter = "" if twitter=="nonw"
replace twitter = "" if twitter=="nor_ever"
replace twitter = "" if twitter=="notactive"
replace twitter = "" if twitter=="notsure"
replace twitter = "" if twitter=="none!"
replace twitter = "" if twitter=="na"
replace twitter = "" if twitter=="?"
replace twitter = "" if twitter=="none(inactive)"
replace twitter = "" if !(strpos(twitter, "none,")==0)
replace twitter = "" if !(strpos(twitter, "tremember,")==0)
replace twitter = "" if !(strpos(twitter, "none.")==0)
replace twitter = "" if !(strpos(twitter, "ihaveone")==0)
replace twitter = "" if !(strpos(twitter, "none/")==0)
replace twitter = "" if !(strpos(twitter, "nonethat")==0)
*tab twitter

*clean up text variables
code_friend_text
code_party_anger_text
drop_text_variables

*** merge in Particpant IDs
gen rid_baseline= responseid

ren emailaddress Email
replace fb_url="" if !(strpos(fb_url, "haveFacebook")==0) // person who said they don't have Facebook; apostrophe doesn't get read in properly

tempfile temp
save `temp'

drop fb_url

import delim "$data_confidential/Main/Main_ID_Email_crosswalk.csv", clear varn(1) case(preserve)
keep ID rid_consent rid_baseline Email fb_url
merge 1:1 rid_consent rid_baseline Email /*fb_url*/ using `temp'
ren _merge merge_id

gen startdate2 = clock(startdate, "MDYhm")
drop startdate
ren startdate2 startdate
format startdate %tc
gen startday=dofc(startdate)
format startday %td

*** mark those with duplicate rid_consent or duplicate ip address
sort rid_consent
gen dup_rid_consent=.
replace dup_rid_consent=1 if rid_consent==rid_consent[_n-1] | rid_consent==rid_consent[_n+1]
tab dup_rid_consent
sort ipaddress
gen dup_ipaddress=.
replace dup_ipaddress=1 if (ipaddress==ipaddress[_n-1] | ipaddress==ipaddress[_n+1]) & merge_consent!=2
sort ipaddress_prescreen
replace dup_ipaddress=1 if ipaddress_prescreen==ipaddress_prescreen[_n-1] | ipaddress_prescreen==ipaddress_prescreen[_n+1]
tab dup_ipaddress

*** mark those with duplicate name or email
duplicates tag firstname lastname , gen(dup_name)
gen fn2 = subinstr(firstname," ","",.)
gen ln2 = subinstr(lastname," ","",.)
duplicates tag fn2 ln2, gen(dup_name2)
gen email2=lower(Email)
duplicates tag email2, gen(dup_email2)
replace dup_name=. if lastname==""
replace dup_name2=. if lastname==""
replace dup_email2=. if Email==""

*** merge in the data from those whose survey froze at consent2
tempfile tempbm
save `tempbm'

import delim "$data_confidential/Main/Baseline_secondparterror_complete.csv", clear varn(1) case(lower)
drop if strpos(enddate, "2018")==0 // drop the gibberish rows
keep if progress=="100"
keep fb_url phone_num* consent_f* rid_* recipientemail startdate enddate durationinseconds
egen phone = sieve(phone_number), keep(numeric)
drop phone_number
ren phone phone_number
replace phone_number = "1" + phone_number if phone_number!="" // add the country code

ren recipientemail Email
ren startdate startdate_svylastpart
ren enddate enddate_svylastpart
ren durationinseconds durationinseconds_svylastpart
ren fb_url fb_url_2
ren phone_number phone_number_2
ren phone_number_confirm phone_number_confirm_2
ren consent_final consent_final_2
ren consent_final_confir consent_final_confir_2

merge 1:1 rid_consent rid_baseline Email using `tempbm'
replace progress="100" if _merge==3
drop _merge
replace fb_url = fb_url_2 if fb_url==""
replace phone_number = phone_number_2 if phone_number==""
replace phone_number_confirm = phone_number_confirm_2 if phone_number_confirm==""
replace consent_final = consent_final_2 if consent_final==""
replace consent_final_confir = consent_final_confir_2 if consent_final_confir==""

drop phone_number_2 phone_number_confirm_2 consent_final_2 consent_final_confir_2

replace fb_url="" if fb_url=="https://www.facebook.com/"
replace fb_url = subinstr(fb_url," ","",.)

*tag duplicate FB Urls
duplicates tag fb_url, gen(dup_fb_url)
replace dup_fb_url=. if fb_url==""

*tag duplicate phone numbers
duplicates tag phone_number, gen(dup_phone_number)
replace dup_phone_number=. if phone_number==""

tempfile temp
save `temp'

*** merge in info on who is in the experiment from wave 1
import delim using "$data_confidential/Main/contact_list_phone_wave1.csv", clear varn(1) case(preserve)
drop phone_verified
merge 1:m ID Email using `temp' // Luca & Sarah don't match
drop if _merge==1
gen alreadyin=0
replace alreadyin=1 if _merge==3
drop _merge

* tag those people who snuck in via reddit on Sunday, September 30th
gen reddit=0
replace reddit=1 if strpos(referer_prescreen, "reddit")>0 & alreadyin==0
replace reddit=1 if demgroup=="26" & startday==21457 & referer_prescreen=="" & alreadyin==0

tempfile temp_bl
save `temp_bl'

*** check against list of participants of earlier pilot
import delim "$data_confidential/Pilot/baseline_pilot2_ct2.csv", clear varn(1) // import second batch of C&T surveys
tempfile temp
save `temp'

import delim "$data_confidential/Pilot/baseline_pilot2_fb.csv", clear varn(1) // import FB surveys
tempfile temp2
save `temp2'

import delim "$data_confidential/Pilot/baseline_pilot2_ct1.csv", clear varn(1) // import first badge of C&T surveys
append using `temp'
append using `temp2'

drop if strpos(enddate, "2018")==0 // drop the gibberish rows
keep if strpos(emailaddress, "@")!=0 // weed out those who didn't supply email address
replace fb_url = subinstr(fb_url," ","",.)
replace fb_url = "" if fb_url=="https://www.facebook.com/"

duplicates drop emailaddress fb_url, force

ren emailaddress Email2
replace Email2=lower(Email2)

keep Email2 fb_url

preserve
keep Email2
duplicates drop Email2, force
tempfile temppilotemail
save `temppilotemail'
restore

keep fb_url
drop if fb_url==""
duplicates drop fb_url, force
tempfile temppilotfb
save `temppilotfb'

use `temp_bl', clear
gen Email2=lower(Email)

merge m:1 Email2 using `temppilotemail'
gen partic_before=0
replace partic_before=1 if _merge==3
drop if _merge==2
drop _merge

merge m:1 fb_url using `temppilotfb'
replace partic_before=1 if _merge==3
drop if _merge==2
drop _merge

tempfile temp_full
save `temp_full'

* merge in data on existence of FB url
import delim using "$data_confidential/Main/fb_url_existence_checked_final.txt", clear varn(1) case(preserve)
include "code/confidential_do_files/FBurlCheckManual1_confidential.do"

ren emailaddress Email
duplicates drop rid_consent Email fb_url, force
tempfile temp1
save `temp1'

* merge data back to main file
u `temp_full', clear
merge m:1 rid_consent Email /*fb_url*/ using `temp1'
tab _merge // all of master should merge

* add url checks for 2 participants who were checked manually
include "code/confidential_do_files/FBurlCheckManual2_confidential.do"

drop if _merge==2
drop _merge

*** add info on rural/urban

gen zip2 = substr(zip,1,5)
ren zip zip_original
ren zip2 zip
destring zip, replace

tempfile tempt
save `tempt'

* merge in info on state and urban/rural
import delim "$data/GeoData/zip_zcta_crswlk.csv", clear varn(1)
/* Data source: the above file is a merge of two datasets: 
1) A ZIP-code to ZCTA cross-walk as of Q4, 2018, downloaded from 
	https://www.udsmapper.org/zcta-crosswalk.cfm
2) The Census data file "2010 Urban Area to ZIP Code Tabulation Area (ZCTA) Relationship File",  which gives the fraction of the population in a ZCTA who are not living in an urban area, downloaded from https://www2.census.gov/geo/docs/maps-data/data/rel/ua_zcta_rel_10.txt?#
*/
keep zcta zip state rural_fraction
sort zip
merge 1:m zip using `tempt'
drop if _merge==1
drop _merge
tempfile tempt
save `tempt'

* merge in info on county
import excel using "$data/GeoData/ZIP_COUNTY_122018.xlsx", clear firstrow
/* Data source: the above file is the HUD-USPS ZIP-COUNTY Crosswalk, as of Q4, 2018,
downloaded from https://www.huduser.gov/portal/datasets/usps_crosswalk.html 
*/
destring zip, replace
keep zip county
duplicates drop zip, force
merge 1:m zip using `tempt'
drop if _merge==1
drop _merge
gen statefp =substr(county,1,2)
gen countyfp =substr(county,3,3)

*** indicate who was contacted for midline
include "code/confidential_do_files/ChangeParticipantConsent_confidential.do"

gen qualified=1
replace qualified=0 if !( consent_final=="Yes" | consent_final_confir=="No. I want to remain in the study.")
replace qualified=0 if progress!="100"
replace qualified=0 if !(url_valid==1 & dup_rid_consent==. & dup_ipaddress==. & dup_name==0 & dup_name2==0 & dup_email2==0 & dup_fb_url==0 & dup_phone_number==0 & partic_before==0 & reddit==0)
replace qualified=1 if (alreadyin==1 & partic_before==0)
replace qualified=0 if ID==754 // person who emailed to ask to exit study on October 8th

tab qualified

*** drop identifying information and redundant variables
drop zcta	zip	Email	fb_url_2	fb_url	ipaddress	recipientlastname ///
	recipientfirstname	recipientemail	externalreference	locationlatitude ///
	locationlongitude	distributionchannel	userlanguage	firstname	 ///
	middlename	lastname	zip_original	twitter	phone_number_original ///
	phone_number_confirm	datemidline	dateendline	daymidline	dayendline ///
	ipa	referer	ipaddress_prescreen	demgroup	referer_prescreen	phone_number ///
	fn2	ln2	email2	Email2	fb_id	time_checked	group responseid

order ID qualified startdate enddate durationinseconds startdate_* enddate_* durationinseconds_*

*** clean identifying information
foreach var in fb_posimp fb_negimp {
	gen original_`var'=`var'
	replace `var'=strtrim(`var') // remove leading and trailing spaces

	* check what the "none"-answers look like:
	gen ind=0
	replace ind=1 if strpos(`var', "none")>0
	tab `var' if ind==1 // almost all of them are true "nones", and most statements start with "none"
	drop ind

	* set string to zero/missing if it starts with "none"
	replace `var'="" if substr(`var', 1, 4) == "none"

	* check if we're still missing out on a lot of "none"-answers:
	gen ind=0
	replace ind=1 if strpos(`var', "none")>0
	tab `var' if ind==1 // works well
	drop ind

	* compute string length
	gen `var'_length=strlen(`var')
	replace `var'_length=0 if `var'_length==. & original_`var'!="" // set to zero if cleaned-up answer is missing but original is not
	replace `var'_length=. if original_`var'=="" // set to missing if original var is missing

	* replace other obvious zero answers: "nothing" and "not sure"
	replace `var'_length=0 if `var'=="nothing" | `var'=="not sure"

	* take logs
	gen `var'_log=.
	replace `var'_log=log(`var'_length + 1) if `var'_length !=.

	* drop text
	drop original_`var' `var'
}

*** save Baseline
$save "$output_local/baseline_anonymous.dta", replace // export anonymized Baseline

*** save dataset with columns ID and qualified
keep ID qualified
$save "output/ID_qualified_list.dta", replace

*****************************************************
****** Anonymize Midline Data ************
*****************************************************

import delim "$data_confidential/Main/midline_complete.csv", clear varn(1)
* drop gibberish rows
drop if regexm(startdate, "2018")==0
drop if status=="Survey Preview"

ren recipientemail email
replace email = lower(email)

* drop Luca and Sarah
drop if email=="lucabrag@stanford.edu" | email == "saraeich@stanford.edu"

* drop identifying info
drop email ipaddress location* recipient*

*** save midline
$save "output/midline_anonymous.dta", replace // export anonymized Midline


*****************************************************
****** Anonymize Endline Data ************
*****************************************************

import delim "$data_confidential/Main/Endline_complete.csv", clear varn(1)
* drop gibberish rows
drop if regexm(startdate, "2018")==0
ren recipientemail email
replace email = lower(email)

* drop Luca and Sarah
drop if email=="lucabrag@stanford.edu" | email == "saraeich@stanford.edu"

* drop identifying info
drop email ipaddress location* recipient*

* clean up text variables
code_friend_text
code_party_anger_text
drop_text_variables

*** clean identifying information
foreach var in fb_posimp fb_negimp {
	gen original_`var'=`var'
	replace `var'=strtrim(`var') // remove leading and trailing spaces

	* check what the "none"-answers look like:
	gen ind=0
	replace ind=1 if strpos(`var', "none")>0
	tab `var' if ind==1 // almost all of them are true "nones", and most statements start with "none"
	drop ind

	* set string to zero/missing if it starts with "none"
	replace `var'="" if substr(`var', 1, 4) == "none"

	* check if we're still missing out on a lot of "none"-answers:
	gen ind=0
	replace ind=1 if strpos(`var', "none")>0
	tab `var' if ind==1 // works well
	drop ind

	* compute string length
	gen `var'_length=strlen(`var')
	replace `var'_length=0 if `var'_length==. & original_`var'!="" // set to zero if cleaned-up answer is missing but original is not
	replace `var'_length=. if original_`var'=="" // set to missing if original var is missing

	* replace other obvious zero answers: "nothing" and "not sure"
	replace `var'_length=0 if `var'=="nothing" | `var'=="not sure"

	* take logs
	gen `var'_log=.
	replace `var'_log=log(`var'_length + 1) if `var'_length !=.

	* drop text
	drop original_`var' `var'
}

$save "output/endline_anonymous.dta", replace // export anonymized Endline

*****************************************************
****** Anonymize Post-Endline Survey Data ***********
*****************************************************
import delim "$data_confidential/Main/Postendline_survey/Postendline_survey.tsv", clear varn(1)

ren *startdate startdate // fix gibberish startdate
drop if strpos(startdate, "2018")==0 // drop the gibberish rows

* drop Luca and Sarah
drop if recipientemail=="saraeich@stanford.edu" | recipientemail=="lucabrag@stanford.edu"
destring _all, replace
drop if status=="Survey Preview"

* keep only relevant, de-identified variables
keep id battery_days fbh* wta* autom_reac apps_less_use startdate
drop wta1 wta2
drop wta1_explain wta2_explain_t wta_change_t wta_same_t wta2_explain_c wta_change_c wta_same_c
tempfile temp
save `temp'

* merge in hand-coded response-categories to wta_change questions
import delim "$data_confidential/Main/Postendline_survey/wta_change_answers_coded.tsv", clear varn(1) case(lower)
keep id code1 code2 code3
destring _all, replace

lab def type 1 "Convex cost" 2 "Misunderst. 4vs8 wks" 3 "Strategic BDM" 4 "Time shock" 5 "Other" 6 "Anchoring", replace
lab val code1 code2 code3 type
ren code1 wta_change_code1
ren code2 wta_change_code2
ren code3 wta_change_code3

merge 1:m id using `temp'
drop _merge

* clean up text variables
drop_text_variables
replace apps_less_use = "ANONYMIZED" if apps_less_use != ""

$save "output/postendline_anonymous.dta", replace // export anonymized post endline survey

*********************************************************
** Anonymize Post-Endline Email Data **
*********************************************************

import delim "$data_confidential/Main/Postendline_emails/timeuse_email.csv", clear
drop if id == 30000 | id == 30001 // drop Luca and Sarah
keep id clicked*
$save "output/timeuse_anonymous.dta", replace

import delim "$data_confidential/Main/Postendline_emails/politics_email.csv", clear
drop if id == 30000 | id == 30001 | id == 16462 // drop Luca, Sarah and a participant who received the survey twice and who is not in the impact evaluation sample
keep id clicked*
$save "output/politics_anonymous.dta", replace

*****************************************************
****** Anonymize SMS Bounce Reports ******
*****************************************************

import excel "$data_confidential/Main/SMS/SMS_bounce_reports.xlsx", firstrow clear
keep date bounce_message
replace date = subinstr(date,`"""',  "", .)
gen could_not_distribute=0
replace could_not_distribute=1 if strpos(bounce_message, "Could not distribute")
gen undeliv_phone = 0
replace undeliv_phone = 1 if strpos(bounce_message, "Undeliverable")
gen not_supp_interac_svys = 0
replace not_supp_interac_svys = 1 if strpos(bounce_message, "not support interactive surveys")
gen lastpart = substr(bounce_message, strpos(bounce_message, ":") + 1, .)
gen phone = substr(lastpart,1, strpos(lastpart, "(") - 1)
replace phone = subinstr(phone,"+","",.)
replace phone = subinstr(phone," ","",.)
replace phone = subinstr(phone,"-","",.)
split date, p("/")
replace date1 = "0"+date1 if strlen(date1)==1
replace date2 = "0"+date2 if strlen(date2)==1
gen startdate = date3 + "-" + date1 + "-" + date2 + " " + "08:00:00"
drop lastpart bounce_message date*
ren phone phone_number
destring phone_number, replace
*merge in ID from participant ID-phone cross walk
tempfile tempbounce
save `tempbounce'

import delim "$data_confidential/Main/Main_ID_Email_crosswalk.csv", clear varn(1) case(preserve)
keep ID phone_number
merge 1:1 ID using "output/ID_qualified_list.dta"
drop _merge

keep if qualified==1

merge 1:m phone_number using `tempbounce'
tab phone_number if _merge==2
replace ID=1168 if _merge==2 // 1 person who changed phone number half way through
drop if _merge==1
drop _merge qualified

tempfile smsbounce
save `smsbounce'

*****************************************************
****** Anonymize SMS response data  ******
*****************************************************

import delim "$data_confidential/Main/SMS/SMS_complete.csv", clear varn(1) case(lower)
* drop gibberish rows
drop if regexm(startdate, "2018")==0
ren q_recipientphonenumber phone_number
ren id ID
destring ID phone_number, replace

* append bounce info
append using `smsbounce'
replace could_not_distribute=0 if could_not_distribute==.
replace undeliv_phone=0 if undeliv_phone==.
replace not_supp_interac_svys=0 if not_supp_interac_svys==.

drop if ID==30000 | ID==30001 // Sarah and Luca

* drop identifying info
keep ID startdate enddate progress *_sms mood* could_not_distribute undeliv_phone not_supp_interac_svys
order ID startdate enddate progress *_sms mood* could_not_distribute undeliv_phone not_supp_interac_svys

$save "$output_local/sms_anonymous.dta", replace // export anonymized data

*****************************************************
***** Anonymize FB deactivation monitoring data  ****
*****************************************************

import delim "$data_confidential/Main/fb_deact_status_complete.txt", clear /*varn(1)*/

keep v1 v3 v5

tempfile temp
save `temp'

import delim "$data_confidential/Main/all_main_checks_pre_midline.txt", clear /*varn(1)*/
append using `temp'

ren v1 datetime
ren v3 id
ren v5 enabled
drop if id==. // drop the 4 gibberish rows
replace enabled = v4 if v2=="1" // this fixes an individual entry for which the columns entries shifted around
replace id= 1 if v2=="1"

keep datetime id enabled

$save "output/fb_deact_status_anonymous.dta", replace // export anonymized data

*****************************************************
*****  Anonymize Reasons For Reactivation data  *****
*****************************************************

import delim "$data_confidential/Main/ReasonsForReactivation/Reactivation_reasons_complete.csv", clear varn(1)
* drop gibberish rows
drop if regexm(startdate, "18")==0
* keep de-identified data
keep startdate enddate q1* id classify_other
* clean variable names
ren q1 reactivate_reason
ren q1_3_text reactivate_app
ren q1_6_text reactivate_other_reason
order id startdate enddate reactivate_reason reactivate_app reactivate_other_reason classify_other

* clean up text variables
drop_text_variables

$save "output/reasons_reactivation_anonymous.dta", replace // export anonymized data

*****************************************************
*****  Anonymize Twitter data  *****
*****************************************************

* read in list of all participants and their Twitter handles
import delim "$data_confidential/Main/Twitter/twitter_handles_to_check.csv", clear varn(1)
drop if id==30000 | id==30001 // Sarah and Luca
tempfile allhandles
save `allhandles'

* read in list of handles that were not found or that returned an error
import delim using "$data_confidential/Main/Twitter/handles_that_do_not_exist.txt",  clear
tempfile badhandles
save `badhandles'
import delim using "$data_confidential/Main/Twitter/handles_skipped_due_to_error.txt",  clear
append using `badhandles'
ren v1 twitter

* mark those participants whose twitter we found
merge 1:m twitter using `allhandles'
drop if _merge==1 // 7 handles don't merge back, but we could match them manually, see ID list below
gen has_twitter=.
replace has_twitter=1 if twitter!="" & _merge!=3 & (id!=23724 & id!=16567 & id!=14358 & id!=13894 & id!=2245 & id!=9580 & id!=472 )
keep id has_twitter
tempfile twitterindicator
save `twitterindicator'

* import tweet-level data
import delim using "$data_confidential/Main/Twitter/twitter_data.txt", varn(1) clear

gen tweeted=1
ren participant_id id
keep id tweeted datetime is_retweet
gen originalorder=_n // preserve original tweet order
merge m:1 id using `twitterindicator'
replace has_twitter=0 if _merge==2 // replace has twitter indicator with zero if person is never observed tweeting
drop _merge
sort originalorder
drop originalorder
order id has_twitter datetime tweeted is_retweet
replace has_twitter=1 if has_twitter==. & tweeted==1

$save "output/tweets_anonymous.dta", replace // export anonymized data
