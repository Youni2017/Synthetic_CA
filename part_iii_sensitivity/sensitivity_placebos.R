
# ============================================================
# 04_sensitivity_placebos.R
#
# Extension 2: Placebo robustness when Synthetic California
# is constructed using different donors and predictors.
#
# Run from the project root:
# Rscript part_iii_sensitivity/sensitivity_placebos.R
# ============================================================

source("scripts/common.R")
library(ggplot2)

set.seed(settings$seed)

d <- read_panel()
ca_id <- settings$treatment_id
all_ids <- sort(unique(d$state))

out_dir <- "part_iii_sensitivity/results"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ------------------------------------------------------------
# 1. Original specification
# ------------------------------------------------------------

original_predictors <- c(
  "lnincome", "age15to24", "retprice"
)

original_special <- list(
  list("beer", 1984:1988, "mean"),
  list("cigsale", 1988, "mean"),
  list("cigsale", 1980, "mean"),
  list("cigsale", 1975, "mean")
)

# ------------------------------------------------------------
# 2. Define alternative constructions
# ------------------------------------------------------------

specs <- list(
  "Baseline" = list(
    predictors = original_predictors,
    special = original_special,
    excluded = numeric(0)
  ),

  "No income" = list(
    predictors = c("age15to24", "retprice"),
    special = original_special,
    excluded = numeric(0)
  ),

  "No age" = list(
    predictors = c("lnincome", "retprice"),
    special = original_special,
    excluded = numeric(0)
  ),

  "No price" = list(
    predictors = c("lnincome", "age15to24"),
    special = original_special,
    excluded = numeric(0)
  ),

  "No beer" = list(
    predictors = original_predictors,
    special = original_special[-1],
    excluded = numeric(0)
  ),

  "Add 1985 sales" = list(
    predictors = original_predictors,
    special = c(
      original_special,
      list(list("cigsale", 1985, "mean"))
    ),
    excluded = numeric(0)
  ),

  "Remove 1975 sales" = list(
    predictors = original_predictors,
    special = original_special[-4],
    excluded = numeric(0)
  )
)

# Add donor-exclusion specifications.
# Use the original replication's fitted donor weights,
# not arbitrary states.

replication <- readRDS("part_i_replication/results/replication.rds")
baseline_fit <- replication$fits[[as.character(ca_id)]]

positive_donors <- subset(
  baseline_fit$weights,
  weight > 1e-6
)

for (i in seq_len(nrow(positive_donors))) {

  excluded_id <- positive_donors$donor_id[i]
  excluded_name <- positive_donors$donor_state[i]

  spec_name <- paste0("Exclude ", excluded_name)

  specs[[spec_name]] <- list(
    predictors = original_predictors,
    special = original_special,
    excluded = excluded_id
  )
}

# ------------------------------------------------------------
# 3. Fit synthetic control for any treated state
# ------------------------------------------------------------

