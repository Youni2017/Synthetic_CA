# Independent Check of the Proposition 99 Replication (Part 1)

*Prepared November 10, 2026. Covers the baseline synthetic control model and the in-space placebo analysis in `report/replication.Rmd`.*

## Bottom line

The replication is accurate, and its conclusions hold up when the model is re-estimated with separate code.

- **Every California result in your report was recomputed from your saved outputs and matches.** I re-derived the gaps, MSPEs, ratio, rank and benchmark from the CSV files; all agree to within rounding.
- **An independent re-estimate in Python agrees with your R estimate.** It finds the same five donors and the same conclusion: California ranks 1 of 39 and its gap is the most negative among well-fitted states.
- **The Python fit lands slightly closer to the paper.** It finds a slightly better pre-treatment fit for California (MSPE 3.077 vs your 3.158). Its donor weights match ADH's Table 2 to within 0.005, and its MSPE ratio is 129.0, against ADH's "about 130."
  - **What this means:** your R run settled in a nearby local optimum. That explains most of the small differences from the published numbers. It is not an error in your specification or code.
- **Most of the placebo differences come from the optimizer, too.** The better search reproduces ADH's New Hampshire MSPE (3436.6 vs their 3437) and their count at the 5x cutoff (29). One gap remains: at the 20x cutoff both your R run and my Python run keep 32 placebos, against ADH's 34.

## What was checked

| Check | Result |
|---|---|
| `smoking.dta` SHA-256 matches `data/raw/SHA256SUMS` | ✅ `3a9b6ead…68b5` |
| Scripts and `.Rmd` in the project folder are identical to the reviewed versions | ✅ |
| Synth version actually used (`sessionInfo.txt`) | ✅ Synth 1.1-10, R 4.5.2 |
| Predictor windows fully observed (no silent `na.rm`) | ✅ No missing values in 1980–88 (income, age, price) or 1984–88 (beer). Missing cells are only outside the windows: income 1970–71 and 1998–2000; beer before 1984 and 1998–2000; age 1991–2000 |
| Pre/post MSPE and ratios recomputed from `all_state_paths.csv` for all 39 states | ✅ max difference < 1e-11 |
| California synthetic path recomputed from `donor_weights.csv` × data | ✅ |
| Published-weights benchmark recomputed from the raw data | ✅ −18.97 average, −25.73 in 2000, pre-MSPE 3.089, ratio 128.38 |
| Placebo counts and within-cutoff ranks recomputed | ✅ match `placebo_filters.csv` |
| Independent re-estimate of all 39 assignments | See below |

### How the independent re-estimate works

The script is `synth_independent_check.py`, included with this file.

- **Same specification as your R code.** It uses the same seven predictors and windows, the same 1970–88 fitting period, and the same donor pools (California is a donor in every placebo run). It scales the predictors the way Synth does, dividing each by its standard deviation across all 39 states.
- **Inner problem (donor weights W for a given V):** solved exactly as a nonnegative least-squares problem, with a penalty row that forces the weights to sum to 1. This replaces Synth's approximate `ipop` solver.
- **Outer problem (predictor weights V):** Nelder–Mead from 32 starting points per state: equal weights, your R V for that state, and 30 random draws. It keeps the lowest pre-treatment MSPE.
- **No post-treatment data enter the fit.**

## California: R replication vs Python check vs ADH

| Quantity | Your R replication | Python check | ADH (2010) |
|---|---:|---:|---|
| Pre-treatment MSPE | 3.158 | **3.077** | about 3 |
| Average gap, 1989–2000 (packs) | −18.86 | −18.98 | almost −20 |
| Gap in 1997 | −23.88 | −23.89 | 24 (text, p. 501) |
| Gap in 2000 | −25.60 | −25.73 | about −26 |
| Post/pre MSPE ratio | 124.42 | **129.04** | about 130 |
| Ratio rank | 1 of 39 | 1 of 39 | 1 of 39 |
| Reduction, ratio of sums (%) | 23.8 | 23.9 | approximately 25 |
| Reduction, mean of yearly % | 24.4 | 24.6 | — |
| Negative gap in every post year | 12 of 12 | 12 of 12 | — |

### Donor weights

