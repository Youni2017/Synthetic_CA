# Review of the Proposition 99 Replication (Part 1)

## Verdict

Your replication is accurate. It follows ADH's specification, every published number in it is copied correctly from the paper, the reported figures agree with each other, and the differences from the paper are disclosed honestly. I found no errors that change any result. There are a few gaps and wording points worth fixing before you submit it (below).

One limit up front: I couldn't re-run your pipeline. The review workspace has no R, and downloading `smoking.dta` was blocked. What I did instead was read the code line by line against ADH Sections 3.2–3.4 and Tables 1–2, check the published values in your code against the paper's text, redo the arithmetic in your report, and compare your figures with the paper's Figures 3–8.

## What checks out

- **Data and specification:** the sample (1970–2000), the 19 pre-treatment years, the 12 excluded states/DC, and the 38 donors all match. So do the seven predictors, including the 1984–88 beer window from the Table 1 note, and choosing V to minimize 1970–88 sales MSPE.
- **Placebos:** each placebo state is moved out of the donor pool and California is moved in, so every run has 38 donors, as ADH Section 3.4 describes. Your MSPE definitions, ratio, and the ≤20x/5x/2x cutoffs all match the paper.
- **Published values in `common.R`:** Table 1 (all three columns), the Table 2 weights (they sum to 1.000) and the placebo counts 38/34/29/19 are all correct. The other published numbers you cite are also correct: "almost 20 packs," "about 25%," "about 26 packs by 2000" (from the abstract), MSPE "about 3," median "about 6," New Hampshire 3437, "about 130," and 1/39.
- **Internal consistency:** 60.35 − 79.21 = −18.86. 18.86/79.21 = 23.8%. √3.158 = 1.777. 392.93/3.158 = 124.42. The five weights in Table 2 sum to 1.000. 1 + 39×5 + 39 + 2 = 237 verification checks, as reported. The year indices 20:31 in the published-weights benchmark do correspond to 1989–2000.
- **Figures:** your gap paths, the size of the 2000 gap, the 1970 starting gap of about +6, and California being the most extreme line under the 5x and 2x cutoffs all look like ADH Figures 3–7.

## Worth fixing or adding

1. **California's own age share doesn't match the paper.** Your data gives 17.35 for California; ADH print 17.40. That's in California's actual data, not the synthetic fit, so it points to a slightly different data version, and an exact reproduction isn't possible. Your Table 1 leaves out the published California column, so readers can't see this. Add that column and a sentence; the other six California values match exactly.

2. **The ~25% gap probably isn't an estimation problem.** Your published-weights benchmark (gap −18.97, synthetic mean about 79.3) also gives about 23.9%. That suggests ADH rounded loosely or defined the percentage differently. Consider also reporting the average of the yearly percentage reductions. It weights the later, larger gaps more and may come out nearer 25%.

3. **The comparison among well-fitted states has no numbers.** The proposal asks you to compare California with states that fit comparably well. Your report shows only plots. ADH say that among the 19 states under the 2x cutoff, California's effect is "by far the lowest," giving 5% (1/20). `01_replicate.R` already computes `negative_mean_gap_rank_p` for each cutoff in `placebo_filters.csv`, but the report never shows it. Add it to Table 3; with your 18 placebos it would be 1/19 ≈ 0.053 if California is lowest.

4. **Two easy comparisons are missing.** ADH give about 24 packs by 1997, which you can read from `yearly_effects.csv`. Their largest placebo ratio is roughly 88 (read off their Figure 8), against your 78.61.

5. **The 20x count is off by two (32 vs 34).** The report says this comes from "numerical differences," which is fair. It would be more convincing to name the two or three states that sit near each cutoff.

6. **Code robustness (results unaffected):**
   - The checkpoint signature includes `make_inputs` but not the code of `fit_one`. If you edit the fitting code, old cached fits can be reused without warning.
   - The report says all predictor inputs within the windows are observed, but no code asserts it. Synth's `dataprep` averages with `na.rm=TRUE`, so `!anyNA(dp$X0)` wouldn't catch a missing year. A `stopifnot` on the 1980–88 (and 1984–88 beer) cells would.
   - Warnings from `dataprep` aren't captured in `optimizer_warnings.csv`.

7. **Wording nits:**
   - "upper-tail placebo rank 0.02564" is really a rank-based p-value.
   - ADH give New Hampshire's MSPE as exactly 3437, not "about."
   - ADH's Table 1 calls the income variable "Ln(GDP per capita)" while their appendix says personal income; your "log income" label is fine but worth a footnote.
   - Your Figure 8 uses bins of 10, which hides the spread of placebo ratios that ADH's finer histogram shows.

## Possible next step

With `smoking.dta` (and the `results/tables` CSVs, if available), California and the placebos could be independently re-estimated in Python to check items 1–5 directly.
