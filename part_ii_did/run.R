# Keep the original Part 2 file unchanged; generate its expected inputs in Part 1.
if (dir.exists(".tools/R")) .libPaths(c(normalizePath(".tools/R"), .libPaths()))
required <- c("data/processed/smoking.csv", "part_i_replication/results/tables/yearly_effects.csv",
              "part_i_replication/results/tables/placebo_statistics.csv")
if (!all(file.exists(required))) stop("Run Rscript part_i_replication/run.R first.")
rmarkdown::render("part_ii_did/did_analysis.Rmd", output_format = "html_document",
                  knit_root_dir = normalizePath("."), envir = new.env(parent = globalenv()), quiet = TRUE)
