# Replication: The Welfare Effects of Social Media (AER)

*Haoyun (Jacqueline) Hong  
PhD Student, Information Systems  
NYU Stern School of Business*

This repository provides a **fully Stata-based replication** of:

> Allcott, Braghieri, Eichmeyer, and Gentzkow (2020)  
> *The Welfare Effects of Social Media*  
> **American Economic Review**

---

## Paper and Official Replication Materials

- **Published paper (AER):**  
  https://www.aeaweb.org/articles?id=10.1257/aer.20190658

- **Official replication package (AEA Data & Code):**  
  https://www.openicpsr.org/openicpsr/project/112081/version/V1/view

**Important note**  
The official replication relies on a YAML-based pipeline with Python wrappers.  
This repository **reimplements the entire workflow using only Stata `.do` files**, with all configuration explicitly written in code.

---

## Overview

This replication re**Produces:**

- construction of the main analysis dataset  
- descriptive statistics and balance checks  
- IV, ITT, and usage-based estimates  
- heterogeneous treatment effects (HTE)  
- all major figures and tables in the paper  

The goal is **econometric transparency**, not software orchestration.

---

## 1. Software Requirements

- Stata 17 or 18 (SE or MP recommended)
- macOS or Linux

### Required Stata packages

Install once in Stata:

```stata
ssc install ivreg2
ssc install estout
ssc install coefplot
ssc install ietoolkit
ssc install moremata
```
---

## 2. Repository Structure (Simplified)

```bash
.
├── data/
│   ├── code/
│   │   ├── _ado_path.do
│   │   ├── DataPrepMasterFile.do
│   │   └── MakeIndices.do
│   └── output/
│       └── final_data.dta
│
├── analysis/
│   ├── code/
│   │   ├── descriptive/
│   │   │   └── MakeTablesAndFigures.do
│   │   └── impact/
│   │       ├── ImpactAnalysis.do
│   │       ├── Regression.do
│   │       ├── SMSAnalysis.do
│   │       ├── SWBAnalysis.do
│   │       ├── NewsAnalysis.do
│   │       ├── PolarizationAnalysis.do
│   │       ├── WTAAnalysis.do
│   │       └── L2Analysis.do
│   └── output/
│       ├── figures/
│       ├── tables/
│       └── tmp/
│
├── lib/
│   ├── ado/
│   └── stata/
│       ├── DefineVarsets.do
│       ├── LabelVariables.do
│       ├── Regression.do
│       └── SetGlobals.do
│
├── confidential/   # Not tracked (restricted data)
├── LICENSE
└── README.md
```

The only dataset used in analysis is:

```bash
data/output/final_data.dta
```

## 3. How to Run the Replication

### Step 1. Build the Analysis Dataset

```stata
do data/code/DataPrepMasterFile.do
```

This script:
- merges survey, SMS, Facebook log, and voting data
- constructs treatment, compliance, and instrument variables
- builds outcome indices
- saves data/output/final_data.dta

### Step 2. Descriptive Statistics and Balance

```stata
do analysis/code/descriptive/MakeTablesAndFigures.do
```
**Produces:**
- baseline Facebook opinion distributions
- balance tables
- SMS response rates
- compliance and first-stage figures

**Outputs:**

```bash
analysis/output/figures/
analysis/output/tables/
```

### Step 3. Main Impact Analysis

```stata
do analysis/code/impact/ImpactAnalysis.do
```

**Produces:**

Specifications
- IV (2SLS)
- ITT
- Usage-based IV


Outcome families
- Time use
- News consumption
- Political polarization
- Subjective well-being
- Social interaction
- Facebook opinions
- Post-experiment behavior
- Voting outcomes


Heterogeneous Treatment Effects (HTE)
- age
- baseline Facebook usage
- political affiliation
- beliefs about researcher agenda
- baseline Facebook opinions


**Outputs:**

```bash
analysis/output/figures/
analysis/output/tmp/    # stored .sters files
```

### 4. Main Results to Report

Key figures for a replication report:
- Overall IV estimates by outcome family
    - *_IV_unweighted.png
- Subjective well-being
    - swb_IV_unweighted.png
- News and polarization
    - newspol_IV_unweighted.png
- Facebook opinions and post-experiment behavior
    - postexp_opinions_IV_unweighted.png
- Selected HTE figures (age, usage intensity)


### 5. Econometric Design Summary
- Randomized encouragement design
- LATE identified for compliers
- Treatment verified using Facebook administrative logs
- Outcome indices standardized using control-group moments
- HTE results are exploratory


### 6. Data Availability

This repository does not include confidential raw data.

To run the full replication, access is required to:
- anonymized survey data
- Facebook administrative logs
- voting records (L2 data)


### 7. Differences from the Official Replication Package

#### 7.1 No YAML or Python Pipeline

The official replication uses YAML configuration files and Python wrappers to orchestrate Stata execution.

This repository:
- does not use YAML
- does not use Python
- runs entirely via plain Stata .do files

All specifications, samples, and paths are explicitly defined in code.



#### 7.2 Identification and Sample Auditing

This replication adds:
- explicit checks for empty or degenerate samples
- visible failures when sample restrictions eliminate observations
- clear separation of ITT, IV, and usage-based specifications

This makes identifying variation transparent and auditable.


#### 7.3 Transparent Heterogeneous Treatment Effects

HTE are implemented using:
- explicit subgroup indicators
- one .sters file per HTE specification
- direct mapping from estimation objects to figures

#### 7.4 Direct Mapping from Code to Paper Figures

Each major figure corresponds to a specific .do block.

Output files use descriptive names encoding:
- outcome family
- specification
- weighting scheme

This makes the repository suitable for teaching and extensions.


#### 7.5 Focus on Econometric Replication

The goal is not to replicate the original software architecture, but to replicate and scrutinize the econometric content of the paper.

This version prioritizes clarity over automation.


#### 7.6 Software Aging and Version Compatibility

The original pipeline depends on:
- deprecated Python modules
- older PyYAML APIs
- outdated Stata syntax and package options

This repository avoids these issues by:
- eliminating Python and YAML dependencies
- updating Stata syntax where necessary
- ensuring regressions fail loudly rather than silently

Lesson: reproducibility depends on software stability as well as data availability.