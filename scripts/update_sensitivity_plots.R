# Use dependencies installed by scripts/00_setup.R when available.
if (dir.exists(".tools/R")) .libPaths(c(normalizePath(".tools/R"), .libPaths()))
library(ggplot2)

output_dir <- "results/construction_sensitivity"
comparison <- read.csv(file.path(output_dir, "construction_comparison.csv"))

# Main replication benchmark (reported to two decimal places).
# Substitute the replication benchmark only in the effect plot.
replication_att <- -18.86

# 1. Treatment effect comparison
# Keep the original comparison data intact for the pre-fit plot.
effect_data <- comparison
is_baseline <- effect_data$specification == "Baseline"
stopifnot(sum(is_baseline) == 1)
effect_data$att[is_baseline] <- replication_att
effect_data$specification[is_baseline] <- "Replication baseline"

p1 <- ggplot(effect_data, aes(x = reorder(specification, att), y = att, color = type)) +
  geom_point(size = 3) +
  geom_hline(yintercept = replication_att, linetype = "dashed") +
  geom_text(aes(label = sprintf("%.2f", att)), hjust = -0.5,
            size = 4, show.legend = FALSE) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.20))) +
  coord_flip() +
  labs(title = "Effect of Changing Synthetic California",
       subtitle = "Dashed line and baseline point = main replication (-18.86)",
       x = "Specification", y = "Average effect, 1989-2000 (packs per capita)",
       color = "Type") +
  theme_minimal()

ggsave(file.path(output_dir, "effect_comparison.png"), p1,
       width = 10, height = 7, dpi = 300)

# 2. Pre-treatment fit comparison
p2 <- ggplot(comparison, aes(x = reorder(specification, pre_rmspe),
                             y = pre_rmspe, fill = type)) +
  geom_col() +
  geom_text(aes(label = sprintf("%.2f", pre_rmspe)), hjust = -0.2,
            size = 4, color = "black") +
  scale_y_continuous(expand = expansion(mult = c(0, 0.15))) +
  coord_flip() +
  labs(title = "Pre-Treatment Fit Across Specifications",
       x = "Specification", y = "Pre-treatment RMSPE", fill = "Type") +
  theme_minimal()

ggsave(file.path(output_dir, "pre_fit_comparison.png"), p2,
       width = 10, height = 7, dpi = 300)

cat("Both graphs successfully updated!\n")
