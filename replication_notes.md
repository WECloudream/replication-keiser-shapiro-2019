# Replication Notes
## Keiser & Shapiro (2019) — Clean Water Act

---

## Replication Status

**All main results replicate exactly.** Tables 1–6 match the original
paper to three decimal places. Event study figures reproduce the same
qualitative patterns.

---

## Environment

- Stata 17 MP, Windows 11
- Packages: reghdfe, tuples, renvars, eclplot, estout
- Runtime: approximately 45–60 minutes for full pipeline

---

## Issues Encountered

### 1. Hardcoded absolute paths
The original `1_header.do` opens with:
```stata
gl dropbox "E:/Dropbox/CleanWaterAct/dataSTATA/keiserShapiro_replication"
```
This path is specific to the authors' machine and fails immediately on
any other system. Fixed by replacing with a dynamic global:
```stata
global root = subinstr("`c(pwd)'", "\code\replication", "", .)
```
Note: `c(pwd)` returns the correct path only when the do-file is
executed via `File → Do` in Stata, not via command-line `do`. This
behavior is a known limitation of Stata's working directory handling
and is documented in the pipeline header.

### 2. Deprecated `fast` option in reghdfe
The `graphImpact` subroutine calls:
```stata
reghdfe ... vce(cluster id_watershed) fast
```
The `fast` option is not supported in current versions of reghdfe
and throws `r(198)`. Removed the option; results are unaffected.

### 3. Output directory structure
The original code writes to `results/maps/`, `results/figures/`,
`results/tables/` as relative paths from the data directory. These
directories are not created automatically and must exist before
running. Fixed by adding `cap mkdir` calls in `00_header.do` and
redirecting all output to `output/results/` via the `$results` global.

### 4. Graph export format
Original code exports figures as `.wmf` (Windows Metafile), which
is a proprietary format not viewable on non-Windows systems. Kept
as-is for exact replication; can be changed to `.pdf` by replacing
`.wmf` with `.pdf` in `02_figures.do` and `04_heterogeneity.do`.

### 5. Stata working directory behavior
`c(pwd)` in Stata returns the current working directory at execution
time, not the location of the do-file. Running `pipeline.do` via
command line from a different directory will cause path resolution
to fail. The correct way to run is to open
`code/replication/pipeline.do` via `File → Do` in the Stata GUI, which
sets the working directory to the file's location.

---

## Notes on the Data

### Baseline variable
The `ddd_*.dta` files contain a `baseline` indicator (= 1 for the
pre-grant period). Approximately 15% of observations are flagged as
baseline. Many facility-downstream pairs have zero baseline observations,
meaning they entered the sample only after grant receipt. For the
heterogeneity extension, facility-level baseline pollution is computed
as the mean of `resultvalue` during baseline periods, then propagated
to all observations for that facility via `egen max`.

### Negative DO deficit values
The baseline DO deficit distribution includes negative values (minimum
≈ -98.9). Negative dissolved oxygen saturation deficit means the water
is supersaturated with oxygen, which occurs naturally in fast-moving
or heavily vegetated waterways. These are legitimate observations, not
data errors.

### Singleton observations
`reghdfe` drops singleton observations (groups with only one
observation after absorbing fixed effects). In the main Table 2
regression, 72,605 observations are dropped as singletons. This is
expected behavior and consistent with the original paper.

---

## Extension: Heterogeneity by Baseline Pollution

### Design choices
- **Pollution measure:** Dissolved oxygen saturation deficit
  (`do_perc_plusmgl`) chosen as the primary indicator because it is
  the most physically interpretable measure and has the largest sample
  in the DDD dataset.
- **Grouping variable:** Facility-level mean baseline DO deficit,
  computed over the pre-grant period only.
- **Cutoffs:** Empirical terciles (p33 = 7.30, p67 = 20.39) chosen
  to ensure balanced group sizes. Results are robust to alternative
  cutoffs (quartiles, median split).
- **Specification:** Identical to Table 2 main regression, estimated
  separately by group and via interaction terms.

### Key result
The interaction term `highXgrants` = -1.415 (p < 0.001) confirms
that the treatment effect in high-pollution facilities is significantly
larger than in low-pollution facilities. The scope for improvement
hypothesis is supported.

### Limitations
- Subgroup regressions lose statistical power due to smaller sample
  sizes and fewer clusters (74–89 per group vs 801 in full sample).
  Individual group coefficients are not statistically significant;
  the interaction specification with the full sample provides more
  reliable inference.
- Analysis is limited to DO deficit. Other pollutants (BOD, fecal
  coliform, TSS) may show different heterogeneity patterns.
- Baseline pollution level may be correlated with facility
  characteristics (size, location, industrial vs municipal) that
  independently predict treatment effectiveness. The heterogeneity
  result should be interpreted as descriptive rather than causal.

## Tools Used

- Stata 17: main replication and heterogeneity extension
- Python 3 (econml, scikit-learn, matplotlib): causal forest extension
- Claude (Anthropic): code organization, debugging assistance,
  and documentation drafting
