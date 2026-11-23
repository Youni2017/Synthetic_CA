source("scripts/common.R")
library(ggplot2)

set.seed(settings$seed)

d <- read_panel()
ca_id <- settings$treatment_id
donors <- setdiff(sort(unique(d$state)), ca_id)

output_dir <- "results/construction_sensitivity"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Original predictor specification
original_predictors <- c(
  "lnincome", "age15to24", "retprice"
)

original_special <- list(
  list("beer", 1984:1988, "mean"),
  list("cigsale", 1988, "mean"),
  list("cigsale", 1980, "mean"),
  list("cigsale", 1975, "mean")
)

# ============================================================
# 1. FUNCTION TO CONSTRUCT SYNTHETIC CALIFORNIA
# ============================================================

build_synthetic <- function(
    donor_pool = donors,
    predictors = original_predictors,
    special_predictors = original_special) {

  dp <- Synth::dataprep(
    foo = d,
    predictors = predictors,
    predictors.op = "mean",
    special.predictors = special_predictors,
    dependent = "cigsale",
    unit.variable = "state",
    unit.names.variable = "state_name",
    time.variable = "year",
    treatment.identifier = ca_id,
    controls.identifier = donor_pool,
    time.predictors.prior = settings$predictor_years,
    time.optimize.ssr = settings$pre_years,
    time.plot = settings$all_years
  )

  fit <- tryCatch(
    Synth::synth(
      dp,
      optimxmethod = settings$optimizers,
      Sigf.ipop = settings$sigf_ipop,
      Margin.ipop = settings$margin_ipop,
      Bound.ipop = settings$bound_ipop
    ),
    error = function(e) {
      message("Retrying optimizer: ", conditionMessage(e))
      Synth::synth(
        dp,
        optimxmethod = settings$optimizers,
        Sigf.ipop = settings$fallback_sigf_ipop,
        Margin.ipop = settings$margin_ipop,
        Bound.ipop = settings$bound_ipop
      )
    }
  )

  years <- settings$all_years
  actual <- as.numeric(dp$Y1plot)
  synthetic <- as.numeric(dp$Y0plot %*% fit$solution.w)
  gap <- actual - synthetic

  pre <- years %in% settings$pre_years
  post <- years %in% settings$post_years

  pre_mspe <- mean(gap[pre]^2)
  post_mspe <- mean(gap[post]^2)

  donor_ids <- as.numeric(rownames(fit$solution.w))

  weights <- data.frame(
    donor_id = donor_ids,
    state = d$state_name[match(donor_ids, d$state)],
    weight = as.numeric(fit$solution.w)
  )

  list(
    att = mean(gap[post]),
    gap_2000 = gap[years == 2000],
    pre_rmspe = sqrt(pre_mspe),
    mspe_ratio = post_mspe / pre_mspe,
    weights = weights,
    path = data.frame(
      year = years,
      actual = actual,
      synthetic = synthetic,
      gap = gap
    )
  )
}

# ============================================================
# 2. ORIGINAL BASELINE
# ============================================================

baseline <- build_synthetic()

cat("\nBASELINE RESULTS\n")
cat("Average effect:", baseline$att, "\n")
cat("Pre-treatment RMSPE:", baseline$pre_rmspe, "\n")

print(
  subset(baseline$weights, weight > 1e-6)
)

# ============================================================
# 3. CHANGE THE DONOR STATES
# ============================================================

# Identify states receiving positive weight
positive_donors <- subset(
  baseline$weights,
  weight > 1e-6
)

donor_results <- list()
donor_paths <- list()

for (i in seq_len(nrow(positive_donors))) {

  excluded_id <- positive_donors$donor_id[i]
  excluded_name <- positive_donors$state[i]

  cat("\nExcluding:", excluded_name, "\n")

  # Rebuild Synthetic California without this state
  new_donors <- setdiff(donors, excluded_id)

  model <- build_synthetic(
    donor_pool = new_donors
  )

  spec_name <- paste0("Exclude ", excluded_name)

  donor_results[[spec_name]] <- data.frame(
    specification = spec_name,
    type = "Donor",
    att = model$att,
    gap_2000 = model$gap_2000,
    pre_rmspe = model$pre_rmspe,
    mspe_ratio = model$mspe_ratio
  )

  donor_paths[[spec_name]] <- transform(
    model$path,
    specification = spec_name
  )
}

donor_results <- do.call(rbind, donor_results)
donor_paths <- do.call(rbind, donor_paths)

# ============================================================
# 4. CHANGE THE PRE-TREATMENT PREDICTORS
# ============================================================

# Alternative specifications:
# A. Remove income
# B. Remove age
# C. Remove retail cigarette price
# D. Remove beer consumption
# E. Add 1985 cigarette sales
# F. Remove 1975 cigarette sales

