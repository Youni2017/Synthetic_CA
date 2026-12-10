# Keep the original Part 2 file unchanged; generate its expected inputs in Part 1.
if (dir.exists(".tools/R")) .libPaths(c(normalizePath(".tools/R"), .libPaths()))
required <- c("data/processed/smoking.csv", "results/tables/yearly_effects.csv",
              "results/tables/placebo_statistics.csv")
if (!all(file.exists(required))) stop("Run Rscript scripts/01_replicate.R first.")
rmarkdown::render("part2DiD/did_analysis.Rmd", output_format = "html_document",
                  knit_root_dir = normalizePath("."), envir = new.env(parent = globalenv()), quiet = TRUE)
