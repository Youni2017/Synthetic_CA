# California Proposition 99: replication of ADH (2010)

Part 1 of the local **Observational Studies Project Proposal.docx**: re-estimate the original synthetic control, pre-treatment fit, treatment effects, state placebos, and post/pre MSPE ratios. Later DiD, donor/predictor sensitivity, and bracketing extensions are outside this part.

Start with **[the replication report](report/replication_report.pdf)** or the self-contained **[HTML report](report/replication_report.html)**. The report distinguishes re-estimated results from published reference values and documents numerical discrepancies.

The estimated average reduction is **18.86 packs per person per year (23.81%)** over 1989–2000; the estimated reduction in 2000 is **25.60 packs**. California's post/pre MSPE ratio is **124.42**, the largest of all 39 assignments, with rank p = **1/39 = 0.02564**. These closely reproduce the paper's headline findings. Placebo counts at the 20x/5x/2x cutoffs are 32/28/18, compared with the published 34/29/19. Numerical optimizer statuses and the separate published-weight reconstruction are documented in the report. **All 237 verification checks passed.**

## Run

From this project directory:

```sh
LC_ALL=C Rscript scripts/00_setup.R
LC_ALL=C Rscript scripts/01_replicate.R
LC_ALL=C Rscript scripts/02_build_report.R
```

R 4.5.2 and Synth 1.1-10 were used; exact dependency versions are in `results/sessionInfo.txt`. Dependencies install in `.tools/R`, leaving the system library unchanged. The setup step requires internet only when dependencies are missing. Fitting uses the archived local data and needs no network. Four independent state fits run concurrently by default; set `SCM_CORES=1` to use one CPU process. Successful matching checkpoints are reused. To force a refit, move `results/checkpoints/` aside before rerunning.

Report rendering needs R `rmarkdown` and `knitr`, Pandoc, and XeLaTeX for PDF. The fitting and figure-generation step can run without document-rendering tools.

## Outputs

- `report/replication_report.pdf` and `.html`: results, methods, comparisons, limitations, and all seven reproduced figures (ADH Figures 2–8).
- `report/replication.Rmd`: editable report source with computed numbers.
- `results/figures/`: PNG and vector PDF plots, plus a complete MSPE-ratio ranking plot.
- `results/tables/yearly_effects.csv`: observed and synthetic California sales and annual gaps, 1970–2000.
- `results/tables/donor_weights.csv` and `predictor_balance.csv`: estimated values beside published values.
- `results/tables/placebo_statistics.csv`: pre/post MSPE, RMSPE, ratio, rank, and cutoff eligibility for every state.
- `results/tables/placebo_filters.csv`: retained counts at all, 20x, 5x, and 2x pre-MSPE thresholds.
- `results/tables/all_state_weights.csv`, `predictor_weights.csv`, and `all_state_paths.csv`: full unrounded estimates for all assignments.
- `results/tables/published_comparison.csv`: headline comparisons, with a separately labeled diagnostic based on the paper's rounded weights.
- `results/tables/verification.csv`, `optimizer_warnings.csv`, `results/analysis_settings.R`, and `results/sessionInfo.txt`: validation and computational record.
- `results/replication.rds` and `results/checkpoints/`: fitted objects and reusable checkpoints.
- `data/raw/smoking.dta`, `data/raw/SHA256SUMS`, and `data/README.md`: archived author-distributed input and provenance.

## Specification

California is treated starting in 1989. The original 38 donors and years 1970–2000 are used. Predictors are 1980–1988 means of log income, age share, and price; the 1984–1988 mean of beer consumption; and sales in 1975, 1980, and 1988. Predictor weights minimize 1970–1988 outcome MSPE. The same optimization strategy is applied to all 39 assignments. If the inner solver fails at seven-figure precision, it is retried at Synth's default five-figure precision; each state's actual setting is recorded. Each placebo includes California as an eligible donor, matching ADH Section 3.4. Cutoffs compare **MSPE**, rather than RMSPE; the ratio statistic uses every assignment and counts California in its rank denominator.

No post-treatment data enter weight selection. Verification checks directly recompute outcome errors and confirm that replacing every post-treatment outcome and covariate leaves all fitting matrices unchanged for every assignment. Published rounded donor weights are used only in a separate reconstruction diagnostic.

The original population-weighted national Figure 1 and independently recalculated population-weighted donor predictor averages require population data absent from `smoking.dta`. They are explicitly outside the reproduced outputs; the national average is not replaced by an unlabelled unweighted average.

Reference: Abadie, Diamond, and Hainmueller (2010), *JASA*, 105(490), 493–505. [DOI](https://doi.org/10.1198/jasa.2009.ap08746).