fit_scm <- function(treated_id, spec, state_pool) {

  donor_pool <- setdiff(state_pool, treated_id)

  if (length(donor_pool) < 2) {
    stop("Insufficient donor states.")
  }

  dp <- Synth::dataprep(
    foo = d,
    predictors = spec$predictors,
    predictors.op = "mean",
    special.predictors = spec$special,
    dependent = "cigsale",
    unit.variable = "state",
    unit.names.variable = "state_name",
    time.variable = "year",
    treatment.identifier = treated_id,
    controls.identifier = donor_pool,
    time.predictors.prior = settings$predictor_years,
    time.optimize.ssr = settings$pre_years,
    time.plot = settings$all_years
  )

  used_precision <- settings$sigf_ipop

  fit_at_precision <- function(precision) {
    suppressWarnings(
      Synth::synth(
        dp,
        optimxmethod = settings$optimizers,
        Sigf.ipop = precision,
        Margin.ipop = settings$margin_ipop,
        Bound.ipop = settings$bound_ipop,
        verbose = FALSE
      )
    )
  }

  fit <- tryCatch(
    fit_at_precision(used_precision),
    error = function(e) {
      used_precision <<- settings$fallback_sigf_ipop
      fit_at_precision(used_precision)
    }
  )

  # Match the additional optimization refinement
  # used in part_i_replication/run.R.

  initial_loss <- as.numeric(fit$loss.v)

  divisor <- sqrt(
    apply(cbind(dp$X0, dp$X1), 1, var)
  )

  objective <- function(v) {

    if (!all(is.finite(v)) ||
        sum(abs(v)) == 0) {
      return(1e12)
    }

    value <- try(
      suppressWarnings(
        Synth:::fn.V(
          v,
          X0.scaled = dp$X0 / divisor,
          X1.scaled = dp$X1 / divisor,
          Z0 = dp$Z0,
          Z1 = dp$Z1,
          quadopt = "ipop",
          margin.ipop = settings$margin_ipop,
          sigf.ipop = used_precision,
          bound.ipop = settings$bound_ipop
        )
      ),
      silent = TRUE
    )

    if (inherits(value, "try-error") ||
        !is.finite(value)) {
      return(1e12)
    }

    as.numeric(value)
  }

  refinement <- optim(
    as.numeric(fit$solution.v),
    objective,
    method = "Nelder-Mead",
    control = list(
      maxit = settings$refinement_maxit,
      reltol = settings$refinement_reltol
    )
  )

  if (is.finite(refinement$value) &&
      refinement$value < initial_loss) {

    v <- abs(refinement$par)
    v <- v / sum(v)

    candidate <- suppressWarnings(
      Synth::synth(
        dp,
        custom.v = v,
        Sigf.ipop = used_precision,
        Margin.ipop = settings$margin_ipop,
        Bound.ipop = settings$bound_ipop,
        verbose = FALSE
      )
    )

    if (as.numeric(candidate$loss.v) < initial_loss) {
      fit <- candidate
    }
  }

  # Extract observed and synthetic trajectories.
  years <- settings$all_years

  observed <- as.numeric(dp$Y1plot)
  synthetic <- as.numeric(
    dp$Y0plot %*% fit$solution.w
  )

  gap <- observed - synthetic

  pre <- years %in% settings$pre_years
  post <- years %in% settings$post_years

  pre_mspe <- mean(gap[pre]^2)
  post_mspe <- mean(gap[post]^2)

  state_name <- unique(
    d$state_name[d$state == treated_id]
  )

  list(
    stats = data.frame(
      state_id = treated_id,
      state = state_name,
      att = mean(gap[post]),
      gap_2000 = gap[years == 2000],
      pre_mspe = pre_mspe,
      post_mspe = post_mspe,
      pre_rmspe = sqrt(pre_mspe),
      mspe_ratio = if (pre_mspe > 0) {
        post_mspe / pre_mspe
      } else {
        NA_real_
      }
    ),
    path = data.frame(
      state_id = treated_id,
      state = state_name,
      year = years,
      gap = gap
    )
  )
}

# ------------------------------------------------------------
# 4. Run placebos under each specification
# ------------------------------------------------------------

all_statistics <- list()
all_paths <- list()
comparison_rows <- list()

for (spec_name in names(specs)) {

  cat("\n====================================\n")
  cat("Specification:", spec_name, "\n")
  cat("====================================\n")

  spec <- specs[[spec_name]]

  # Exclude the specified donor from the entire
  # analysis population for this specification.
  #
  # This keeps the placebo comparison consistent
  # with the donor pool used for California.

  state_pool <- setdiff(all_ids, spec$excluded)

  spec_stats <- list()
  spec_paths <- list()

  for (id in state_pool) {

    cat("Fitting state:", id, "\n")

    set.seed(settings$seed + id)

    result <- fit_scm(
      treated_id = id,
      spec = spec,
      state_pool = state_pool
    )

    spec_stats[[as.character(id)]] <- result$stats
    spec_paths[[as.character(id)]] <- result$path
  }

  stats <- do.call(rbind, spec_stats)
  paths <- do.call(rbind, spec_paths)

  stats$specification <- spec_name
  paths$specification <- spec_name

  # California's fitted model
  ca <- stats[stats$state_id == ca_id, ]

  if (nrow(ca) != 1) {
    stop("California missing from specification.")
  }

  # Compare pre-treatment fit with California.
  stats$relative_pre_mspe <- (
    stats$pre_mspe / ca$pre_mspe
  )

  # ----------------------------------------------------------
  # 5. Placebo ranking under different pre-fit cutoffs
  # ----------------------------------------------------------

  for (cutoff in c(Inf, 20, 5, 2)) {

    eligible <- stats[
      is.finite(stats$mspe_ratio) &
      stats$relative_pre_mspe <= cutoff,
    ]

    # California is included in the rank calculation.
    rank_p <- mean(
      eligible$mspe_ratio >=
        ca$mspe_ratio - 1e-10
    )

    # Also calculate a directional placebo rank:
    # how often is the average placebo effect at
    # least as negative as California's effect?
    negative_gap_rank <- mean(
      eligible$att <= ca$att + 1e-10
    )

    cutoff_label <- if (is.infinite(cutoff)) {
      "All"
    } else {
      paste0(cutoff, "x")
    }

    comparison_rows[[
      paste(spec_name, cutoff_label)
    ]] <- data.frame(
      specification = spec_name,
      cutoff = cutoff_label,
      n_placebos = nrow(eligible) - 1,
      california_att = ca$att,
      california_pre_rmspe = ca$pre_rmspe,
      california_mspe_ratio = ca$mspe_ratio,
      mspe_rank_p = rank_p,
      negative_gap_rank_p = negative_gap_rank
    )
  }

  all_statistics[[spec_name]] <- stats
  all_paths[[spec_name]] <- paths
}

