# Use the same checksum-verified 39-state panel as the other project analyses.
source("scripts/common.R")
library(dplyr)
library(tidyr)
library(ggplot2)
smoking_data <- read_panel()
smoking_data$state <- smoking_data$state_name

# Define analysis periods
smoking_periods <- smoking_data %>%
  filter(year >= 1981, year <= 2000) %>%
  mutate(
    period = case_when(
      year >= 1981 & year <= 1988 ~ "before",
      year >= 1989 & year <= 2000 ~ "after"
    )
  )


# Run bracketing analysis: Lower group = below California and Upper group = above California
run_bracketing <- function(start_year, end_year, window_label) {
  
  
  # Calculate average cigarette sales during grouping period
  grouping_means <- smoking_data %>%
    filter(year >= start_year, year <= end_year) %>%
    group_by(state) %>%
    summarise(
      grouping_mean = mean(cigsale, na.rm = TRUE),
      .groups = "drop"
    )
  
  # California's average during the grouping period
  ca_grouping_mean <- grouping_means %>%
    filter(state == "California") %>%
    pull(grouping_mean)
  
  
  # Divide control states into lower and upper groups
  groups <- grouping_means %>%
    filter(state != "California") %>%
    mutate(
      group = case_when(
        grouping_mean < ca_grouping_mean ~ "Lower",
        grouping_mean > ca_grouping_mean ~ "Upper",
        TRUE ~ NA_character_
      )
    ) %>%
    filter(!is.na(group))
  
  
  # Calculate state-level averages for DiD periods
  state_period_means <- smoking_periods %>%
    group_by(state, period) %>%
    summarise(
      avg_sales = mean(cigsale, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    pivot_wider(
      names_from = period,
      values_from = avg_sales
    ) %>%
    mutate(
      change = after - before
    )
  
  # California's before and after averages
  ca_values <- state_period_means %>%
    filter(state == "California")
  
  ca_before <- ca_values$before
  ca_after <- ca_values$after
  ca_change <- ca_after - ca_before
  
 
  # Calculate group-level DiD estimates
  control_changes <- state_period_means %>%
    filter(state != "California") %>%
    inner_join(groups %>% select(state, group), by = "state")
  
  group_results <- control_changes %>%
    group_by(group) %>%
    summarise(
      n_states = n(),
      control_before = mean(before, na.rm = TRUE),
      control_after = mean(after, na.rm = TRUE),
      control_change = mean(change, na.rm = TRUE),
      did = ca_change - control_change,
      
      # Approximate standard error
      se = sd(change, na.rm = TRUE) / sqrt(n()),
      
      .groups = "drop"
    ) %>%
    mutate(
      t_critical = qt(0.975, df = n_states - 1),
      ci_low = did - t_critical * se,
      ci_high = did + t_critical * se,
      grouping_window = window_label
    )
  

  # Check the two different ordering conditions
  lower_before <- group_results %>%
    filter(group == "Lower") %>%
    pull(control_before)
  
  upper_before <- group_results %>%
    filter(group == "Upper") %>%
    pull(control_before)
  
  # Is the lower group's before-period mean below upper group's before-period mean?
  lower_less_than_upper <- lower_before < upper_before
  
  # Does CA's before-period mean fall between the two control-group means?
  california_between_groups <-
    lower_before < ca_before & ca_before < upper_before
  
  ordering_results <- tibble(
    grouping_window = window_label,
    ca_before = ca_before,
    lower_before = lower_before,
    upper_before = upper_before,
    lower_less_than_upper = lower_less_than_upper,
    california_between_groups = california_between_groups
  )
  
  # Return results
  return(
    list(
      groups = groups,
      group_results = group_results,
      ordering_results = ordering_results,
      state_changes = control_changes
    )
  )
}


# Run main analysis and sensitivity analyses
results_1970 <- run_bracketing(1970, 1980, "1970-1980")
results_1974 <- run_bracketing(1974, 1980, "1974-1980")
results_1976 <- run_bracketing(1976, 1980, "1976-1980")
results_1978 <- run_bracketing(1978, 1980, "1978-1980")


# Combine and display results
all_results <- bind_rows(
  results_1970$group_results,
  results_1974$group_results,
  results_1976$group_results,
  results_1978$group_results
)

all_ordering <- bind_rows(
  results_1970$ordering_results,
  results_1974$ordering_results,
  results_1976$ordering_results,
  results_1978$ordering_results
)

cat("\nGroup Sizes and DiD Estimates:\n")
print(
  all_results %>%
    select(
      grouping_window, group, n_states,
      control_before, control_after,
      did, se, ci_low, ci_high
    )
)

cat("\nOrdering Checks:\n")
print(all_ordering)


# Display the states in the main lower and upper groups

cat("\nMain Analysis: Lower Control Group\n")
print(
  results_1970$groups %>%
    filter(group == "Lower") %>%
    arrange(state)
)

cat("\nMain Analysis: Upper Control Group\n")
print(
  results_1970$groups %>%
    filter(group == "Upper") %>%
    arrange(state)
)


# Plot DiD estimates across grouping windows
bracketing_did_plot <- ggplot(
  all_results,
  aes(
    x = grouping_window,
    y = did,
    color = group,
    group = group
  )
) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_point(
    position = position_dodge(width = 0.35),
    size = 3
  ) +
  geom_errorbar(
    aes(ymin = ci_low, ymax = ci_high),
    position = position_dodge(width = 0.35),
    width = 0.15
  ) +
  labs(
    title = "Bracketing Analysis: Difference-in-Differences Estimates",
    subtitle = "Main analysis and alternative grouping periods",
    x = "Grouping period",
    y = "Difference-in-differences estimate",
    color = "Control group"
  ) +
  theme_minimal()


# Plot cigarette sales over time
main_groups <- results_1970$groups

main_trends <- smoking_data %>%
  filter(year >= 1981, year <= 2000) %>%
  left_join(
    main_groups %>% select(state, group),
    by = "state"
  ) %>%
  mutate(
    display_group = case_when(
      state == "California" ~ "California",
      group == "Lower" ~ "Lower control group",
      group == "Upper" ~ "Upper control group",
      TRUE ~ NA_character_
    )
  ) %>%
  filter(!is.na(display_group)) %>%
  group_by(display_group, year) %>%
  summarise(
    avg_sales = mean(cigsale, na.rm = TRUE),
    .groups = "drop"
  )

bracketing_trends_plot <- ggplot(
  main_trends,
  aes(
    x = year,
    y = avg_sales,
    color = display_group
  )
) +
  geom_line(linewidth = 1) +
  geom_vline(
    xintercept = 1989,
    linetype = "dashed"
  ) +
  labs(
    title = "Cigarette Sales Before and After Proposition 99",
    subtitle = "Main bracketing analysis using 1970-1980 to define groups",
    x = "Year",
    y = "Average cigarette sales per capita (packs)",
    color = "Group"
  ) +
  theme_minimal()




main_results <- results_1970$group_results

cat("\nMain Analysis Results:\n")
print(main_results)
cat("\nMain Analysis Ordering Checks:\n")
print(results_1970$ordering_results)

# Export results explicitly so command-line runs reproduce the report assets.
out_dir <- "part_iv_bracketing/results"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(all_results, file.path(out_dir, "group_estimates.csv"), row.names = FALSE)
write.csv(all_ordering, file.path(out_dir, "ordering_checks.csv"), row.names = FALSE)
write.csv(results_1970$groups, file.path(out_dir, "main_group_membership.csv"), row.names = FALSE)
write.csv(main_trends, file.path(out_dir, "sales_paths.csv"), row.names = FALSE)
for (ext in c("png", "pdf")) {
  ggsave(file.path(out_dir, paste0("bracketing_did.", ext)), bracketing_did_plot,
         width = 8, height = 5, dpi = 300)
  ggsave(file.path(out_dir, paste0("bracketing_trends.", ext)), bracketing_trends_plot,
         width = 8, height = 5, dpi = 300)
}
