# Run each stage in a fresh R process, stopping immediately if a stage fails.
# --list prints the plan without fitting; --from=<stage> resumes at that stage.
stages <- c(part1 = "part_i_replication/run.R", did = "part_ii_did/run.R",
            construction = "part_iii_sensitivity/construction_sensitivity.R",
            placebos = "part_iii_sensitivity/sensitivity_placebos.R",
            plots = "part_iii_sensitivity/update_plots.R",
            bracketing = "part_iv_bracketing/bracketing.R")
args <- commandArgs(trailingOnly = TRUE)
if ("--list" %in% args) {
  print(data.frame(stage = names(stages), script = unname(stages)), row.names = FALSE)
} else {
  from <- sub("^--from=", "", args[grepl("^--from=", args)])
  if (length(from)) {
    if (length(from) != 1L || !from %in% names(stages)) stop("Unknown --from stage; use --list.")
    stages <- stages[seq.int(match(from, names(stages)), length(stages))]
  }
  if (!file.exists("part_i_replication/replication.Rmd")) stop("Run from the repository root.")
  rscript <- file.path(R.home("bin"), "Rscript")
  for (stage in names(stages)) {
    cat("\nRunning", stage, "\n")
    status <- system2(rscript, shQuote(stages[[stage]]))
    if (status != 0L) stop("Stage failed: ", stage, " (exit ", status, ")")
  }
}
