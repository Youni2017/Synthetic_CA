# Install dependencies locally; no installed packages or libraries are committed.
dir.create(".tools/R", recursive = TRUE, showWarnings = FALSE)
.libPaths(c(normalizePath(".tools/R"), .libPaths()))
required <- c("Synth", "haven", "ggplot2", "knitr", "rmarkdown", "digest", "dplyr", "tidyr")
for (pkg in required) {
  if (!requireNamespace(pkg, quietly = TRUE))
    install.packages(pkg, lib = ".tools/R", repos = "https://cloud.r-project.org")
}
if (as.character(packageVersion("Synth")) != "1.1.10")
  warning("Reported results used Synth 1.1-10; other versions may give different optima.")
if (!rmarkdown::pandoc_available()) warning("Install Pandoc or render the Rmd files in RStudio.")
cat("Dependencies ready. Run Rscript scripts/run_all.R\n")
