# Install into this project, without changing the system R library.
dir.create(".tools/R", recursive = TRUE, showWarnings = FALSE)
.libPaths(c(normalizePath(".tools/R"), .libPaths()))
options(repos = c(CRAN = "https://cloud.r-project.org"))
required <- c("Synth", "haven", "ggplot2", "digest", "rmarkdown", "knitr")
for (pkg in required) {
  if (!requireNamespace(pkg, quietly = TRUE)) install.packages(pkg, lib = ".tools/R")
}
if (as.character(packageVersion("Synth")) != "1.1.10") {
  stop("This replication uses Synth 1.1-10. Install that release from CRAN's archive into .tools/R.")
}
cat("Dependencies available. Run Rscript scripts/01_replicate.R\n")
