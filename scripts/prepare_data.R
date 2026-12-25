# Recreate the non-identifying hourly counts from the original 911.csv.
# Run from the repository root: Rscript scripts/prepare_data.R path/to/911.csv
# Converts the original dataset to hourly category counts.
args <- commandArgs(trailingOnly = TRUE)
raw_path <- if (length(args)) args[1] else "data/911.csv"
if (!file.exists(raw_path)) stop("Provide the original 911.csv file.")

header <- names(read.csv(raw_path, nrows = 0, check.names = FALSE))
needed <- c("timeStamp", "title")
if (!all(needed %in% header)) stop("Missing timeStamp or title column.")
classes <- setNames(rep("NULL", length(header)), header)
classes[needed] <- "character"
raw <- read.csv(raw_path, colClasses = classes, check.names = FALSE,
                stringsAsFactors = FALSE)
day <- as.Date(substr(raw$timeStamp, 1, 10), format = "%Y-%m-%d")
hour <- suppressWarnings(as.integer(substr(raw$timeStamp, 12, 13)))
type <- tolower(trimws(sub(":.*", "", raw$title)))
if (anyNA(day) || anyNA(hour) || any(hour < 0 | hour > 23) ||
    any(!type %in% c("traffic", "ems", "fire"))) {
  stop("Unexpected timestamp or call category.")
}
# Preserve the recorded wall-clock timestamps, without inferring or converting
# time zones; fill absent hourly/category combinations with zero calls.
days <- seq(min(day), max(day), by = "day")
grid <- data.frame(date = rep(days, each = 24),
                   hour = rep(0:23, times = length(days)))
grid_key <- paste(grid$date, grid$hour)
counts <- table(factor(paste(day, hour), levels = grid_key),
                factor(type, levels = c("traffic", "ems", "fire")))
hourly <- cbind(grid, as.data.frame.matrix(counts))
rownames(hourly) <- NULL
stopifnot(sum(hourly[c("traffic", "ems", "fire")]) == nrow(raw))
dir.create("data", showWarnings = FALSE)
write.csv(hourly, "data/hourly_counts.csv", row.names = FALSE, quote = FALSE)
cat("Aggregated", nrow(raw), "calls into", nrow(hourly), "hourly rows.\n")
