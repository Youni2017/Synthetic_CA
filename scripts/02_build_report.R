# Requires pandoc for HTML; xelatex and a TeX installation for PDF.
project_root <- normalizePath(".")
.libPaths(c(file.path(project_root, ".tools/R"), .libPaths()))
stopifnot(file.exists("results/tables/verification.csv"))
if (!rmarkdown::pandoc_available()) {
  candidates <- c("/opt/anaconda3/bin", "/usr/local/bin", "/opt/homebrew/bin")
  available <- candidates[file.exists(file.path(candidates, "pandoc"))]
  if (length(available)) Sys.setenv(RSTUDIO_PANDOC = available[1])
}
if (!nzchar(Sys.which("xelatex")) && dir.exists("/Library/TeX/texbin")) {
  Sys.setenv(PATH = paste("/Library/TeX/texbin", Sys.getenv("PATH"), sep = .Platform$path.sep))
}
for (fmt in c("html_document", "pdf_document")) {
  rmarkdown::render("report/replication.Rmd", output_format = fmt,
                    output_file = paste0("replication_report.", if (fmt == "html_document") "html" else "pdf"),
                    knit_root_dir = project_root, envir = new.env(parent = globalenv()), quiet = TRUE)
}
cat("Created report/replication_report.html and report/replication_report.pdf\n")
