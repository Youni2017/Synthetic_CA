# Called by 01_replicate.R, or source after scripts/common.R.
suppressPackageStartupMessages(library(ggplot2))
paths <- read.csv("results/tables/all_state_paths.csv")
stat <- read.csv("results/tables/placebo_statistics.csv")
ca_path <- paths[paths$state == "California", ]
ca_stat <- stat[stat$state == "California", ]
theme_set(theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10), legend.position = "bottom",
        plot.caption = element_text(hjust = 0, size = 9)))
policy_line <- function() geom_vline(xintercept = 1988.5, linetype = "dotted", colour = "#7c8592")
save_plot <- function(p, name, width = 7.5, height = 4.6) {
  ggsave(paste0("results/figures/", name, ".png"), p, width = width, height = height, dpi = 180, bg = "white")
  ggsave(paste0("results/figures/", name, ".pdf"), p, width = width, height = height, device = grDevices::pdf)
}
long <- rbind(data.frame(year = ca_path$year, sales = ca_path$observed, series = "California"),
              data.frame(year = ca_path$year, sales = ca_path$synthetic, series = "Synthetic California"))
p <- ggplot(long, aes(year, sales, colour = series, linetype = series)) +
  policy_line() + geom_line(linewidth = 0.9) +
  scale_colour_manual(values = c("California" = "#142c48", "Synthetic California" = "#c4532e")) +
  scale_linetype_manual(values = c("California" = "solid", "Synthetic California" = "longdash")) +
  labs(title = "California and its synthetic control", subtitle = "Original Figure 2 | Proposition 99 takes effect in January 1989",
       x = NULL, y = "Cigarette sales (packs per person per year)", colour = NULL, linetype = NULL)
save_plot(p, "figure2_paths")
p <- ggplot(ca_path, aes(year, gap)) +
  geom_hline(yintercept = 0, colour = "#7c8592", linewidth = .4) + policy_line() +
  geom_line(colour = "#142c48", linewidth = .9) +
  labs(title = "Estimated effect on cigarette sales", subtitle = "Original Figure 3 | Gap = California minus synthetic California",
       x = NULL, y = "Sales gap (packs per person per year)")
save_plot(p, "figure3_gaps")
for (i in seq_along(c(Inf, 20, 5, 2))) {
  cutoff <- c(Inf, 20, 5, 2)[i]
  eligible <- stat$state[stat$pre_mspe <= cutoff * ca_stat$pre_mspe]
  placebo <- paths[paths$state != "California" & paths$state %in% eligible, ]
  n <- length(unique(placebo$state))
  subtitle <- if (is.infinite(cutoff)) "All 38 placebo states" else
    paste0("", n, " placebos with pre-treatment MSPE <= ", cutoff, " x California's")
  p <- ggplot() + geom_hline(yintercept = 0, colour = "#7c8592", linewidth = .4) + policy_line() +
    geom_line(data = placebo, aes(year, gap, group = state), colour = "#b1b7bf", linewidth = .4, alpha = .8) +
    geom_line(data = ca_path, aes(year, gap), colour = "#142c48", linewidth = 1) +
    labs(title = paste0("State placebo comparisons: ", if (is.infinite(cutoff)) "all states" else paste0(cutoff, "x cutoff")),
         subtitle = paste0("Original Figure ", i+3, " | ", subtitle),
         x = NULL, y = "Observed minus synthetic sales (packs per person)",
         caption = "Dark line: California. Gray lines: state placebos. Cutoffs apply to MSPE, not RMSPE.")
  save_plot(p, paste0("figure", i+3, "_placebos_", if (is.infinite(cutoff)) "all" else paste0(cutoff,"x")))
}
stat$assignment <- ifelse(stat$state == "California", "California", "Placebos")
p <- ggplot(stat, aes(mspe_ratio, fill = assignment)) +
  geom_histogram(binwidth = 10, boundary = 0, position = "stack", colour = "white", linewidth = .3) +
  scale_fill_manual(values = c("California" = "#c4532e", "Placebos" = "#96a2b2")) +
  labs(title = "California's post/pre MSPE ratio", subtitle = "Original Figure 8 | All 39 state assignments; no fit exclusions",
       x = "Post-treatment MSPE / pre-treatment MSPE", y = "Number of states", fill = NULL,
       caption = sprintf("California: %.1f. Rank: %d of 39. Upper-tail rank p = %.5f.",
                         ca_stat$mspe_ratio, ca_stat$ratio_rank, mean(stat$mspe_ratio >= ca_stat$mspe_ratio)))
save_plot(p, "figure8_mspe_ratios")
p <- ggplot(stat, aes(mspe_ratio, reorder(state, mspe_ratio), fill = assignment)) +
  geom_col(width = .75) + scale_fill_manual(values = c("California" = "#c4532e", "Placebos" = "#96a2b2")) +
  labs(title = "MSPE ratios for every state", x = "Post-treatment MSPE / pre-treatment MSPE", y = NULL, fill = NULL)
save_plot(p, "appendix_mspe_ranking", height = 9)
