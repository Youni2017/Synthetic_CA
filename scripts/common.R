# Shared, explicit specification of Abadie, Diamond & Hainmueller (2010).
if (!file.exists("data/raw/smoking.dta")) {
  stop("Run scripts from the project root; data/raw/smoking.dta must exist.")
}
.libPaths(c(normalizePath(".tools/R", mustWork = FALSE), .libPaths()))
needed <- c("Synth", "haven", "ggplot2", "digest")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Run Rscript scripts/00_setup.R; missing: ", paste(missing, collapse = ", "))

settings <- list(
  treatment_state = "California", treatment_id = 3,
  pre_years = 1970:1988, post_years = 1989:2000, all_years = 1970:2000,
  predictor_years = 1980:1988, beer_years = 1984:1988,
  sales_predictor_years = c(1988, 1980, 1975),
  optimizers = c("Nelder-Mead", "BFGS", "nlminb"),
  sigf_ipop = 7, fallback_sigf_ipop = 5, margin_ipop = 0.0005, bound_ipop = 10,
  refinement_maxit = 10000L, refinement_reltol = 1e-8,
  seed = 5900, placebo_mspe_cutoffs = c(20, 5, 2)
)

read_panel <- function() {
  d <- as.data.frame(haven::read_dta("data/raw/smoking.dta"))
  d$state_name <- as.character(haven::as_factor(d$state))
  d$state <- as.numeric(d$state)
  d$year <- as.integer(d$year)
  d[order(d$state, d$year), ]
}

make_inputs <- function(d, treated_id) {
  Synth::dataprep(
    foo = d, predictors = c("lnincome", "age15to24", "retprice"),
    predictors.op = "mean",
    special.predictors = list(
      list("beer", settings$beer_years, "mean"),
      list("cigsale", 1988, "mean"), list("cigsale", 1980, "mean"),
      list("cigsale", 1975, "mean")),
    dependent = "cigsale", unit.variable = "state", time.variable = "year",
    treatment.identifier = treated_id,
    controls.identifier = setdiff(sort(unique(d$state)), treated_id),
    time.predictors.prior = settings$predictor_years,
    time.optimize.ssr = settings$pre_years, time.plot = settings$all_years,
    unit.names.variable = "state_name"
  )
}

write_csv <- function(x, path) {
  write.csv(x, path, row.names = FALSE, na = "")
}

published_weights <- c(Colorado = .164, Connecticut = .069, Montana = .199,
                       Nevada = .234, Utah = .334)
published_predictors <- data.frame(
  predictor = c("Log income per capita", "Population aged 15-24 (%)",
                "Retail price (cents)", "Beer per capita (gallons)",
                "Cigarette sales: 1988", "Cigarette sales: 1980", "Cigarette sales: 1975"),
  window = c(rep("1980-1988", 3), "1984-1988", "1988", "1980", "1975"),
  published_california = c(10.08, 17.40, 89.42, 24.28, 90.10, 120.20, 127.10),
  published_synthetic = c(9.86, 17.40, 89.41, 24.20, 91.62, 120.43, 126.99),
  published_population_weighted_controls = c(9.86, 17.29, 87.27, 23.75, 114.20, 136.58, 132.81)
)
