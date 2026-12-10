# Run each stage in a fresh R process, stopping immediately if a stage fails.
# --list prints the plan without fitting; --from=<stage> resumes at that stage.
stages <- c(part1 = "scripts/01_replicate.R", did = "scripts/02_did.R",
            construction = "scripts/03_construction_sensitivity.R",
            placebos = "scripts/04_sensitivity_placebos.R",
            plots = "scripts/update_sensitivity_plots.R",
            bracketing = "scripts/Bracketing Approach.R")
args <- commandArgs(trailingOnly = TRUE)
if ("--list" %in% args) {
  print(data.frame(stage = names(stages), script = unname(stages)), row.names = FALSE)
} else {
  from <- sub("^--from=", "", args[grepl("^--from=", args)])
  if (length(from)) {
    if (length(from) != 1L || !from %in% names(stages)) stop("Unknown --from stage; use --list.")
    stages <- stages[seq.int(match(from, names(stages)), length(stages))]
  }
  if (!file.exists("part1/replication.Rmd")) stop("Run from the repository root.")
  rscript <- file.path(R.home("bin"), "Rscript")
  for (stage in names(stages)) {
    cat("\nRunning", stage, "\n")
    status <- system2(rscript, shQuote(stages[[stage]]))
    if (status != 0L) stop("Stage failed: ", stage, " (exit ", status, ")")
  }
}
