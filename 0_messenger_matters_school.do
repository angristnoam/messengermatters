* ============================================================================
* messenger_matters_school.do
* ----------------------------------------------------------------------------
*   Self-contained Stata replication of all tables and figures in
*     Angrist & Anabwani (2026) "The Messenger Matters", PNAS Nexus
*   using  a school-level dataset:
*     data/messenger_matters_school.dta  
*
*   Produces:
*     output/tables/table{1,2,3}_school.tex     (LaTeX fragments via esttab)
*     output/figures/figure1.pdf   (Panels A and B)
*     output/figures/figure2.pdf   (pregnancy CDF, junior girls)
*
* ============================================================================

clear all
set more off
set varabbrev off

capture mkdir output
capture mkdir output/tables
capture mkdir output/figures

* ----- Auto-install required user-contributed commands ---------------------
foreach pkg in estout cdfplot grc1leg {
    capture which `pkg'
    if _rc != 0 {
        di as txt "Installing `pkg' from SSC ..."
        ssc install `pkg', replace
    }
}

* ============================================================================
* Load and prepare
* ============================================================================
use "data/messenger_matters_school.dta", clear
di as result _newline "Loaded " _N " schools, " c(k) " columns."

* ----- Treatment dummies derived inline from school_arms (1=Peer,2=Tch,3=Ctrl)
gen byte Peer    = (school_arms == 1)
gen byte Teacher = (school_arms == 2)
gen byte Control = (school_arms == 3)
gen byte treat   = inlist(school_arms, 1, 2)
label var Peer    "Near-peer arm"
label var Teacher "Teacher arm"
label var Control "Control arm"
label var treat   "Either treatment arm (Near-peer or Teacher)"

* ----- Pregnancy success count for grouped logit ----------------------------
gen long fromschool_pregnancy_sum = round(fromschool_pregnancy_mean * n_obj)
label var fromschool_pregnancy_sum "Girls reporting from-school pregnancy"

* ----- From-school pregnancy as percent  -----------
gen double fromschool_preg_pct = fromschool_pregnancy_mean * 100
label var fromschool_preg_pct "From-school pregnancy rate (%)"

* ----- Baseline controls  ------------------------------------
global controls "b_age_admin b_female_admin b_enroll_f b_enroll_m b_dropout_f_total b_dropout_m_total b_best_preg_class b_ever_preg b_best_num_girls b_literacy_index"

* ============================================================================
* TABLE 1  -  Knowledge of HIV risk (girls, school-level WLS)
*     Post-intervention beliefs  -> n_tot_post
*     12-month follow-up beliefs -> n_tot_end
* ============================================================================
eststo clear
foreach y in p_d_m_high_risk_40_49 p_d_risk_part_olderpeople {
    eststo `y' : reg `y'_mean Peer Teacher i.school_region i.school_type ///
        [aweight = n_tot_post], robust
    qui sum `y'_mean if Control == 1 [aweight = n_tot_post]
    estadd scalar mean = r(mean)
	qui sum n_tot_post if e(sample)
	estadd scalar N_indiv = r(sum)
    qui test Peer = Teacher
    estadd scalar equal = r(p)
}
foreach y in e_d_m_high_risk_40_49 e_d_risk_part_olderpeople {
    eststo `y' : reg `y'_mean Peer Teacher i.school_region i.school_type ///
        [aweight = n_tot_end], robust
    qui sum `y'_mean if Control == 1 [aweight = n_tot_end]
    estadd scalar mean = r(mean)
	qui sum n_tot_end if e(sample)
	estadd scalar N_indiv = r(sum) 
    qui test Peer = Teacher
    estadd scalar equal = r(p)
}

foreach type in tex md {
esttab p_d_m_high_risk_40_49 p_d_risk_part_olderpeople ///
       e_d_m_high_risk_40_49 e_d_risk_part_olderpeople ///
    using "output/tables/table1.`type'", ///
    fragment label noomit nobaselevel nolines replace ///
    drop(_cons *.school_region *.school_type) ///
    cells(b(fmt(3)) se(par fmt(3)) ci(par fmt(3)) p(par("\{" "\}") fmt(3))) ///
    collabels(, none) ///
    mtitles("HIV Belief" "Risk Belief" "HIV Belief" "Risk Belief") ///
    mgroups("Beliefs Post Intervention" "Beliefs After 12 Months", ///
        pattern(1 0 1 0) prefix(\multicolumn{@span}{c}{) suffix(}) span ///
        erepeat(\cmidrule(lr){@span})) ///
    posthead(\hline) ///
    stats(mean N_indiv r2 equal, fmt(3 0 3 3) ///
        labels("Control Mean" "Observations" "R-Squared" "p-val: Near-Peer = Teacher")) ///
    starlevels()
}

