* ============================================================
* pipeline.do - Full Replication Pipeline
* Keiser & Shapiro (2019) - Clean Water Act Replication
* ============================================================
* How to run: open code/replication/pipeline.do via File -> Do in Stata,
* or right-click -> Execute. Running command-line do from another working
* directory can break path resolution because c(pwd) is used below.
* ============================================================
clear all
global root = subinstr("`c(pwd)'", "\code\replication", "", .)

* Step 0: Environment setup
do "${root}/code/replication/00_header.do"

* Step 1: Map data export
do "${root}/code/replication/01_maps.do"

* Step 2: Figures (pollution trends, event studies, housing)
do "${root}/code/replication/02_figures.do"

* Step 3: Tables (main results, cost-benefit)
do "${root}/code/replication/03_tables.do"

* Step 4: Heterogeneity extension (Stata)
do "${root}/code/replication/04_heterogeneity.do"

* Step 4b: Export data for causal forest
do "${root}/code/replication/04b_export_for_cf.do"

* Step 5: Causal forest (Python)
* Run manually after pipeline completes:
* python code/replication/05_causal_forest.py
di ""
di "============================================================"
di "Stata pipeline complete."
di "To run causal forest extension, execute:"
di "  python code/replication/05_causal_forest.py"
di "============================================================"
