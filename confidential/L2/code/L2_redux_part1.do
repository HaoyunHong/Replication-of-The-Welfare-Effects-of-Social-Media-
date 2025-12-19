********************************************************************************
* L2_redux_part1.do
*
* Import raw L2 data files and select variables of interest
********************************************************************************

********************************************************************************
* Define environment
********************************************************************************
adopath + "../lib/ado"
yaml read YAML using "../config.yaml"
yaml read YAML_user using "../config_user.yaml"
include "/Users/haoyunhong/Desktop/MetricsFinal/lib/stata/SetGlobals.do"

global data_L2 "external/raw_L2"
global output_local "output_local"

yaml global python = YAML_user.local.executables.python

********************************************************************************
* Import data
********************************************************************************

local list ///
	VM2--AL--2019-05-16  ///
	VM2--AK--2019-05-03 ///
	VM2--AR--2019-05-13 ///
	VM2--AZ--2019-05-10 ///
	VM2--WV--2019-05-12 ///
	VM2--WY--2019-05-12 /// 
	VM2--CA--2019-05-30 ///
	VM2--CO--2019-05-08 ///
	VM2--DC--2019-06-05 ///
	VM2--DE--2019-05-10 ///
	VM2--GA--2019-05-11 ///
	VM2--HI--2019-05-13 ///
	VM2--IA--2019-05-24 ///
	VM2--ID--2019-05-03 ///
	VM2--IN--2019-05-03 ///
	VM2--KS--2019-05-03 ///
	VM2--KY--2019-05-10 ///
	VM2--LA--2019-05-15 ///
	VM2--MA--2019-05-10 ///
	VM2--MD--2019-05-10 ///
	VM2--ME--2019-05-03 ///
	VM2--MN--2019-05-10 ///
	VM2--MO--2019-06-03 ///
	VM2--MS--2019-05-12 ///
	VM2--MT--2019-05-03 ///
	VM2--ND--2019-05-13 ///
	VM2--NE--2019-05-24 ///
	VM2--NH--2019-05-13 ///
	VM2--NM--2019-05-03 ///
	VM2--NV--2019-06-04 ///
	VM2--OK--2019-05-03 ///
	VM2--OR--2019-05-08 ///
	VM2--RI--2019-05-10 ///
	VM2--SC--2019-05-11 ///
	VM2--SD--2019-05-23 ///
	VM2--TN--2019-05-10 ///
	VM2--UT--2019-05-03 ///
	VM2--VA--2019-05-11 ///
	VM2--VT--2019-05-12 ///
	VM2--WA--2019-05-22 ///
	VM2--WI--2019-05-10 ///
	VM2--WV--2019-05-12 ///
	VM2--WY--2019-05-12 ///
	VM2--CT--2019-06-03 ///
	VM2--NJ--2019-05-13 ///
	VM2--TX--2019-05-24 ///
	VM2--PA--2019-05-09 ///
	VM2--MI--2019-05-13 ///
	VM2--NC--2019-05-10 ///
	VM2--OH--2019-05-22 ///
	VM2--IL--2019-05-14 ///
	VM2--NY--2019-05-14 ///
	VM2--FL--2019-05-26

* Run shell that selects columns we need, and turns strings into bytes
foreach v in `list' {
	capture erase "$data_L2/VH.tab"
	capture erase "$data_L2/DG.tab"
	capture erase "$data_L2/temp.txt"
	
	local state = substr("`v'", 6, 2)
	capture erase "$data_L2/`state'.txt"
	di "`state'"
	unzipfile "$data_L2/`v'", replace
	erase "$data_L2/`v'-VOTEHISTORY_DataDictionary.csv"
	erase "$data_L2/`v'-DEMOGRAPHIC_DataDictionary.csv"
	!mv "$data_L2/`v'-VOTEHISTORY.tab" "VH.tab"
	!mv "$data_L2/`v'-DEMOGRAPHIC.tab" "DG.tab"
	
	!python L2_redux_part2.py
	!mv "$data_L2/temp.txt" "$data_L2/`state'.txt"
	erase "$data_L2/VH.tab"
	erase "$data_L2/DG.tab"
	zipfile "$data_L2/`state'.txt", saving("$output_local/`state'", replace)
	erase "$data_L2/`state'.txt"
}