predictor_specs <- list(

  "No income" = list(
    predictors = c("age15to24", "retprice"),
    special = original_special
  ),

  "No age" = list(
    predictors = c("lnincome", "retprice"),
    special = original_special
  ),

  "No price" = list(
    predictors = c("lnincome", "age15to24"),
    special = original_special
  ),

  "No beer" = list(
    predictors = original_predictors,
    special = original_special[-1]
  ),

  "Add 1985 sales" = list(
    predictors = original_predictors,
    special = c(
      original_special,
      list(list("cigsale", 1985, "mean"))
    )
  ),

  "Remove 1975 sales" = list(
    predictors = original_predictors,
    special = original_special[-4]
  )
)

predictor_results <- list()
predictor_paths <- list()

for (name in names(predictor_specs)) {

  cat("\nRunning:", name, "\n")

  spec <- predictor_specs[[name]]

  model <- build_synthetic(
    predictors = spec$predictors,
    special_predictors = spec$special
  )

  predictor_results[[name]] <- data.frame(
    specification = name,
    type = "Predictor",
    att = model$att,
    gap_2000 = model$gap_2000,
    pre_rmspe = model$pre_rmspe,
    mspe_ratio = model$mspe_ratio
  )

  predictor_paths[[name]] <- transform(
    model$path,
    specification = name
  )
}

predictor_results <- do.call(rbind, predictor_results)
predictor_paths <- do.call(rbind, predictor_paths)

# ============================================================
# 5. COMPARE ALL VERSIONS
# ============================================================

baseline_row <- data.frame(
  specification = "Baseline",
  type = "Baseline",
  att = baseline$att,
  gap_2000 = baseline$gap_2000,
  pre_rmspe = baseline$pre_rmspe,
  mspe_ratio = baseline$mspe_ratio
)

comparison <- rbind(
  baseline_row,
  donor_results,
  predictor_results
)

comparison$att_change <- comparison$att - baseline$att

comparison$relative_pre_rmspe <- (
  comparison$pre_rmspe / baseline$pre_rmspe
)

print(comparison)

write.csv(
  comparison,
  file.path(output_dir, "construction_comparison.csv"),
  row.names = FALSE
)

# ============================================================
# 6. PLOT TREATMENT EFFECTS
# ============================================================

p1 <- ggplot(
  comparison,
  aes(
    x = reorder(specification, att),
    y = att,
    color = type
  )
) +
  geom_point(size = 3) +
  geom_hline(
    yintercept = baseline$att,
    linetype = "dashed"
  ) +
  coord_flip() +
  labs(
    title = "Effect of Changing Synthetic California",
    subtitle = "Dashed line = baseline estimate",
    x = "Specification",
    y = "Average effect, 1989-2000"
  ) +
  theme_minimal()

ggsave(
  file.path(output_dir, "effect_comparison.png"),
  p1, width = 10, height = 7
)

# ============================================================
# 7. PLOT PRE-TREATMENT FIT
# ============================================================

p2 <- ggplot(
  comparison,
  aes(
    x = reorder(specification, pre_rmspe),
    y = pre_rmspe,
    fill = type
  )
) +
  geom_col() +
  coord_flip() +
  labs(
    title = "Pre-Treatment Fit Across Specifications",
    x = "Specification",
    y = "Pre-treatment RMSPE"
  ) +
  theme_minimal()

ggsave(
  file.path(output_dir, "pre_fit_comparison.png"),
  p2, width = 10, height = 7
)

# ============================================================
# 8. PLOT DIFFERENT SYNTHETIC CALIFORNIA PATHS
# ============================================================

all_paths <- rbind(
  transform(
    baseline$path,
    specification = "Baseline"
  ),
  donor_paths,
  predictor_paths
)

p3 <- ggplot(
  all_paths,
  aes(
    x = year,
    y = synthetic,
    group = specification,
    color = specification
  )
) +
  geom_line(linewidth = 0.8) +
  geom_line(
    data = baseline$path,
    aes(x = year, y = actual),
    inherit.aes = FALSE,
    color = "black",
    linewidth = 1.3
  ) +
  geom_vline(
    xintercept = 1989,
    linetype = "dashed"
  ) +
  labs(
    title = "Alternative Constructions of Synthetic California",
    subtitle = "Black line = actual California",
    x = "Year",
    y = "Cigarette sales per capita",
    color = "Specification"
  ) +
  theme_minimal()

ggsave(
  file.path(output_dir, "synthetic_paths.png"),
  p3, width = 12, height = 7
)

# Save all paths and weights for further analysis
write.csv(
  all_paths,
  file.path(output_dir, "synthetic_paths.csv"),
  row.names = FALSE
)

write.csv(
  baseline$weights,
  file.path(output_dir, "baseline_donor_weights.csv"),
  row.names = FALSE
)

cat("\nAnalysis complete!\n")
cat("Results saved in:", output_dir, "\n")
