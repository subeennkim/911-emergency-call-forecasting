# STAT302: Time Series Analysis and Forecasting of 911 Calls
# Implementation of the methods documented in the STAT302 final report.
# Run from repository root: Rscript scripts/analysis.R
# Install once: install.packages(c("forecast", "tseries"))

packages <- c("forecast", "tseries")
missing_pkgs <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_pkgs)) stop("Install packages: ", paste(missing_pkgs, collapse = ", "))
if (!file.exists("data/hourly_counts.csv")) stop("Run from the repository root.")
dir.create("output", showWarnings = FALSE)

# 1. Read and validate the non-identifying hourly data.
hourly <- read.csv("data/hourly_counts.csv", stringsAsFactors = FALSE)
hourly$date <- as.Date(hourly$date)
hourly <- hourly[order(hourly$date, hourly$hour), ]
categories <- c("traffic", "ems", "fire")
stopifnot(!anyNA(hourly[c("date", "hour", categories)]),
          all(hourly$hour %in% 0:23),
          all(as.matrix(hourly[categories]) >= 0),
          !anyDuplicated(hourly[c("date", "hour")]),
          all(table(hourly$date) == 24))
cat("Source call count:", sum(hourly[categories]), "\n")
# Boundary dates are possibly incomplete. The original boundary policy is unknown.
complete <- subset(hourly, date > min(date) & date < max(date))
daily <- aggregate(complete[categories], list(date = complete$date), sum)
daily <- daily[order(daily$date), ]
daily$total <- rowSums(daily[categories])
stopifnot(all(diff(daily$date) == 1))
write.csv(daily, "output/daily_counts.csv", row.names = FALSE)

save_plot <- function(name, draw, width = 1200, height = 650) {
  png(file.path("output", name), width = width, height = height, res = 120)
  on.exit(dev.off(), add = TRUE)
  draw()
}
# 2. EDA: daily counts, 30-day moving average and unusual demand spikes.
daily$moving_mean_30 <- as.numeric(stats::filter(daily$total, rep(1 / 30, 30), sides = 1))
save_plot("01_daily_calls.png", function() {
  plot(daily$date, daily$total, type = "l", col = "grey65",
       xlab = "Date", ylab = "Calls / day", main = "Daily 911 calls")
  lines(daily$date, daily$moving_mean_30, col = "#21658A", lwd = 2)
  legend("topright", c("Daily", "30-day trailing mean"), col = c("grey65", "#21658A"),
         lty = 1, bty = "n")
})
# A transparent 99th-percentile rule; the original spike criterion is not known.
spikes <- daily[daily$total > quantile(daily$total, 0.99), c("date", "total")]
write.csv(spikes, "output/spike_days.csv", row.names = FALSE)

# 3. Hourly Traffic / EMS patterns: STL decomposition (period 24) and ACF.
hour_profiles <- aggregate(complete[c("traffic", "ems")], list(hour = complete$hour), mean)
write.csv(hour_profiles, "output/hourly_profiles.csv", row.names = FALSE)
save_plot("02_hourly_profiles.png", function() {
  matplot(hour_profiles$hour, hour_profiles[c("traffic","ems")], type = "b",
          pch = 19, col = c("#167C80", "#DB8047"), lty = 1, xaxt = "n",
          xlab = "Recorded hour of day", ylab = "Mean calls / hour",
          main = "Traffic and EMS: hourly profiles")
  axis(1, at = 0:23)
  legend("topleft", c("Traffic", "EMS"), col = c("#167C80", "#DB8047"),
         pch = 19, lty = 1, bty = "n")
})
seasonal_profiles <- data.frame(hour = 0:23)
for (kind in c("traffic", "ems")) {
  hourly_ts <- ts(complete[[kind]], frequency = 24)
  decomposed <- stl(hourly_ts, s.window = "periodic", robust = TRUE)
  seasonal_profiles[[kind]] <- as.numeric(tapply(decomposed$time.series[, "seasonal"],
                                                complete$hour, mean))
  # Last 30 complete days: illustrative view comparable to the report.
  recent <- ts(tail(as.numeric(hourly_ts), 30 * 24), frequency = 24)
  save_plot(paste0("03_stl_", kind, ".png"), function() {
    plot(stl(recent, s.window = "periodic", robust = TRUE),
         main = paste("STL decomposition:", kind, "(last 30 days)"))
  })
  save_plot(paste0("04_acf_", kind, ".png"), function() {
    acf(as.numeric(hourly_ts), lag.max = 48, xlab = "Lag (hours)",
        main = paste("Hourly autocorrelation:", kind))
  })
}
write.csv(seasonal_profiles, "output/hourly_stl_seasonal_profiles.csv", row.names = FALSE)

# 4. Late-night traffic proportion, 22:00 <= hour OR hour < 03:00.
# Group by recorded calendar date (not a night-start date).
night <- subset(complete, hour >= 22 | hour < 3)
night_daily <- aggregate(night["traffic"], list(date = night$date), sum)
names(night_daily)[2] <- "late_traffic"
daily <- merge(daily, night_daily, by = "date", sort = TRUE)
daily$late_share <- ifelse(daily$traffic > 0, daily$late_traffic / daily$traffic, NA_real_)
stopifnot(!anyNA(daily$late_share))
daily$weekday <- as.integer(format(daily$date, "%u")) # ISO 1=Mon, 7=Sun
daily$weekend <- daily$weekday >= 6
week_profiles <- aggregate(daily["late_share"], list(weekday = daily$weekday), mean)
week_comparison <- aggregate(daily["late_share"], list(weekend = daily$weekend), mean)
write.csv(week_profiles, "output/late_night_weekday_profiles.csv", row.names = FALSE)
write.csv(week_comparison, "output/late_night_weekend_comparison.csv", row.names = FALSE)
print(week_comparison)
save_plot("05_late_night_share.png", function() {
  barplot(100 * week_profiles$late_share, names.arg = c("Mon","Tue","Wed","Thu","Fri","Sat","Sun"),
          col = c(rep("#80A9BB", 5), rep("#167C80", 2)),
          ylab = "Mean daily percentage", main = "Late-night traffic share")
})
save_plot("06_weekly_stl.png", function() {
  plot(stl(ts(tail(daily$late_share, 84), frequency = 7), s.window = "periodic",
           robust = TRUE), main = "Weekly STL: late-night traffic share (last 84 days)")
})

