# California Proposition 99: replication and robustness analyses

This repository contains the code for **all parts** of the project based on Abadie, Diamond, and Hainmueller (2010), using California and the original 38 comparison states, 1970–2000.

| Analysis | Main source | Run from the repository root | Outputs |
|---|---|---|---|
| Part 1: synthetic control and state placebos | [`part1/replication.Rmd`](part1/replication.Rmd) | `Rscript scripts/01_replicate.R` | Part 1 HTML/PDF figures; shared tables and fitted objects |
| Part 2: DiD, trend/window checks, SCM comparison | [`part2DiD/did_analysis.Rmd`](part2DiD/did_analysis.Rmd) | `Rscript scripts/02_did.R` | `part2DiD/figures/`, `part2DiD/tables/`, HTML |
| Construction sensitivity | [`scripts/03_construction_sensitivity.R`](scripts/03_construction_sensitivity.R) | `Rscript scripts/03_construction_sensitivity.R` | `results/construction_sensitivity/` |
| Specification-specific state placebos | [`scripts/04_sensitivity_placebos.R`](scripts/04_sensitivity_placebos.R) | `Rscript scripts/04_sensitivity_placebos.R` | Sensitivity placebo tables and figures in the same results folder |
| Presentation comparison plots | [`scripts/update_sensitivity_plots.R`](scripts/update_sensitivity_plots.R) | `Rscript scripts/update_sensitivity_plots.R` | Updated effect and pre-fit comparison PNGs |
| Bracketing and grouping-window checks | [`scripts/Bracketing Approach.R`](<scripts/Bracketing Approach.R>) | `Rscript "scripts/Bracketing Approach.R"` | `results/bracketing/`: estimates, ordering checks, membership, paths, PNG/PDF figures |

## Reproduce the project

Install R and Pandoc (or use RStudio's bundled Pandoc), then run:

```sh
Rscript scripts/00_setup.R
Rscript scripts/run_all.R
```

Setup installs missing R packages into the ignored `.tools/R/` directory. Internet access is required for missing packages and data retrieval. The standalone Part 1 Rmd downloads its verified input on each run; the extension helpers reuse the verified `.cache/` copy. Original results used R 4.5.2 and Synth 1.1-10; local numerical optimization and software versions can affect weights and placebo counts. The full specification-specific placebo stage fits hundreds of models and can take considerable time. Stages stop on failure and run in separate R processes.

To inspect the execution order or resume after a completed stage:

```sh
Rscript scripts/run_all.R --list
Rscript scripts/run_all.R --from=construction
```

Resuming does not regenerate earlier inputs: run Part 1 before DiD or sensitivity placebos, and construction before the presentation plot update. Run all stages afresh after changing the data or specification. No stored estimates are silently substituted for newly fitted results.

## Shared inputs without duplicate estimators

[`scripts/common.R`](scripts/common.R) downloads the authors' `smoking.dta` into ignored `.cache/`, checks its SHA-256, and reads the settings/input functions directly from the Part 1 Rmd. It produces the ignored `data/processed/smoking.csv` expected by the original Part 2 notebook.

[`scripts/01_replicate.R`](scripts/01_replicate.R) executes Part 1's actual Rmd, then [`scripts/export_part1.R`](scripts/export_part1.R) exports its in-memory results to `results/tables/` and `results/replication.rds`. Part 2 and the sensitivity placebo script consume those outputs. The Part 2 Rmd remains unchanged. The Part 1 Rmd can still be knitted independently, but use the wrapper to create inputs for later parts.

Bracketing now uses the same verified panel instead of requiring a separate `tidysynth` dataset. Group construction uses 1970–1980 (and the documented sensitivity windows), with 1981–1988 pre-treatment and 1989–2000 post-treatment. Approximate intervals treat California's change as fixed; they are not formal bracketing inference, and the primary observed ordering check fails.

## Interpreting the stored results

Part 1's refined estimate is −18.86 packs/person/year (23.81%). The construction script independently fits an unrefined baseline of −18.83. The presentation plot script labels −18.86 as the **replication baseline** without altering the underlying construction CSV. The specification-specific placebo script uses an additional refinement, so its estimates and retained-placebo counts can differ from the construction script and the original Part 1 placebo fits. These are distinct computational runs, not interchangeable rounded results.

Existing construction and DiD tables/figures are retained as the collaborators' reported outputs; rerunning their stages updates them. Generated data, package libraries, and fitted-object caches are ignored rather than added to Git. Project reading materials and the tracked report sources are retained. Uncommitted local report edits are not part of this repository maintenance change.

Reference: Abadie, Diamond, and Hainmueller (2010), *JASA*, 105(490), 493–505. <https://doi.org/10.1198/jasa.2009.ap08746>.
