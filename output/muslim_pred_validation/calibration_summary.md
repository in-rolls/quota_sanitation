# Extended Calibration Analysis for Figure C2

## Summary

This analysis extends the paper's Figure C2 calibration check with:
1. Level-dependent calibration by Muslim share tercile
2. Household size adjustment (Muslims have ~17% larger HH on average)
3. Correct adjustment formula (using specificity, not sensitivity)

## Key Findings

### 1. Overall Calibration (Paper's Result)
- Correlation: r = 0.978
- Mean Error: -2.3 percentage points
- RMSE: 3.8 percentage points

### 2. Level-Dependent Calibration

The classifier performs differently across Muslim share levels:

| Tercile | Census Range | Correlation | Mean Error |
|---------|--------------|-------------|------------|
| T1 (Low) | 0.6-7.2% | 0.63 | -0.4pp |
| T2 (Med) | 7.3-16.4% | 0.70 | -1.4pp |
| T3 (High) | 16.4-59.2% | 0.95 | -5.0pp |

**Key issue:** In high-Muslim areas (T3), the model systematically **underpredicts**
by 5.0 percentage points.

### 3. Household Size Adjustment

Census measures **population** share, but SBM measures **household** share.
Muslim households are ~17% larger on average (NFHS-4 estimates for UP).

After adjusting census population share to expected household share:

| Tercile | Mean Error (vs Pop) | Mean Error (vs HH) | Improvement |
|---------|--------------------|--------------------|-------------|
| T1 (Low) | -0.4pp | +0.2pp | +0.2pp |
| T2 (Med) | -1.4pp | +0.1pp | +1.3pp |
| T3 (High) | -5.0pp | -2.0pp | +3.0pp |

**Explanation:** Much of the apparent "underprediction" in high-Muslim areas is
actually a **unit mismatch**: comparing HH share predictions to population share benchmarks.

### 4. Formula Adjustment Issue

The paper uses: `(pred + 0.9739 - 1) / 0.943` (uses sensitivity)
Correct formula: `(pred + 0.9691 - 1) / 0.943` (uses specificity)

However, the difference is small (~0.5pp) and both formulas work similarly.
The main issue is the population vs household mismatch, not the formula.

## Technical Details

### Adjustment Formula Derivation

For binary classification with:
- Sensitivity (TPR) = 0.9739
- Specificity (TNR) = 0.9691

The observed positive rate (p_obs) relates to true rate (p_true) by:
```
p_obs = p_true × sensitivity + (1 - p_true) × (1 - specificity)
p_obs = p_true × sens + (1 - p_true) × FPR
```

Solving for p_true:
```
p_true = (p_obs - FPR) / (sens + spec - 1)
p_true = (p_obs + spec - 1) / (sens + spec - 1)
```

### Household Size Adjustment

If Muslim HH size = 5.5 and Hindu HH size = 4.7:
- Ratio r = 1.17

Population share π converts to expected HH share h:
```
h = π / (π + r(1-π))
```

Example: 30% Muslim population → 26.8% expected Muslim HH

## Files Generated

- `figure_c2_extended.png`: 4-panel visualization
- `calibration_extended.csv`: Full comparison table
- `calibration_summary.md`: This file
