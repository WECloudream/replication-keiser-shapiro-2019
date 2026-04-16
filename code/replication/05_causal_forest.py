# ============================================================
# 05_causal_forest.py - Causal Forest Extension
# Keiser & Shapiro (2019) - Clean Water Act Replication
# ============================================================
# Uses EconML's Causal Forest to estimate heterogeneous
# treatment effects (CATE) of CWA grants on water quality.
#
# Research question: How does the treatment effect vary
# continuously with baseline pollution level?
#
# Complements 04_heterogeneity.do:
#   - Stata: discrete tercile grouping, parametric interaction test
#   - Python: nonparametric continuous CATE estimation
#
# Key output: CATE vs facility_baseline scatter plot, showing
# whether the scope-for-improvement pattern holds continuously
# ============================================================

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from econml.dml import CausalForestDML
from sklearn.ensemble import RandomForestRegressor
from sklearn.preprocessing import StandardScaler
import warnings
warnings.filterwarnings("ignore")

# ============================================================
# 1. Load data
# ============================================================
import os

# Adjust path as needed
BASE = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
DATA_PATH = os.path.join(BASE, "data", "processed",
                         "ddd_do_perc_for_cf.csv")
OUTPUT_PATH = os.path.join(BASE, "output", "results", "figures")

df = pd.read_csv(DATA_PATH)
print(f"Loaded {len(df):,} observations, {df.shape[1]} variables")
print(df.describe())

# ============================================================
# 2. Prepare data
# ============================================================
# Drop rows with missing values in key variables
key_vars = ["resultvalue", "downstreamXcumulgrants",
            "tmean", "prcp", "facility_baseline"]
df = df.dropna(subset=key_vars)
print(f"After dropping missing: {len(df):,} observations")

# Outcome: dissolved oxygen saturation deficit
Y = df["resultvalue"].values

# Treatment: cumulative CWA grants (continuous)
T = df["downstreamXcumulgrants"].values

# Controls: weather + baseline pollution
X_controls = df[["tmean", "prcp"]].values

# Heterogeneity variable: facility-level baseline pollution
# This is the variable we want to show CATE varies with
X_het = df[["facility_baseline"]].values

# Combined feature matrix for the forest
X = np.hstack([X_controls, X_het])

# Standardize features
scaler = StandardScaler()
X_scaled = scaler.fit_transform(X)

# ============================================================
# 3. Estimate Causal Forest
# ============================================================
print("\nFitting Causal Forest DML...")

# CausalForestDML uses double machine learning:
# Step 1: Partial out controls from Y and T using Random Forest
# Step 2: Fit causal forest on residuals to estimate CATE
cf = CausalForestDML(
    model_y=RandomForestRegressor(n_estimators=100,
                                  min_samples_leaf=10,
                                  random_state=42),
    model_t=RandomForestRegressor(n_estimators=100,
                                  min_samples_leaf=10,
                                  random_state=42),
    n_estimators=500,
    min_samples_leaf=20,
    max_depth=5,
    random_state=42,
    n_jobs=-1
)

cf.fit(Y, T, X=X_scaled)
print("Done.")

# ============================================================
# 4. Estimate CATE across range of baseline pollution values
# ============================================================
# Create a grid of baseline pollution values for prediction
baseline_grid = np.linspace(
    np.percentile(df["facility_baseline"], 5),
    np.percentile(df["facility_baseline"], 95),
    100
)

# Hold controls at their mean values
tmean_mean = df["tmean"].mean()
prcp_mean  = df["prcp"].mean()

# Build prediction matrix
X_pred = np.column_stack([
    np.full(100, tmean_mean),
    np.full(100, prcp_mean),
    baseline_grid
])
X_pred_scaled = scaler.transform(X_pred)

# Predict CATE and confidence intervals
cate_pred     = cf.effect(X_pred_scaled)
cate_interval = cf.effect_interval(X_pred_scaled, alpha=0.05)
cate_lo       = cate_interval[0]
cate_hi       = cate_interval[1]

# ============================================================
# 5. Plot CATE vs baseline pollution level
# ============================================================
fig, ax = plt.subplots(figsize=(10, 6))

# CATE line
ax.plot(baseline_grid, cate_pred,
        color="#1a3a5c", linewidth=2.5,
        label="Estimated CATE")

# 95% confidence band
ax.fill_between(baseline_grid, cate_lo, cate_hi,
                alpha=0.2, color="#1a3a5c",
                label="95% Confidence Interval")

# Reference line at zero
ax.axhline(0, color="black", linewidth=0.8, linestyle="--")

# Mark tercile cutoffs from Stata analysis
ax.axvline(7.30,  color="#c0392b", linewidth=1.2,
           linestyle=":", alpha=0.8)
ax.axvline(20.39, color="#c0392b", linewidth=1.2,
           linestyle=":", alpha=0.8)

# Tercile labels
ax.text(3.5,  ax.get_ylim()[0] * 0.85, "Low",
        color="#c0392b", fontsize=10, ha="center")
ax.text(13.5, ax.get_ylim()[0] * 0.85, "Medium",
        color="#c0392b", fontsize=10, ha="center")
ax.text(30.0, ax.get_ylim()[0] * 0.85, "High",
        color="#c0392b", fontsize=10, ha="center")

# Labels
ax.set_xlabel("Facility Baseline DO Deficit (pre-grant mean)",
              fontsize=12)
ax.set_ylabel("Conditional Average Treatment Effect (CATE)\n"
              "Effect of Cumulative Grants on DO Deficit",
              fontsize=12)
ax.set_title("Heterogeneous Treatment Effects of CWA Grants\n"
             "by Baseline Pollution Level (Causal Forest DML)",
             fontsize=13, fontweight="bold")

cutoff_patch = mpatches.Patch(color="#c0392b", alpha=0.8,
                               label="Tercile cutoffs (p33, p67)")
ax.legend(handles=[
    plt.Line2D([0], [0], color="#1a3a5c", linewidth=2.5,
               label="Estimated CATE"),
    plt.Line2D([0], [0], color="#1a3a5c", linewidth=8,
               alpha=0.2, label="95% CI"),
    cutoff_patch
], fontsize=10)

ax.grid(True, alpha=0.3)
plt.tight_layout()

out_file = os.path.join(OUTPUT_PATH, "f_causal_forest_cate.pdf")
plt.savefig(out_file, dpi=150, bbox_inches="tight")
print(f"\nFigure saved to: {out_file}")
plt.show()

# ============================================================
# 6. Summary statistics
# ============================================================
print("\n--- CATE Summary ---")
print(f"Mean CATE:                    {cate_pred.mean():.4f}")
print(f"CATE at p10 baseline ({baseline_grid[5]:.1f}):  "
      f"{cate_pred[5]:.4f}")
print(f"CATE at p50 baseline ({baseline_grid[50]:.1f}): "
      f"{cate_pred[50]:.4f}")
print(f"CATE at p90 baseline ({baseline_grid[94]:.1f}): "
      f"{cate_pred[94]:.4f}")
print(f"\nShare of CATEs < 0 (beneficial): "
      f"{(cate_pred < 0).mean():.1%}")