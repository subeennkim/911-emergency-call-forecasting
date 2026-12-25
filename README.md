# 911 Emergency Call Forecasting

**Exploring recurring emergency-call patterns and short-term demand forecasting in Montgomery County, Pennsylvania.**

Individual final project for STAT302 (Time Series Analysis). See the [final report](reports/original-report.pdf) for the full study. This repository contains analysis code reconstructed based on the original coursework report to improve reproducibility.

## Research questions

1. Do Traffic and Emergency Medical Services (EMS) calls show different intraday patterns?
2. Is the late-night share of traffic calls higher on weekends than on weekdays?
3. Can a seasonal ARIMA model capture daily call dynamics and forecast short-term demand?

## Data

The MontcoAlert 911 dataset (Kaggle) contains 663,522 call records from December 10, 2015 to July 29, 2020, across 1,694 calendar dates.

| Category | Calls |
|---|---:|
| EMS | 332,692 |
| Traffic | 230,208 |
| Fire | 100,622 |

This repository contains only hourly aggregate counts by call category, rather than incident-level addresses, coordinates, or descriptions. The first and last dates are retained in the aggregate CSV but excluded from analysis because coverage on those dates may be incomplete. See [data/README.md](data/README.md).

## Exploratory analysis

The descriptive figures below use hourly and daily aggregates computed from the original CSV with Python.

### Daily demand and unusual spikes

![Daily call volume with a trailing moving average](assets/daily-calls.png)

The busiest reported day contains 2,187 calls. The 30-day trailing mean visualizes the slower-moving trend. External factors such as weather or major local events might explain spikes, but they were not measured in this study.

### Intraday profiles (Traffic vs. EMS)

![Mean calls by recorded hour](assets/hourly-patterns.png)

Traffic shows a morning bump around 08:00 and a larger afternoon peak around 17:00 (11.61 calls per hour on average). EMS is present throughout the day and is relatively steady during daytime, but also varies over the full 24-hour period. The timestamps are analyzed as recorded; their time zone is not independently verified. No time-zone conversion is applied.

### Late-night traffic share

![Late-night traffic share by weekday](assets/late-night-share.png)

Using the recorded calendar date (22:00–02:59), the average daily late-night traffic share was approximately **12.24% on weekends vs. 6.47% on weekdays**. This is a descriptive comparison, not an independent significance test or causal claim.

## Statistical methods

- Exploratory data analysis, trailing moving average, and unusual-day detection.
- Hourly STL decomposition with a 24-hour cycle; ACF for Traffic and EMS.
- Weekly STL decomposition (7-day cycle) for the late-night traffic share.
- ADF test (11 lags), daily ACF/PACF, and model selection using `auto.arima()`.
- Fixed seasonal ARIMA(0,1,2)(2,0,0)[7], matching the original report's model order.
- Chronological 80/20 train/test validation in the repository scripts, RMSE, MAE, MAPE, and MASE, plus a seasonal-naive benchmark.
- Ljung–Box residual check and a 30-day forecast with prediction intervals.

## Results from the final report

The following values are reported in the final report (pp. 5–7).

| Metric | Original report |
|---|---:|
| ADF statistic | −8.93 |
| ADF p-value (reported lower bound) | 0.01 |
| Ljung–Box p-value | 0.101 |
| Train RMSE / MAE (holdout evaluation) | 86.53 / 47.81 |
| Test RMSE / MAE (holdout evaluation) | 88.76 / 48.64 |

The report selected ARIMA(0,1,2)(2,0,0)[7] and presented a 30-day forecast. The exact original train/test boundary and fitting options are unavailable. The original report notes that the ADF test rejected a unit root, while the selected model includes first-order differencing; this is preserved as a reported result and should be revisited rather than treated as proof that differencing is necessary. A failure to reject the Ljung–Box null is not proof that the model is correct.

### Original forecast and diagnostics

![Original R 30-day forecast (STAT302 report, p. 7)](results/original-report/forecast-30-days.png)

![Original R residual diagnostics (STAT302 report, p. 6)](results/original-report/residual-diagnostics.png)

See [results/](results/README.md) for the original report's ADF, ARIMA coefficients, accuracy table, STL/ACF figures, and forecast. The figures are from the submitted PDF.

## Run the analysis

Open [911-emergency-call-forecasting.Rproj](911-emergency-call-forecasting.Rproj) in RStudio and enter:

```r
source("run_analysis.R")
```

The runner installs required packages if necessary and executes the analysis. Alternatively, use `Rscript run_analysis.R` from the repository root.

The analysis uses the included hourly aggregate CSV and writes results to the local `output/` directory, including:

- Daily and hourly profiles, decompositions, ACF/PACF, and residual diagnostics.
- Training-only automatic ARIMA selection; fixed-order SARIMA and seasonal-naive holdout evaluation.
- Evaluation metrics and a holdout forecast CSV.
- 30-day predictions and 80%/95% prediction intervals.

To regenerate hourly aggregates from a locally obtained original dataset:

```bash
Rscript scripts/prepare_data.R data/911.csv
```

After package installation, the analysis can run locally without Internet access. See [results/](results/README.md) for output details.

## Limitations and next steps

- The original preprocessing and validation split are not fully documented. Compare locally computed metrics with the reported estimates before drawing conclusions.
- Some original figure labels and interpretations merit rechecking against the recorded timestamps. The new descriptive figures explicitly use the recorded hour and ISO weekday.
- Compare SARIMA with external-regressor models using weather, holidays, and local events; use rolling-origin evaluation to assess forecast stability.
- Explore count-data or other forecasting methods and investigate the contribution of call-severity information. Raw incident-level information is not published in this repository.
- Demand patterns alone do not establish causal risk factors or operational staffing requirements.

## Repository structure

```text
assets/           Descriptive figures
data/             Non-identifying hourly aggregate CSV and source notes
reports/          Original coursework report
results/          Original model outputs and reported metrics
scripts/          R analysis and data aggregation scripts
run_analysis.R    One-command runner
install_packages.R
README.md
.gitignore
```
