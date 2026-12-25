# Statistical output

## Original coursework figures and tables

The PNG files in [original-report/](original-report/) are embedded images extracted directly from the submitted STAT302 report. No model or forecast values were invented. They show the original R outputs and plots.

| Result | Original PDF page | Figure or output |
|---|---:|---|
| Daily time series and smoothed trend | 2 | [Daily calls](original-report/daily-call-counts.png), [trend](original-report/daily-call-trend.png) |
| Abnormal spikes | 3 | [Spike days](original-report/spike-days.png) |
| Traffic decomposition and ACF | 3 | [STL](original-report/traffic-stl.png), [ACF](original-report/traffic-acf.png) |
| EMS decomposition and ACF | 4 | [STL](original-report/ems-stl.png), [ACF](original-report/ems-acf.png) |
| Late-night weekly STL | 4 | [STL](original-report/late-night-stl.png) |
| Stationarity and SARIMA model | 5 | [ADF test](original-report/adf-test.png), [model summary](original-report/arima-summary.png) |
| Model diagnostics and evaluation | 6 | [Ljung–Box test](original-report/ljung-box-test.png), [residuals](original-report/residual-diagnostics.png), [accuracy](original-report/holdout-accuracy.png) |
| 30-day predictions | 7 | [Forecast](original-report/forecast-30-days.png) |
| Seasonal effects | 7–8 | [Hourly](original-report/hourly-seasonal-effects.png), [weekly](original-report/weekly-seasonal-effects.png) |

The [reported results](reported_metrics.csv) are from the original STAT302 final report (pp. 5–6). The report-based R implementation is awaiting end-to-end execution verification.

## Running the repository scripts

Open 911-emergency-call-forecasting.Rproj in RStudio and run `source("run_analysis.R")` in the Console. The script installs the required packages if needed, then saves new analysis outputs and the 30-day forecast in `output/`. Results in this directory are **not** automatically treated as reproductions of the original figures and should be compared separately before publishing.
