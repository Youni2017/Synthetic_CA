# Checks use the fitted data and weights, rather than assumed published answers.
r <- readRDS("results/replication.rds")
d_check <- read_panel()
checks <- list()
record <- function(name, ok) {
  checks[[length(checks) + 1L]] <<- data.frame(check = name, passed = isTRUE(ok))
  if (!isTRUE(ok)) stop("Verification failed: ", name)
}
record("39 fits completed", length(r$fits) == 39)
for (x in r$fits) {
  record(paste(x$stats$state, "weights form a convex combination"),
         min(x$weights$weight) >= -1e-7 && abs(sum(x$weights$weight) - 1) < 1e-5)
  record(paste(x$stats$state, "reported pre-MSPE equals direct outcome calculation"),
         abs(x$stats$pre_mspe - mean(x$path$gap[x$path$year <= 1988]^2)) < 1e-9)
  record(paste(x$stats$state, "saved synthetic path agrees with saved donor weights"),
         max(abs(x$path$synthetic - as.numeric(x$dp$Y0plot %*% x$weights$weight))) < 1e-9)
  record(paste(x$stats$state, "optimizer pre-loss equals saved outcome MSPE"),
         abs(as.numeric(x$fit$loss.v) - x$stats$pre_mspe) < 1e-7)
  record(paste(x$stats$state, "refinement does not worsen initial pre-treatment fit"),
         x$stats$pre_mspe <= x$stats$initial_pre_mspe + 1e-7)
}
# Replace every post-policy outcome AND covariate with implausible values.
# No matrix passed to the nested optimizer may change, for any assignment.
changed <- d_check
for (v in c("cigsale", "lnincome", "beer", "age15to24", "retprice")) {
  changed[changed$year >= 1989, v] <- 1e6 + changed$state[changed$year >= 1989]
}
for (x in r$fits) {
  altered_dp <- make_inputs(changed, x$stats$state_id)
  record(paste(x$stats$state, "optimizer inputs unaffected by post-treatment data"),
         all(vapply(c("X0", "X1", "Z0", "Z1"), function(k) identical(x$dp[[k]], altered_dp[[k]]), logical(1))))
}
record("all 38 placebos include California among eligible donors",
       all(vapply(r$fits[names(r$fits) != "3"], function(x) "California" %in% x$weights$donor_state, logical(1))))
record("MSPE-ratio rank p includes California in numerator and denominator",
       abs(r$p_ratio - mean(r$statistics$mspe_ratio >= r$fits[["3"]]$stats$mspe_ratio - 1e-10)) < 1e-12)
out <- do.call(rbind, checks)
write_csv(out, "results/tables/verification.csv")
cat(nrow(out), "verification checks passed.\n")