# 5. Model diagnostics and holdout validation.
y <- ts(daily$total, frequency = 7)
# 11 lags match the original report's ADF screenshot; test the observed series.
adf <- tseries::adf.test(y, k = 11)
capture.output(adf, file = "output/adf_full_series.txt")
save_plot("07_daily_acf_pacf.png", function() {
  par(mfrow = c(1, 2))
  acf(as.numeric(y), lag.max = 35, main = "Daily ACF", xlab = "Lag (days)")
  pacf(as.numeric(y), lag.max = 35, main = "Daily PACF", xlab = "Lag (days)")
}, width = 1400)
# The original split and fitting options cannot be recovered exactly.
# Repository evaluation: chronological 80% train / 20% test.
n <- length(y)
cut <- floor(0.8 * n)
train <- ts(as.numeric(y)[seq_len(cut)], frequency = 7)
test <- as.numeric(y)[(cut + 1):n]
# auto.arima explores a candidate model using only training data; the fixed model
# below follows the ORIGINAL reported order, regardless of the new auto selection.
auto_train <- forecast::auto.arima(train, seasonal = TRUE)
capture.output(summary(auto_train), file = "output/auto_arima_training.txt")
fixed_arima <- function(x) {
  forecast::Arima(x, order = c(0, 1, 2),
                  seasonal = list(order = c(2, 0, 0), period = 7),
                  include.drift = FALSE)
}
fit_train <- fixed_arima(train)
holdout <- forecast::forecast(fit_train, h = length(test))
baseline <- forecast::snaive(train, h = length(test))
scale <- mean(abs(as.numeric(train)[8:length(train)] -
                  as.numeric(train)[1:(length(train)-7)]))
metrics <- function(actual, pred) {
  keep <- is.finite(actual) & is.finite(pred)
  a <- actual[keep]; e <- a - pred[keep]
  nonzero <- a != 0
  c(RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)),
    MAPE = if (any(nonzero)) mean(abs(e[nonzero] / a[nonzero])) * 100 else NA_real_,
    MASE = mean(abs(e)) / scale)
}
comparison <- rbind(
  train_fixed = metrics(as.numeric(train), as.numeric(fitted(fit_train))),
  test_fixed = metrics(test, as.numeric(holdout$mean)),
  test_seasonal_naive = metrics(test, as.numeric(baseline$mean))
)
print(comparison)
write.csv(comparison, "output/evaluation_metrics.csv")
write.csv(data.frame(date = daily$date[(cut+1):n], actual = test,
                     arima = as.numeric(holdout$mean),
                     seasonal_naive = as.numeric(baseline$mean)),
          "output/holdout_predictions.csv", row.names = FALSE)
save_plot("08_holdout_forecast.png", function() {
  test_dates <- daily$date[(cut+1):n]
  plot(test_dates, test, type = "l", col = "grey55",
       xlab = "Date", ylab = "Calls", main = "Chronological holdout: fixed SARIMA vs actual")
  lines(test_dates, as.numeric(holdout$mean), col = "#21658A", lwd = 2)
  lines(test_dates, as.numeric(baseline$mean), col = "#DB8047", lty = 2)
  legend("topright", c("Actual", "SARIMA", "Seasonal naive"),
         col = c("grey55", "#21658A", "#DB8047"), lty = c(1,1,2), bty = "n")
})

# 6. Fit the report's order to all complete dates and forecast 30 days.
# Full-series fit is for final forecasts only, NOT holdout evaluation.
fit_full <- fixed_arima(y)
capture.output(summary(fit_full), file = "output/fixed_arima_full.txt")
res <- as.numeric(residuals(fit_full))
res <- res[is.finite(res)]
lb <- Box.test(res, lag = 14, type = "Ljung-Box", fitdf = 4)
capture.output(lb, file = "output/ljung_box_full.txt")
save_plot("09_residual_diagnostics.png", function() {
  par(mfrow = c(2,2))
  plot(res, type = "l", main = "Residuals", ylab = "Residual")
  acf(res, lag.max = 35, main = "Residual ACF")
  hist(res, breaks = 40, col = "grey75", main = "Residual distribution")
  qqnorm(res); qqline(res, col = "#21658A")
}, width = 1300, height = 900)
fc30 <- forecast::forecast(fit_full, h = 30, level = c(80,95))
future <- data.frame(date = seq(max(daily$date)+1, by = "day", length.out = 30),
                     mean = as.numeric(fc30$mean),
                     lower80 = fc30$lower[,1], upper80 = fc30$upper[,1],
                     lower95 = fc30$lower[,2], upper95 = fc30$upper[,2])
write.csv(future, "output/forecast_30_days.csv", row.names = FALSE)
save_plot("10_forecast_30_days.png", function() {
  plot(fc30, main = "30-day forecast of daily 911 calls", ylab = "Calls")
})
capture.output(sessionInfo(), file = "output/session_info.txt")
cat("Analysis completed; newly computed results are in output/.\n")
