# Run the original standalone Part 1 Rmd, then expose outputs to later analyses.
source("scripts/common.R")
source("part_i_replication/export_results.R")
analysis <- new.env(parent = globalenv())
rmarkdown::render("part_i_replication/replication.Rmd", output_format = "html_document",
                  knit_root_dir = normalizePath("."), envir = analysis, quiet = TRUE)
export_part1(analysis)
cat("Part 1 complete; shared inputs for Part 2 and sensitivity placebos exported.\n")