| Donor | Your R weight | Python weight | ADH Table 2 |
|---|---:|---:|---:|
| Utah | 0.342 | 0.335 | 0.334 |
| Nevada | 0.239 | 0.236 | 0.234 |
| Montana | 0.212 | 0.202 | 0.199 |
| Colorado | 0.145 | 0.160 | 0.164 |
| Connecticut | 0.062 | 0.068 | 0.069 |
| All others | < 0.001 | < 0.0001 | 0 |

### Predictor balance (synthetic California)

| Predictor | California (data) | Your R synthetic | Python synthetic | ADH synthetic |
|---|---:|---:|---:|---:|
| Log income per capita | 10.08 | 9.85 | 9.86 | 9.86 |
| Population aged 15–24 (%) | **17.35** | 17.36 | 17.35 | 17.40 |
| Retail price (cents) | 89.42 | 89.41 | 89.42 | 89.41 |
| Beer per capita (gallons) | 24.28 | 24.24 | 24.22 | 24.20 |
| Cigarette sales 1988 | 90.10 | 91.39 | 91.65 | 91.62 |
| Cigarette sales 1980 | 120.20 | 120.22 | 120.47 | 120.43 |
| Cigarette sales 1975 | 127.10 | 127.01 | 127.10 | 126.99 |

**Is the R result an error?** No. Fed your R V for California, the Python inner solver gives the same W (largest difference 0.0003) and the same pre-MSPE (3.157). The two programs differ only in how far the outer search for V got. Your R run reached a slightly worse local optimum than the one ADH apparently found.

**Why the age share can't match.** In the distributed file, California's age share falls by exactly 0.4 percentage points every year from 1980 to 1988 (18.95 → 15.75). That pattern looks interpolated, and its mean is 17.35. ADH's printed 17.40 for California cannot come from this file. That is a data-version difference, not a fitting problem.

## Placebo analysis

### Counts at each cutoff

| Cutoff | Your R replication | Python check | ADH |
|---|---:|---:|---:|
| All | 38 | 38 | 38 |
| ≤ 20× California's pre-MSPE | 32 | 32 | 34 |
| ≤ 5× | 28 | **29** | 29 |
| ≤ 2× | 18 | 18 | 19 |

### States near the cutoffs (pre-MSPE relative to California's)

| State | R pre-MSPE (× CA) | Python pre-MSPE (× CA) | Note |
|---|---:|---:|---|
| Colorado | 16.99 (5.38×) | 11.58 (3.76×) | **R fit used the 5-figure fallback solver.** A better optimum puts Colorado inside 5×, giving ADH's count of 29 |
| North Carolina | 81.39 (25.8×) | 81.39 (26.5×) | Same in both programs; stays outside 20× |
| Rhode Island | 82.08 (26.0×) | 62.93 (20.5×) | Just outside 20× in Python |
| Wyoming | 92.61 (29.3×) | 82.51 (26.8×) | Outside 20× in both |
| Nebraska | 5.51 (1.75×) | 6.37 (2.07×) | Inner weights not unique (see below) |
| Oklahoma | 7.81 (2.47×) | 4.65 (1.51×) | Better optimum moves it inside 2× |
| South Dakota | 7.22 (2.29×) | 7.41 (2.41×) | Inner weights not unique |
| West Virginia | 7.57 (2.40×) | 8.07 (2.62×) | Inner weights not unique |

**The 20x gap is unresolved.** ADH drop four states at 20×. Both programs drop six: Kentucky, Utah, New Hampshire, North Carolina, Rhode Island and Wyoming. For ADH's count of 34, two of North Carolina, Rhode Island and Wyoming would have to fit within 20× of California. North Carolina's fit is identical in both programs, which suggests a data-version difference (like the age share) rather than an optimizer problem. The available inputs can't settle this.

### Other placebo comparisons

| Quantity | Your R replication | Python check | ADH |
|---|---:|---:|---|
| Median placebo pre-MSPE | 7.40 | 6.89 | about 6 |
| New Hampshire pre-MSPE (worst fit) | 3485.5 | **3436.6** | 3437 |
| Largest placebo ratio | 78.6 (Georgia) | 93.0 (Georgia) | roughly 88 (read from Figure 8) |
| California ratio rank | 1/39 | 1/39 | 1/39 |

### California's gap among well-fitted states

These are rank-based p-values: the share of states in each set whose result is at least as extreme as California's.