* ============================================================================
* TABLE 2  -  Relative-risk beliefs (girls), 12-month follow-up
* ============================================================================
eststo clear
foreach grp in All Junior Rural {
    if "`grp'" == "All"    local cond ""
    if "`grp'" == "Junior" local cond "if school_type == 1"
    if "`grp'" == "Rural"  local cond "if school_region != 4"
    if "`grp'" == "All"    local cmean ""
    if "`grp'" == "Junior" local cmean "& school_type == 1"
    if "`grp'" == "Rural"  local cmean "& school_region != 4"

    foreach y in int_belief_hiv int_belief_risk {
        eststo `y'_`grp' : reg `y'_mean Peer Teacher ///
            i.school_region i.school_type [aweight = n_end] `cond', robust
        qui sum `y'_mean if Control == 1 `cmean' [aweight = n_end]
        estadd scalar mean = r(mean)
		qui sum n_end if e(sample)
		estadd scalar N_indiv = r(sum) 
        qui test Peer = Teacher
        estadd scalar equal = r(p)
    }
}

foreach type in tex md {
esttab int_belief_hiv_All    int_belief_risk_All ///
       int_belief_hiv_Junior int_belief_risk_Junior ///
       int_belief_hiv_Rural  int_belief_risk_Rural ///
    using "output/tables/table2.`type'", ///
    fragment label noomit nobaselevel nolines replace ///
    drop(_cons *.school_region *.school_type) ///
    cells(b(fmt(3)) se(par fmt(3)) ci(par fmt(3)) p(par("\{" "\}") fmt(3))) ///
    collabels(, none) ///
    mtitles("HIV Belief" "Risk Belief" "HIV Belief" "Risk Belief" ///
            "HIV Belief" "Risk Belief") ///
    mgroups("All Girls" "Junior Girls" "Rural Girls", ///
        pattern(1 0 1 0 1 0) prefix(\multicolumn{@span}{c}{) suffix(}) span ///
        erepeat(\cmidrule(lr){@span})) ///
    posthead(\hline) ///
    stats(mean N_indiv equal, fmt(3 0 3) ///
        labels("Control Mean" "Observations" "p-val: Near-Peer = Teacher")) ///
    starlevels()
}

* ============================================================================
* TABLE 3  -  From-school pregnancy outcomes (girls)
* ============================================================================
eststo clear
foreach grp in All Junior Rural {
    if "`grp'" == "All"    local cond ""
    if "`grp'" == "Junior" local cond "if school_type == 1"
    if "`grp'" == "Rural"  local cond "if school_region != 4"
    if "`grp'" == "All"    local cmean ""
    if "`grp'" == "Junior" local cmean "& school_type == 1"
    if "`grp'" == "Rural"  local cmean "& school_region != 4"

    eststo OLS_`grp' : reg fromschool_preg_pct treat Teacher $controls ///
        i.school_region i.school_type [aweight = n_obj] `cond', robust
    qui sum fromschool_preg_pct if Control == 1 `cmean' [aweight = n_obj]
    estadd scalar mean = r(mean)
	qui sum n_obj if e(sample)
	estadd scalar N_indiv = r(sum)
}

foreach grp in All Junior Rural {
    if "`grp'" == "All"    local cond ""
    if "`grp'" == "Junior" local cond "if school_type == 1"
    if "`grp'" == "Rural"  local cond "if school_region != 4"
    if "`grp'" == "All"    local cmean ""
    if "`grp'" == "Junior" local cmean "& school_type == 1"
    if "`grp'" == "Rural"  local cmean "& school_region != 4"

    eststo Logit_`grp' : glm fromschool_pregnancy_sum treat Teacher $controls ///
        i.school_region i.school_type `cond', ///
        family(binomial n_obj) link(logit) robust
    qui sum fromschool_preg_pct if Control == 1 `cmean' [aweight = n_obj]
    estadd scalar mean = r(mean)
	qui sum n_obj if e(sample)
	estadd scalar N_indiv = r(sum)

}

* Use Sex Education and Sex Education x Teacher as labels
label var treat   "Sex Education"
label var Teacher "Sex Education $\times$ Teacher"

foreach type in tex md {
esttab OLS_All OLS_Junior OLS_Rural Logit_All Logit_Junior Logit_Rural ///
    using "output/tables/table3.`type'", ///
    fragment label noomit nobaselevel nolines replace ///
    drop(_cons *.school_region *.school_type $controls) ///
    cells(b(fmt(3)) se(par fmt(3)) ci(par fmt(3)) p(par("\{" "\}") fmt(3))) ///
    collabels(, none) nonum eqlabels(none) ///
    mtitles("All Girls" "Junior Girls" "Rural Girls" ///
            "All Girls" "Junior Girls" "Rural Girls") ///
    mgroups("Pregnancy Incidence (OLS)" "Pregnancy Incidence (Logistic)", ///
        pattern(1 0 0 1 0 0) prefix(\multicolumn{@span}{c}{) suffix(}) span ///
        erepeat(\cmidrule(lr){@span})) ///
    posthead(\hline) ///
    stats(mean N_indiv, fmt(3 0) labels("Control Mean" "Observations")) ///
    starlevels() 
}

