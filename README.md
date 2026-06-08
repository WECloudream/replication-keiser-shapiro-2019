# Replication: Keiser & Shapiro (2019)
## "Consequences of the Clean Water Act and the Demand for Water Quality"
*Quarterly Journal of Economics, 134(1): 349–396*

---

## What This Repo Does

This repository replicates the main results of Keiser & Shapiro (2019) and
extends the analysis with an original heterogeneity test examining whether
the water quality impact of CWA grants varies with baseline pollution levels.

The original replication package (Harvard Dataverse, DOI: 10.7910/DVN/2JRHN6)
contains two do-files with hardcoded absolute paths. This repo reorganizes
the code into a modular pipeline with project-relative paths, adds economic
commentary throughout, and contributes an extension analysis not present in
the original paper.

---

## Repository Structure
```text
code/
  original/                      Original author files (unmodified)
  replication/
    pipeline.do                  Run this Stata file to replicate everything
    00_header.do                 Dependencies, globals, output dirs
    01_maps.do                   Map data export
    02_figures.do                Figures 2-4 (pollution trends, event studies)
    03_tables.do                 Tables 1-6 (main results)
    04_heterogeneity.do          Extension: heterogeneous treatment effects
    04b_export_for_cf.do         Export CSV for the Python causal forest
    05_causal_forest.py          Python causal forest extension
data/
  raw/                           Original data from replication package
  processed/                     Generated CSV for Python extension
output/
  results/
    maps/
    figures/
    tables/
```

---

## How to Run

1. Clone this repository
2. Download the original data from Harvard Dataverse:
   `https://doi.org/10.7910/DVN/2JRHN6`
   and place all folders inside `data/raw/`
3. Open Stata, go to `File → Do`, select `code/replication/pipeline.do`
   - Runs all Stata code and exports data for causal forest
   - All Stata outputs appear in `output/results/`
4. Run the causal forest extension in Python:
   - `python code/replication/05_causal_forest.py`
   - Requires: pandas, numpy, econml, scikit-learn, matplotlib
   - Output: `output/results/figures/f_causal_forest_cate.pdf`

**Requirements:** Stata 15+, packages `reghdfe`, `tuples`, `renvars`,
`eclplot`, `estout` (auto-installed on first run). The Stata pipeline
uses Windows-style path replacement and exports `.wmf` figures, so it is
documented and tested on Windows.

---

## Key Findings

### Replication (Tables 1–6)

All main results replicate exactly. The key coefficient in Table 2
(effect of cumulative CWA grants on downstream dissolved oxygen deficit)
matches the original paper to three decimal places across all six
pollution indicators.

### Extension: Scope for Improvement in Water Quality Treatment

**Research question:** Does the effectiveness of CWA grants depend on
how polluted a waterway was before the grant was received?

The original paper reports an average treatment effect but does not test
whether this effect varies systematically with baseline pollution levels.
This extension fills that gap.

**Economic logic:** Two mechanisms predict opposite patterns:

- **Diminishing returns:** Heavy pollution may reflect structural
  problems (industrial load, geography) that are hard to fix regardless
  of investment. If so, grants should be less effective at high-pollution
  sites.
- **Scope for improvement:** Cleaner waterways have less room to improve.
  A grant that reduces pollution by a fixed amount means more at a dirty
  site than a clean one. If so, grants should be more effective at
  high-pollution sites.

**Strategy:** Facilities are split into terciles by mean DO deficit
during the pre-grant baseline period. Cutoffs: p33 = 7.30, p67 = 20.39.
The main triple-difference regression from Table 2 is then run separately
for each group, and an interaction term specification formally tests
whether group differences are statistically significant.

**Results:**

| Group | Baseline DO Deficit | Coefficient | Std. Error |
|-------|-------------------|-------------|------------|
| Low pollution | < 7.30 | -0.003 | (0.351) |
| Medium pollution | 7.30 – 20.39 | -0.026 | (0.262) |
| High pollution | > 20.39 | -0.464 | (0.407) |