| Set | Your R: ratio p | Your R: most-negative-gap p | Python: ratio p | Python: gap p | ADH |
|---|---:|---:|---:|---:|---|
| All 39 | 1/39 | **2/39** | 1/39 | 2/39 | 1/39 (ratio) |
| ≤ 20× | 1/33 | 1/33 | 1/33 | 1/33 | — |
| ≤ 5× | 1/29 | 1/29 | 1/30 | 1/30 | — |
| ≤ 2× | 1/19 = 0.053 | 1/19 | 1/19 | 1/19 | 1/20 = 0.05 |

Without a fit cutoff, Rhode Island's average gap (−35.9) is more negative than California's. Rhode Island fits poorly, though (about 26× California's pre-MSPE), so this is exactly the case ADH's cutoffs and the ratio statistic are designed to handle. Once any cutoff is applied, California has both the largest ratio and the most negative gap.

### Why some placebo fits depend on the software

For several placebo states, the donor weights are not uniquely determined: Illinois, Iowa, Kansas, Nebraska, South Dakota and West Virginia. At the R-chosen V, the state's predictors can be matched almost exactly by many different donor mixes (the inner loss is about 0). R's `ipop` and an exact solver then pick different mixes with different pre-treatment fits. Iowa is the extreme case: 13.1 with R's weights vs 20.9 with the exact solver, at the same V.

The five states where your R fit beats the Python fit (Illinois, Iowa, Nebraska, South Dakota and West Virginia) all belong to this group. Their positions relative to the 2× cutoff therefore depend on the software. California is not affected: its inner solution is unique.

This ambiguity is a known property of the standard nested synthetic control setup. [Klößner et al. (2018)](https://doi.org/10.1186/s41937-017-0004-9) found that ADH's later (2015) results were not reproduced with other software packages or when the variables were reordered. They traced the failure to non-uniquely defined weights.

## Recommended changes to the report

1. **Say why the R fit differs from the paper.** Add one or two sentences, for example: "An independent re-estimate with a wider search for V finds pre-MSPE 3.077, weights within 0.005 of ADH Table 2, and a ratio of 129.0. This indicates that the remaining differences reflect a local optimum in the outer search, not the specification."
   - *Optional:* rerun with a broader outer search to close the gap. Synth's `genoud = TRUE` option is one way; `rgenoud` is already installed. Several random V starts with `custom.v` is another.
2. **Add the within-cutoff p-values to Table 3.** They are already in `placebo_filters.csv` (`ratio_rank_p`, `negative_mean_gap_rank_p`). In particular, add the 2× result of 1/19 ≈ 0.053, next to ADH's 1/20 = 0.05.
3. **Add the 1997 gap:** −23.88, against ADH's "24 packs per year."
4. **Define the percentage.** Your report uses the ratio of sums (23.8%); the mean of the yearly percentages is 24.4%. Both are below "approximately 25," and so are the published weights (23.9%). The paper's figure is probably rounded.
5. **Add the published California column to Table 1,** and note that the file's age share (17.35) differs from the printed 17.40.
6. **Name the boundary states,** in particular Colorado. It falls just outside 5× only in the run that needed the 5-figure fallback solver.
7. **Mention the non-unique placebo weights** as a limitation for the 2× count (one sentence).
8. **Minor wording fixes** (unchanged from the first review):
   - Call 0.02564 a rank-based p-value, not a "rank."
   - ADH's New Hampshire MSPE is 3437, not "about 3,437."
   - Footnote ADH's "Ln(GDP per capita)" label.
   - Consider finer bins in Figure 8.

## Limits of this check

- R isn't installed in the review environment, so I could not re-run your pipeline. The R side of every comparison comes from your saved CSV outputs.
- The Python search is also local (32 starts per state). It shows that better optima exist; it doesn't prove that it found the best one.
- The remaining 20× difference, and the 17.35 vs 17.40 age share, can't be resolved without ADH's original data.

## Files

- `replication_check_independent.md`: this report.
- `synth_independent_check.py`: the Python re-estimate. To run it: `python3 synth_independent_check.py data/raw/smoking.dta results/tables/predictor_weights.csv <output_dir> 30`. It needs numpy, scipy and pandas, and writes `py_statistics.csv`, `py_paths.csv` and `py_weights.csv`.