* ============================================================================
* FIGURE 1  -  Kernel densities of HIV-belief outcomes by treatment arm
*   Panel A: Post-intervention HIV knowledge (school-level mean, girls)
*   Panel B: 12-month relative-risk index (school-level mean, girls),
*            trimmed to 2.5/97.5 percentile for visual clarity
* ============================================================================
set scheme s2color

twoway ///
    (kdensity p_d_m_high_risk_40_49_mean if school_arms == 3, ///
        lcolor("0 191 127") lwidth(medthick)) ///
    (kdensity p_d_m_high_risk_40_49_mean if school_arms == 2, ///
        lcolor("212 17 89") lwidth(medthick)) ///
    (kdensity p_d_m_high_risk_40_49_mean if school_arms == 1, ///
        lcolor("26 133 255") lwidth(medthick)) ///
    , title("Panel A: Beliefs", size(medsmall)) ///
      xtitle("HIV knowledge") ///
      xlabel(0(0.2)1) ylabel(0(2)10) ///
      legend(order(1 "Control" 2 "Teacher" 3 "Near-peer") rows(1)) ///
	 graphregion(color(white))  ///
	  ytitle("Density") ///
      name(g1a, replace)

* Trim 2.5/97.5 for Panel B
qui sum int_belief_hiv_mean, detail
local lo = r(p2_5)
local hi = r(p97_5)

twoway ///
    (kdensity int_belief_hiv_mean if school_arms == 3 & ///
        inrange(int_belief_hiv_mean, `lo', `hi'), ///
        lcolor("0 191 127") lwidth(medthick)) ///
    (kdensity int_belief_hiv_mean if school_arms == 2 & ///
        inrange(int_belief_hiv_mean, `lo', `hi'), ///
        lcolor("212 17 89") lwidth(medthick)) ///
    (kdensity int_belief_hiv_mean if school_arms == 1 & ///
        inrange(int_belief_hiv_mean, `lo', `hi'), ///
        lcolor("26 133 255") lwidth(medthick)) ///
    , title("Panel B: Belief Shifts as Intended", size(medsmall)) ///
      xtitle("Relative HIV Knowledge Belief Index") ///
      ylabel(0(2)10) ///
      legend(order(1 "Control" 2 "Teacher" 3 "Near-peer") rows(1)) ///
	 graphregion(color(white))  ///
	  ytitle("Density") ///
      name(g1b, replace)

* Combine with a single shared legend below
capture which grc1leg
if _rc == 0 {
    grc1leg g1a g1b, ycommon legendfrom(g1a) ///
        position(6) ring(1) ///
        graphregion(color(white)) ysize(4) xsize(11)
}
else {
    graph combine g1a g1b, ycommon ///
        graphregion(color(white)) ysize(4) xsize(11)
		plotregion(fcolor(gray*.25))
}

graph export "output/figures/figure1.pdf", replace

* ============================================================================
* FIGURE 2  -  CDF of from-school pregnancy rate
* ============================================================================
preserve
keep if school_type == 1
cdfplot fromschool_preg_pct, by(school_arms) ///
    xtitle("School Pregnancy Incidence Rate, Junior Schools") ///
    ytitle("Cumulative Probability") ///
    xlabel(0(1)3) ylabel(0(0.2)1) ///
    legend(label(1 "Near-peer") label(2 "Teacher") label(3 "Control") ///
           order(3 2 1) rows(1) position(6) ring(1))  ///
		graphregion(color(white)) 

graph export "output/figures/figure2.pdf", replace
restore