# ------------------------------------------------------------
# 6. Combine and save results
# ------------------------------------------------------------

placebo_statistics <- do.call(
  rbind, all_statistics
)

placebo_paths <- do.call(
  rbind, all_paths
)

placebo_comparison <- do.call(
  rbind, comparison_rows
)

write.csv(
  placebo_statistics,
  file.path(out_dir, "sensitivity_placebo_statistics.csv"),
  row.names = FALSE
)

write.csv(
  placebo_paths,
  file.path(out_dir, "sensitivity_placebo_paths.csv"),
  row.names = FALSE
)

write.csv(
  placebo_comparison,
  file.path(out_dir, "sensitivity_placebo_comparison.csv"),
  row.names = FALSE
)

print(placebo_comparison)

# ------------------------------------------------------------
# 7. Plot placebo MSPE ratios
# ------------------------------------------------------------

plot_data <- subset(
  placebo_statistics,
  is.finite(mspe_ratio)
)

plot_data$group <- ifelse(
  plot_data$state_id == ca_id,
  "California",
  "Placebo state"
)

p1 <- ggplot(
  plot_data,
  aes(
    x = reorder(state, mspe_ratio),
    y = mspe_ratio,
    fill = group
  )
) +
  geom_col() +
  coord_flip() +
  facet_wrap(
    ~specification,
    scales = "free_y"
  ) +
  labs(
    title = "Placebo MSPE Ratios Across SCM Specifications",
    x = "State",
    y = "Post-treatment / Pre-treatment MSPE",
    fill = NULL
  ) +
  theme_minimal()

ggsave(
  file.path(out_dir, "sensitivity_placebo_ratios.png"),
  p1,
  width = 15,
  height = 12
)

# ------------------------------------------------------------
# 8. Plot California's placebo rank across specifications
# ------------------------------------------------------------

rank_data <- subset(
  placebo_comparison,
  cutoff == "5x"
)

p2 <- ggplot(
  rank_data,
  aes(
    x = reorder(specification, mspe_rank_p),
    y = mspe_rank_p
  )
) +
  geom_col(fill = "steelblue") +
  coord_flip() +
  labs(
    title = "California Placebo Rank Across Specifications",
    subtitle = "Placebos filtered using 5x pre-treatment MSPE",
    x = "Specification",
    y = "Placebo rank proportion"
  ) +
  theme_minimal()

ggsave(
  file.path(out_dir, "sensitivity_placebo_rank.png"),
  p2,
  width = 10,
  height = 7
)

# ------------------------------------------------------------
# 9. Plot placebo treatment-effect gaps
# ------------------------------------------------------------

gap_data <- subset(
  placebo_paths,
  specification %in% c(
    "Baseline", "No beer", "Add 1985 sales"
  )
)

gap_data$group <- ifelse(
  gap_data$state_id == ca_id,
  "California",
  "Placebo"
)

p3 <- ggplot(
  gap_data,
  aes(
    x = year,
    y = gap,
    group = state_id
  )
) +
  geom_line(
    data = subset(gap_data, group == "Placebo"),
    color = "gray70",
    alpha = 0.55,
    linewidth = 0.5
  ) +
  geom_line(
    data = subset(gap_data, group == "California"),
    color = "red",
    linewidth = 1.2
  ) +
  geom_vline(
    xintercept = 1989,
    linetype = "dashed"
  ) +
  geom_hline(
    yintercept = 0,
    linetype = "dotted"
  ) +
  facet_wrap(~specification) +
  labs(
    title = "California vs Placebo Treatment Gaps",
    subtitle = "Red = California; gray = placebo states",
    x = "Year",
    y = "Actual minus synthetic cigarette sales"
  ) +
  theme_minimal()

ggsave(
  file.path(out_dir, "sensitivity_placebo_gaps.png"),
  p3,
  width = 12,
  height = 7
)

cat("\n====================================\n")
cat("Placebo sensitivity analysis complete!\n")
cat("Results saved to:", out_dir, "\n")
cat("====================================\n")
