# Shared input preparation for the construction and bracketing extensions.
# Run scripts from the repository root. Part 1 remains the source of its specification.
if (!file.exists("part_i_replication/replication.Rmd")) stop("Run this script from the repository root.")
if (dir.exists(".tools/R")) .libPaths(c(normalizePath(".tools/R"), .libPaths()))
required <- c("Synth", "haven", "ggplot2", "knitr", "rmarkdown", "digest")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Run Rscript scripts/00_setup.R; missing: ", paste(missing, collapse = ", "))

# Download once and verify the same input used by the standalone Part 1 Rmd.
dir.create(".cache", showWarnings = FALSE)
data_file <- normalizePath(".cache", mustWork = TRUE)
data_file <- file.path(data_file, "smoking.dta")
if (!file.exists(data_file)) {
  download.file("https://raw.githubusercontent.com/j-hai/synth-stata/main/s/smoking.dta",
                data_file, mode = "wb", quiet = TRUE)
}
expected_sha256 <- "3a9b6ead5803a86b0f22adc3fb71fac5ed2a8eba6620f745660a520acf3d68b5"
if (!identical(digest::digest(file = data_file, algo = "sha256"), expected_sha256)) {
  stop("Source data checksum changed; review .cache/smoking.dta before continuing.")
}

# Reuse settings, read_panel(), and make_inputs() without duplicating the model.
rmd <- readLines("part_i_replication/replication.Rmd", warn = FALSE)
start <- grep("^```\\{r specification[,}]", rmd)
stopifnot(length(start) == 1L)
end <- start + which(rmd[(start + 1L):length(rmd)] == "```")[1L]
eval(parse(text = rmd[(start + 1L):(end - 1L)]), envir = environment())

# Compatibility input expected by the unchanged Part 2 Rmd.
panel <- read_panel()
stopifnot(nrow(panel) == 1209L, length(unique(panel$state)) == 39L,
          !anyDuplicated(panel[c("state", "year")]), !anyNA(panel$cigsale))
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
write.csv(panel, "data/processed/smoking.csv", row.names = FALSE)
