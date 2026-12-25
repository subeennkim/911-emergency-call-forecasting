# Data

Source: MontcoAlert 911 dataset, provided via Kaggle and supplied by the original STAT302 project author. The exact Kaggle release/version and its redistribution terms are not recorded; check the original dataset license before publishing this derived file.

`hourly_counts.csv` aggregates all 663,522 original records by recorded calendar date, hour of day and broad call category, filling absent combinations with zero. It contains 40,656 rows (1,694 dates × 24 hours) and only five columns:

- date: calendar date as recorded, YYYY-MM-DD
- hour: recorded hour, 0–23
- traffic: Traffic call count
- ems: Emergency Medical Services call count
- fire: Fire call count

The first and last dates may reflect partial recording periods; the analysis excludes those dates. Local civil-time interpretation and daylight-saving handling are unknown; no time-zone conversion is performed. Individual timestamps, addresses, coordinates, ZIP codes, and text descriptions are not included.

The original `911.csv` (approximately 123 MB) is deliberately excluded and ignored. If you have authorized access to it, place it here and run `Rscript scripts/prepare_data.R data/911.csv` from the repository root.
