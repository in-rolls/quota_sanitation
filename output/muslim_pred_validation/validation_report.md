# Muslim Share Classification Validation Report

## Executive Summary

This report validates the name-based Muslim classification (`muslim_pred`) used in the paper to identify heterogeneous effects of female reservation on toilet allocation by Muslim share of the Gram Panchayat (GP).

**Key Findings:**

1. **Thin Tails**: Only 4.5% of GPs have Muslim share ≥50%, and 2.8% have Muslim share ≥60%. The heterogeneity analysis relies heavily on a small number of high-Muslim-share GPs.

2. **Robust to Misclassification**: Under simulated 3% misclassification error (consistent with the 97% accuracy claim), the heterogeneous effect coefficient remains stable and statistically significant in 100% of simulations.

3. **Calibration Concerns**: While overall correlation with Census is excellent (r=0.98), calibration deteriorates at higher Muslim share levels. High-Muslim-share tehsils show systematic underprediction (mean error: -5 percentage points) and lower correlation (r=0.95 vs r=0.63 for low Muslim share).

---

## 1. Data Density Analysis

### GP Distribution by Muslim Share

| Muslim Share Bin | N GPs | % of GPs | N Households | % of Households |
|------------------|-------|----------|--------------|-----------------|
| 0-20%            | 7,408 | 80.71%   | 2,030,686    | 82.21%          |
| 20-40%           | 1,120 | 12.20%   | 303,770      | 12.30%          |
| 40-60%           | 396   | 4.31%    | 86,126       | 3.49%           |
| 60-80%           | 200   | 2.18%    | 39,129       | 1.58%           |
| 80-100%          | 55    | 0.60%    | 10,480       | 0.42%           |

### Tail Statistics

| Threshold | N GPs | % of Total |
|-----------|-------|------------|
| ≥50%      | 411   | 4.48%      |
| ≥60%      | 255   | 2.78%      |
| ≥70%      | 130   | 1.42%      |
| ≥80%      | 55    | 0.60%      |

### Implications

The heterogeneous effects (effects varying by Muslim share) are primarily identified using only ~255-411 GPs in the high tail. With a 3% error rate, measurement error in Muslim share could be substantial for these GPs:

- ~3% error × 500 HH/GP = ~15 misclassified households per GP
- This creates noise in the tail where effects are identified

![GP Muslim Share Distribution](gp_muslim_share_distribution.png)

---

## 2. Sensitivity Analysis: Robustness to Misclassification

### Methodology

1. Randomly flip 3% of household-level `muslim_pred` values (consistent with 97% accuracy)
2. Recalculate GP-level `muslim_share`
3. Re-run heterogeneity regression (reduced-form approximation)
4. Repeat 100 times and examine coefficient distribution

### Results

| Metric | Value |
|--------|-------|
| Original Coefficient | 0.1028 |
| Original SE | 0.0046 |
| Simulation Mean | 0.1090 |
| Simulation SD | 0.0046 |
| Simulation 5th Percentile | 0.1029 |
| Simulation 95th Percentile | 0.1170 |
| % Same Sign | 100% |
| % Statistically Significant | 100% |

### Interpretation

The heterogeneous effect coefficient is **highly robust** to simulated misclassification:
- All 100 simulations produce positive coefficients (same sign as original)
- All simulations reject the null at p<0.05
- Simulated coefficients are slightly higher on average (+0.6pp), suggesting measurement error may attenuate the true effect

**Important caveat**: This simulation assumes random misclassification. If errors are systematic (e.g., certain names more likely to be misclassified), results could differ.

![Sensitivity Analysis](sensitivity_summary.png)

---

## 3. Calibration Check by Muslim Share Level

### Methodology

Replicate the tehsil-level calibration analysis from Figure C2, but split by Census Muslim share terciles to test whether the classifier is equally accurate at all Muslim share levels.

### Results

| Tercile | Correlation | N Tehsils | Mean Census | Mean Predicted | Prediction Error |
|---------|-------------|-----------|-------------|----------------|------------------|
| Low (0-33%) | 0.632 | 104 | 4.8% | 4.4% | -0.4pp |
| Medium (33-67%) | 0.704 | 104 | 11.1% | 9.8% | -1.4pp |
| High (67-100%) | 0.954 | 104 | 28.9% | 23.9% | -5.0pp |
| **Overall** | **0.978** | 312 | 15.0% | 12.7% | -2.3pp |

### Calibration Error by Tercile

| Tercile | Mean Absolute Error | Mean Signed Error | RMSE |
|---------|---------------------|-------------------|------|
| Low (0-33%) | 1.5pp | -0.4pp | 1.8pp |
| Medium (33-67%) | 1.9pp | -1.4pp | 2.3pp |
| High (67-100%) | 5.0pp | -5.0pp | 6.0pp |

### Interpretation

1. **Systematic underprediction at high Muslim share**: The classifier consistently underpredicts Muslim share in high-Muslim areas by ~5 percentage points.

2. **Lower correlation in low-Muslim areas**: While the overall correlation (0.98) is excellent, it's driven by the high tercile. Correlation in low-Muslim areas is only 0.63.

3. **Adjustment formula implications**: The paper uses an adjustment formula based on sensitivity (0.9739) and specificity (0.9691). The systematic underprediction at high Muslim share levels suggests this adjustment may not fully correct for level-dependent accuracy.

![Calibration by Level](calibration_by_level.png)
![Calibration Errors](calibration_errors.png)

---

## 4. Conclusions

### What the Validation Shows

1. **The main heterogeneous effect appears robust to classification error.** Under simulated random misclassification, the effect remains statistically significant with consistent magnitude.

2. **However, the classification shows level-dependent accuracy.** High-Muslim-share areas have systematic underprediction, meaning the measured Muslim share in these areas underestimates the true Muslim share.

3. **The thin tail raises concerns about generalizability.** Only ~250-400 GPs have Muslim share ≥50-60%, so the heterogeneous effect is identified from a small and potentially non-representative subset.

### Implications for the Paper's Claims

- The **existence** of heterogeneous effects by Muslim share appears robust
- The **magnitude** may be affected by measurement error at high Muslim share levels
- The **threshold** (50% Muslim share used in Figure C4) may not be accurately measured for GPs near this boundary

### Recommendations

1. Report sensitivity of key results to different Muslim share thresholds (40%, 45%, 55%, 60%)
2. Consider using continuous heterogeneity specifications that don't rely on arbitrary thresholds
3. Acknowledge the thin tail limitation when interpreting heterogeneous effects

---

## Technical Notes

- Household data: 26.9 million observations
- GP panel data: 5.1 million GP-period observations
- Regression sample (bandwidth=0.1): 9,179 unique GPs
- Simulations: 100 iterations with 3% random misclassification
- Python packages: pandas, numpy, pyreadstat, statsmodels, matplotlib, seaborn
