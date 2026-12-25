# Open the .Rproj file in RStudio, then source("run_analysis.R") in the Console.
# Newly computed outputs are written separately from the preserved original results.
if (!file.exists("scripts/analysis.R") || !file.exists("data/hourly_counts.csv")) {
  stop("Open 911-emergency-call-forecasting.Rproj first, or set the working directory to the repository folder.")
}
packages <- c("forecast", "tseries")
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  install.packages(missing, repos = "https://cloud.r-project.org")
}
source("scripts/analysis.R", echo = FALSE)