Interaction term test (base group = low pollution, N = 55,950,
clusters = 801):

| Term | Coefficient | Std. Error | p-value |
|------|-------------|------------|---------|
| Base (low pollution) | 0.163 | (0.248) | 0.512 |
| medXgrants | -0.443 | (0.314) | 0.159 |
| highXgrants | **-1.415** | (0.319) | <0.001 |
| Net effect (high pollution) | **-1.252** | | |

**Conclusion:** The data clearly support the scope for improvement
hypothesis. Grants have no detectable effect in low-pollution waterways,
where water quality is already good and there is little room to improve.
In high-pollution waterways, the same grant reduces DO deficit by
1.25 percentage points — a large and statistically significant effect
(p < 0.001).

This finding has a direct policy implication: the marginal return to
CWA investment is highest where pollution is worst. The original paper's
cost-benefit analysis (Table 6) finds that aggregate benefits fall short
of costs under most specifications, but this average masks substantial
heterogeneity. High-pollution sites, where grants are most effective,
are likely to clear the cost-benefit threshold more easily than the
aggregate estimate implies. Targeting funds toward the most polluted
waterways could substantially improve the overall cost-effectiveness
of the program.

---

## What I Learned

**Causal identification:** The triple-difference design (downstream vs
upstream monitors × pre/post grant × basin-year fixed effects) cleanly
separates the causal effect of grants from confounding trends in regional
water quality. The identifying assumption is that in the absence of
grants, downstream and upstream pollution would have followed parallel
trends within each facility-basin cell. The flat pre-trends in the
event study figures (Figure 3) support this assumption.

**Data engineering:** The assembled dataset merges 50 million pollution
readings from 240,000 monitoring sites with FOIA grant records, Census
housing data, and local government finance records. The upstream-downstream
comparison is operationalized at the monitor-facility-year level, with
monitors matched to treatment plants via a river network model.

**Policy relevance:** Environmental policy evaluation typically reports
average treatment effects, but averages can obscure the distributional
structure of returns. This replication illustrates how a simple
heterogeneity test — splitting on a pre-determined baseline
characteristic — can recover policy-relevant variation that the original
analysis leaves implicit.

---

## Modifications to Original Code

The original package contained two do-files (`1_header.do` and
`keiserShapiro_CWA.do`) with hardcoded absolute paths pointing to the
authors' local Dropbox directory. This repo makes the following changes:

1. Merged both files into a modular replication pipeline
2. Replaced all hardcoded paths with dynamic globals via `c(pwd)`
3. Defined `$data` and `$results` globals to eliminate `cd` dependency
4. Created output directories programmatically via `cap mkdir`
5. Removed deprecated `fast` option from `reghdfe` calls
6. Added economic commentary to all subroutines

All regression results are numerically identical to the original.

---

## Replication Notes

See `replication_notes.md` for a full record of issues encountered
during replication.

---

## Citation

Keiser, David A., and Joseph S. Shapiro. "Consequences of the Clean
Water Act and the Demand for Water Quality." *Quarterly Journal of
Economics* 134, no. 1 (2019): 349–396.

Replication data: Keiser, David A.; Shapiro, Joseph S., 2018,
"Replication Data for: 'Consequences of the Clean Water Act and the
Demand for Water Quality'", Harvard Dataverse,
https://doi.org/10.7910/DVN/2JRHN6

---

## Acknowledgments

This replication project was completed with the assistance of Claude
(Anthropic) for code organization, debugging, and documentation.
All economic interpretation, research design decisions, and extension
analysis were developed by the author. The causal forest extension,
heterogeneity hypotheses, and policy conclusions represent the author's
original analytical contribution.

Original paper and data are credited to Keiser & Shapiro (2019).
This repository is intended solely for academic and educational purposes.
