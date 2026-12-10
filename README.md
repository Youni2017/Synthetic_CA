# California Proposition 99: replication and robustness analyses

The `main` branch contains all four analysis parts. Reading materials are grouped in `material/`; each analysis keeps its code and outputs together.

```text
material/                     Course instructions, proposal, and the two reference papers
part_i_replication/           Original synthetic control replication and state placebos
part_ii_did/                  DiD, trend/window checks, and comparison with SCM
part_iii_sensitivity/         Donor/predictor sensitivity and specification-specific placebos
part_iv_bracketing/           Grouped-control DiD and grouping-window sensitivity
scripts/                      Shared setup, data preparation, and the full-project runner
final_report/                 Tracked report sources and report assets
```

## Materials

- [Course requirements](material/finalproject.doc)
- [Project proposal](<material/Observational Studies Project Proposal.docx>)
- [Abadie, Diamond, and Hainmueller (2010)](<material/Synthetic Control Methods for Comparative Case Studies  Estimating the Effect of California s Tobacco Control Program.pdf>)
- [Hasegawa, Webster, and Small (2019)](<material/evaluating-missouris-handgun-purchaser-law-a-bracketing (1).pdf>)

## Run all analyses

From the repository root, with R and Pandoc installed (or RStudio's bundled Pandoc):

```sh
Rscript scripts/00_setup.R
Rscript scripts/run_all.R
```

Setup installs missing packages into ignored `.tools/R/`. Original results used R 4.5.2 and Synth 1.1-10; other versions and local optimization can change numerical results. Part I retrieves and checksum-verifies the authors' input on each run; the shared helpers cache a verified copy in `.cache/`. The full sensitivity-placebo stage fits hundreds of models and can take considerable time.

| Part | Source and command | Outputs |
|---|---|---|
| I: SCM replication | [`replication.Rmd`](part_i_replication/replication.Rmd); `Rscript part_i_replication/run.R` | `part_i_replication/figures/`, HTML, `part_i_replication/results/` |
| II: DiD | [`did_analysis.Rmd`](part_ii_did/did_analysis.Rmd); `Rscript part_ii_did/run.R` | `part_ii_did/figures/`, `tables/`, HTML |
| III: construction sensitivity | `Rscript part_iii_sensitivity/construction_sensitivity.R` | `part_iii_sensitivity/results/` |
| III: specification placebos | `Rscript part_iii_sensitivity/sensitivity_placebos.R` | Same results directory |
| III: presentation plots | `Rscript part_iii_sensitivity/update_plots.R` | Updated effect and pre-fit PNGs |
| IV: bracketing | `Rscript part_iv_bracketing/bracketing.R` | `part_iv_bracketing/results/`: tables and PNG/PDF figures |

Stages run in fresh R processes and stop on failure. Inspect the plan or resume after completed prerequisites:

```sh
Rscript scripts/run_all.R --list
Rscript scripts/run_all.R --from=construction
```

Run Part I before Part II or sensitivity placebos, and construction before the presentation plot update. Run every stage afresh after changing the specification or input. No saved estimates are silently substituted for newly fitted results.

## Shared dependencies

`part_i_replication/run.R` executes the actual Part I Rmd; `export_results.R` exports its in-memory analysis to `part_i_replication/results/tables/` and `results/replication.rds` inside that same part. These are the common SCM benchmark inputs for Part II and the sensitivity placebo script. The Rmd remains independently knittable, but use its runner to create inputs for later analyses.

`scripts/common.R` reads the shared settings and input functions directly from the Part I Rmd and writes ignored `data/processed/smoking.csv`, used by Part II. Part II's statistical code is retained; only directory references have changed. Runtime inputs, dependencies, and fitted-object caches remain ignored by Git.

## Interpreting the runs

- Part I's refined estimate is −18.86 packs/person/year (23.81%).
- The construction script independently fits an unrefined baseline of −18.83. Its presentation plot labels −18.86 as the **replication baseline**, without changing the underlying construction CSV.
- The specification-specific placebo script uses an additional refinement. Its estimates and retained-placebo counts can differ from the construction script and Part I. These are distinct computational runs.
- Bracketing uses the same verified 39-state panel: grouping uses 1970–1980 and alternative grouping windows; estimation uses 1981–1988 before treatment and 1989–2000 afterward. Its approximate intervals hold California's change fixed and are not formal bracketing inference; the primary observed-ordering check fails.

Existing collaborators' result files are retained; rerunning each stage updates its own outputs. Local uncommitted paper revisions are not included in this directory-only reorganization.
