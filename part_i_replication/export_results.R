# Export the in-memory results produced by part_i_replication/replication.Rmd.
# This is an adapter for Part 2 and the construction scripts, not a second estimator.
export_part1 <- function(analysis, output_root = ".") {
  required <- c("d", "settings", "fits", "paths", "stat", "ca", "p_ratio", "verification")
  if (!all(vapply(required, exists, logical(1), envir = analysis, inherits = FALSE)))
    stop("Part 1 did not produce all required analysis objects.")
  get_result <- function(name) get(name, envir = analysis, inherits = FALSE)
  stopifnot(length(get_result("fits")) == 39L, all(get_result("verification")$passed))
  tables <- file.path(output_root, "part_i_replication/results/tables")
  dir.create(tables, recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(output_root, "data/processed"), recursive = TRUE, showWarnings = FALSE)
  write.csv(get_result("d"), file.path(output_root, "data/processed/smoking.csv"), row.names = FALSE)
  outputs <- list(yearly_effects = get_result("ca")$path,
                  placebo_statistics = get_result("stat"),
                  all_state_paths = get_result("paths"),
                  verification = get_result("verification"))
  optional <- c(donor_weights = "weights", predictor_balance = "balance",
                placebo_filters = "filter_table", published_comparison = "comparison",
                all_state_weights = "all_weights", predictor_weights = "all_v")
  for (name in names(optional)) {
    if (exists(optional[[name]], envir = analysis, inherits = FALSE))
      outputs[[name]] <- get_result(optional[[name]])
  }
  for (name in names(outputs)) write.csv(outputs[[name]], file.path(tables, paste0(name, ".csv")), row.names = FALSE)
  saveRDS(list(settings = get_result("settings"), fits = get_result("fits"),
               statistics = get_result("stat"), p_ratio = get_result("p_ratio")),
          file.path(output_root, "part_i_replication/results/replication.rds"))
  writeLines(capture.output(sessionInfo()), file.path(output_root, "part_i_replication/results/sessionInfo.txt"))
  invisible(outputs)
}
