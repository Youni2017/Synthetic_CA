# California Proposition 99 — Part 1 Replication

Start with **[replication.Rmd](replication.Rmd)**. This single file explains every step and contains all estimation code, Tables 1–2, Figures 2–8, interpretation, and verification checks for the Abadie, Diamond and Hainmueller (2010) replication.

1. Install dependencies in R: `install.packages(c("Synth", "haven", "ggplot2", "rmarkdown", "knitr", "digest"))`.
2. Open `replication.Rmd` in RStudio and click **Knit**, or run `Rscript -e 'rmarkdown::render("replication.Rmd")'` from this directory.
3. Allow time to refit California and all 38 placebos. The original environment used R 4.5.2 and Synth 1.1-10; version differences may affect numerical optimization.

The Rmd downloads the authors’ original data to a temporary file and verifies its SHA-256 checksum. An internet connection is required. No external analysis scripts, data folders, saved fits, or generated figures are needed. Output is a self-contained HTML report.

Project proposals and reading materials remain in the repository. Part 2 / DiD is separate and is not changed by this Part 1 cleanup.

Reference: Abadie, Diamond & Hainmueller (2010), *JASA*, 105(490), 493–505. <https://doi.org/10.1198/jasa.2009.ap08746>.
