# Run from the project root: LC_ALL=C Rscript scripts/01_replicate.R
source("scripts/common.R")
set.seed(settings$seed)
if (as.character(packageVersion("Synth")) != "1.1.10") {
  stop("Use Synth 1.1-10, the release recorded for this replication.")
}
for (p in c("data/processed", "results/figures", "results/tables", "results/checkpoints")) {
  dir.create(p, recursive = TRUE, showWarnings = FALSE)
}
d <- read_panel()
ids <- sort(unique(d$state))
stopifnot(nrow(d) == 1209L, length(ids) == 39L,
          identical(sort(unique(d$year)), settings$all_years),
          !anyDuplicated(d[c("state", "year")]), !anyNA(d$cigsale),
          all(table(d$state) == 31L),
          unique(d$state_name[d$state == 3]) == "California")
excluded <- c("Alaska", "Arizona", "Florida", "Hawaii", "Maryland", "Massachusetts",
              "Michigan", "New Jersey", "New York", "Oregon", "Washington", "District of Columbia")
stopifnot(!any(excluded %in% d$state_name))
write_csv(d, "data/processed/smoking.csv")
write_csv(aggregate(is.na(d[c("cigsale", "lnincome", "beer", "age15to24", "retprice")]),
                    list(year = d$year), sum), "results/tables/missingness_by_year.csv")

signature <- digest::digest(list(
  data_sha256 = digest::digest(file = "data/raw/smoking.dta", algo = "sha256"),
  settings = settings, Synth = as.character(packageVersion("Synth")),
  kernlab = as.character(packageVersion("kernlab")),
  optimx = as.character(packageVersion("optimx")),
  R = R.version.string, make_inputs = body(make_inputs)
), algo = "sha256")

fit_one <- function(id) {
  set.seed(settings$seed + id)
  state_name <- unique(d$state_name[d$state == id])
  cache_file <- sprintf("results/checkpoints/state_%02d.rds", id)
  if (file.exists(cache_file)) {
    cached <- readRDS(cache_file)
    if (identical(cached$signature, signature) &&
        cached$stats$pre_mspe <= cached$stats$initial_pre_mspe + 1e-7) {
      message("Using saved fit: ", state_name)
      return(cached)
    }
  }
  message("Fitting ", state_name)
  dp <- make_inputs(d, id)
  stopifnot(!anyNA(dp$X0), !anyNA(dp$X1), !anyNA(dp$Z0), !anyNA(dp$Z1),
            nrow(dp$Z0) == 19, ncol(dp$X0) == 38)
  recorded_warnings <- character()
  fit_at_precision <- function(precision) withCallingHandlers(
      Synth::synth(dp, optimxmethod = settings$optimizers, Sigf.ipop = precision,
                   Margin.ipop = settings$margin_ipop, Bound.ipop = settings$bound_ipop),
      warning = function(w) {
        recorded_warnings <<- c(recorded_warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      })
  used_precision <- settings$sigf_ipop
  fit <- tryCatch(fit_at_precision(used_precision), error = function(e) {
    recorded_warnings <<- c(recorded_warnings, paste0("Seven-figure solver failed: ", conditionMessage(e),
                                                     "; retried with Synth's default five-figure precision."))
    used_precision <<- settings$fallback_sigf_ipop
    fit_at_precision(used_precision)
  })
  initial_optimizer <- fit$rgV.optim
  initial_pre_loss <- as.numeric(fit$loss.v)
  # Synth's local optimizers use their default iteration limits. Refine the
  # best V with a larger explicit budget, using precisely the same pre-loss.
  divisor <- sqrt(apply(cbind(dp$X0, dp$X1), 1, var))
  objective <- function(v) {
    if (!all(is.finite(v)) || sum(abs(v)) == 0) return(1e12)
    value <- try(suppressWarnings(Synth:::fn.V(
      v, X0.scaled = dp$X0 / divisor, X1.scaled = dp$X1 / divisor,
      Z0 = dp$Z0, Z1 = dp$Z1, quadopt = "ipop",
      margin.ipop = settings$margin_ipop, sigf.ipop = used_precision,
      bound.ipop = settings$bound_ipop)), silent = TRUE)
    if (inherits(value, "try-error") || !is.finite(value)) return(1e12)
    as.numeric(value)
  }
  refinement <- optim(as.numeric(fit$solution.v), objective, method = "Nelder-Mead",
                      control = list(maxit = settings$refinement_maxit, reltol = settings$refinement_reltol))
  if (is.finite(refinement$value) && refinement$value < initial_pre_loss) {
    candidate <- Synth::synth(dp, custom.v = abs(refinement$par) / sum(abs(refinement$par)),
                               Sigf.ipop = used_precision, Margin.ipop = settings$margin_ipop,
                               Bound.ipop = settings$bound_ipop)
    # Re-solving after normalization can change a numerical QP solution. Use
    # the actually returned outcome loss, not only the outer objective value.
    if (as.numeric(candidate$loss.v) < initial_pre_loss) fit <- candidate
  }
  if (refinement$convergence != 0) {
    recorded_warnings <- c(recorded_warnings, paste("V refinement convergence code", refinement$convergence))
  }
  w <- as.numeric(fit$solution.w)
  stopifnot(all(is.finite(w)), min(w) > -1e-7, abs(sum(w) - 1) < 1e-5)
  donor_ids <- as.numeric(rownames(fit$solution.w))
  names_by_id <- setNames(d$state_name[match(ids, d$state)], ids)
  path <- data.frame(state_id = id, state = state_name, year = settings$all_years,
                     observed = as.numeric(dp$Y1plot),
                     synthetic = as.numeric(dp$Y0plot %*% w))
  path$gap <- path$observed - path$synthetic
  pre <- path$year %in% settings$pre_years
  pre_mspe <- mean(path$gap[pre]^2)
  post_mspe <- mean(path$gap[!pre]^2)
  stat <- data.frame(state_id = id, state = state_name,
                     pre_mspe = pre_mspe, pre_rmspe = sqrt(pre_mspe),
                     post_mspe = post_mspe, mspe_ratio = post_mspe / pre_mspe,
                     average_post_gap = mean(path$gap[!pre]),
                     gap_2000 = path$gap[path$year == 2000],
                     relative_change_percent = 100 * sum(path$gap[!pre]) / sum(path$synthetic[!pre]),
                     max_abs_pre_gap = max(abs(path$gap[pre])),
                     weight_sum = sum(w), min_weight = min(w),
                     sigf_ipop_used = used_precision,
                     initial_pre_mspe = initial_pre_loss,
                     refinement_code = refinement$convergence,
                     refinement_evaluations = unname(refinement$counts["function"]),
                     warning_count = length(recorded_warnings))
  out <- list(signature = signature, dp = dp, fit = fit, path = path, stats = stat,
              weights = data.frame(treated_state = state_name, donor_id = donor_ids,
                                    donor_state = unname(names_by_id[as.character(donor_ids)]), weight = w),
              v = data.frame(state = state_name, predictor = names(fit$solution.v),
                             weight = as.numeric(fit$solution.v)),
              initial_optimizer = initial_optimizer, refinement = refinement,
              warnings = unique(recorded_warnings))
  saveRDS(out, cache_file)
  message(sprintf("Finished %s: pre-MSPE %.3f, post/pre %.2f", state_name, pre_mspe, post_mspe / pre_mspe))
  out
}

# Independent state fits can share four CPU processes. No random search is used.
cores <- max(1L, min(4L, as.integer(Sys.getenv("SCM_CORES", "4"))))
if (.Platform$OS.type == "windows") cores <- 1L
fits <- parallel::mclapply(ids, fit_one, mc.cores = cores, mc.preschedule = FALSE)
failed <- vapply(fits, function(x) inherits(x, "try-error") || !is.list(x) || is.null(x$stats), logical(1))
if (any(failed)) {
  print(fits[failed])
  stop("Fits failed for state ids: ", paste(ids[failed], collapse = ", "))
}
names(fits) <- ids
ca <- fits[[as.character(settings$treatment_id)]]
stat <- do.call(rbind, lapply(fits, `[[`, "stats"))
stat$refinement_accepted <- stat$pre_mspe < stat$initial_pre_mspe - 1e-9
stat$ratio_rank <- rank(-stat$mspe_ratio, ties.method = "min")
stat$relative_pre_mspe <- stat$pre_mspe / ca$stats$pre_mspe
stat$eligible_20x <- stat$relative_pre_mspe <= 20
stat$eligible_5x <- stat$relative_pre_mspe <= 5
stat$eligible_2x <- stat$relative_pre_mspe <= 2
stat <- stat[order(-stat$mspe_ratio), ]
paths <- do.call(rbind, lapply(fits, `[[`, "path"))
all_weights <- do.call(rbind, lapply(fits, `[[`, "weights"))
all_v <- do.call(rbind, lapply(fits, `[[`, "v"))
p_ratio <- mean(stat$mspe_ratio >= ca$stats$mspe_ratio - 1e-10)

# Explicitly verify California is an eligible donor in all 38 placebo runs.
placebo_weights <- all_weights[all_weights$treated_state != "California", ]
stopifnot(sum(placebo_weights$donor_state == "California") == 38L,
          all(all_weights$treated_state != all_weights$donor_state))

balance <- published_predictors
factor_scale <- c(1, 100, 1, 1, 1, 1, 1)
balance$replicated_california <- as.numeric(ca$dp$X1) * factor_scale
balance$replicated_synthetic <- as.numeric(ca$dp$X0 %*% ca$fit$solution.w) * factor_scale
balance$unweighted_control_mean <- rowMeans(ca$dp$X0) * factor_scale
weights <- ca$weights
weights$published_weight <- unname(published_weights[weights$donor_state])
weights$published_weight[is.na(weights$published_weight)] <- 0
weights$weight_difference <- weights$weight - weights$published_weight

filter_table <- do.call(rbind, lapply(c(Inf, settings$placebo_mspe_cutoffs), function(k) {
  s <- stat[stat$relative_pre_mspe <= k, ]
  data.frame(cutoff = if (is.infinite(k)) "All" else paste0(k, "x"),
             placebo_states = sum(s$state != "California"), total_states = nrow(s),
             ratio_rank_p = mean(s$mspe_ratio >= ca$stats$mspe_ratio - 1e-10),
             negative_mean_gap_rank_p = mean(s$average_post_gap <= ca$stats$average_post_gap + 1e-10))
}))
filter_table$published_placebo_count <- c(38, 34, 29, 19)

# A separate benchmark uses the paper's rounded W values; these are never fitted
# or substituted into the main estimate or placebo calculations.
rounded_w <- weights$published_weight
rounded_syn <- as.numeric(ca$dp$Y0plot %*% rounded_w)
rounded_gap <- ca$path$observed - rounded_syn
comparison <- data.frame(
  quantity = c("Average effect, 1989-2000 (packs)", "Effect in 2000 (packs)",
               "Relative reduction (%)", "Pre-treatment MSPE", "Post/pre MSPE ratio", "MSPE-ratio rank p"),
  paper_description = c("Almost -20", "About -26", "About 25% reduction", "About 3", "About 130", "1/39 = 0.02564"),
  replicated = c(ca$stats$average_post_gap, ca$stats$gap_2000,
                  -ca$stats$relative_change_percent, ca$stats$pre_mspe, ca$stats$mspe_ratio, p_ratio),
  rounded_published_weight_benchmark = c(mean(rounded_gap[20:31]), rounded_gap[31],
    -100 * sum(rounded_gap[20:31]) / sum(rounded_syn[20:31]),
    mean(rounded_gap[1:19]^2), mean(rounded_gap[20:31]^2) / mean(rounded_gap[1:19]^2), NA)
)

write_csv(ca$path, "results/tables/yearly_effects.csv")
write_csv(paths, "results/tables/all_state_paths.csv")
write_csv(stat, "results/tables/placebo_statistics.csv")
write_csv(weights, "results/tables/donor_weights.csv")
write_csv(all_weights, "results/tables/all_state_weights.csv")
write_csv(all_v, "results/tables/predictor_weights.csv")
write_csv(balance, "results/tables/predictor_balance.csv")
write_csv(filter_table, "results/tables/placebo_filters.csv")
write_csv(comparison, "results/tables/published_comparison.csv")
warning_rows <- do.call(rbind, lapply(fits, function(x) {
  if (!length(x$warnings)) return(NULL)
  data.frame(state = x$stats$state, warning = x$warnings)
}))
if (is.null(warning_rows)) warning_rows <- data.frame(state = character(), warning = character())
write_csv(warning_rows, "results/tables/optimizer_warnings.csv")
saveRDS(list(settings = settings, signature = signature, fits = fits, statistics = stat,
             p_ratio = p_ratio, filter_table = filter_table), "results/replication.rds")
writeLines(capture.output(dput(settings)), "results/analysis_settings.R")
writeLines(capture.output(sessionInfo()), "results/sessionInfo.txt")
writeLines(paste(digest::digest(file = "data/raw/smoking.dta", algo = "sha256"), "smoking.dta"),
           "data/raw/SHA256SUMS")
source("scripts/plot_results.R")
source("scripts/verify_results.R")
cat("\nReplication complete.\n")
print(comparison)
print(filter_table)
