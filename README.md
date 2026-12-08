# Where Work Pays: U.S. Wages, Inflation, and Geography

DATASCI 306 (Fall 2026) final project: a 3-tab interactive R Shiny data story built on official U.S. Bureau of Labor Statistics (BLS) data.

**Wages Went Up. Who Actually Got Richer?** Focus: wages vs. inflation at the national level (monthly series, 2015–2025), then the industry and county divide (QCEW county data, 2024).

1. After inflation, how much did private-sector hourly pay grow from 2015 to 2025, and is the post-pandemic average (2021–2025) significantly higher than the pre-pandemic average (2015–2019)?
2. Did shelter, food or energy rise faster than pay, and does the answer depend on the starting month?
3. How strong was the Great Resignation, is it over, and is unemployment lower when job openings are high?
4. Within the same industry, how much do weekly wages differ from county to county, and how much of that do industry and business size explain?
5. In which industry is the gap between the "typical county" and the "typical worker" largest, and is high pay concentrated in the largest counties?

## Quick start

Requires R >= 4.1.0 (4.4.x or 4.5.x recommended).

```r
install.packages(c(
  "httr2", "jsonlite", "tidyverse", "readxl", "scales",
  "broom", "shiny", "shinydashboard", "ggridges", "usmap"
))
```

From the project folder:

```sh
Rscript fetch_bls_data.R   # downloads the BLS CSVs into data/
```

Then in the R console (not the shell):

```r
shiny::runApp()
```

Optional: a free BLS API key raises the request limits. Put `BLS_API_KEY=your_key` in a local `.Renviron` file (git-ignored) or export it before running the fetch script.

## Project layout

| Path | What it is |
|---|---|
| `fetch_bls_data.R` | Downloads the four BLS datasets into `data/`. Run it locally; `app.R` never calls the BLS API. |
| `app.R` | The Shiny app: data cleaning and hypothesis test at the top, then UI, then server (charts first, `lm()` model last). |
| `data/` | CSVs produced by `fetch_bls_data.R` (about 61 MB; see the table below). |
| `references/canvas_specification/final_project_spec.md` | Full assignment specification (Markdown copy of the Canvas page). This is the authoritative requirements document. |
| `references/starter/starter_README.html` | README shipped in the instructor's starter zip; same text as the spec. |
| `docs/` | Team notes, including a plain-language project overview. |

## Data sources

All data comes from the U.S. Bureau of Labor Statistics. The first four files are the starter datasets; the rest come from the optional blocks enabled in `fetch_bls_data.R`.

| File | Contents | Rows |
|---|---|---|
| `bls_timeseries.csv` | 14 monthly series, 2015–2025 (long format): CPI (all items, core, food, shelter, energy, gasoline), avg hourly earnings, nonfarm payrolls, unemployment rate (overall and white), JOLTS openings, hires, quits and layoffs | 1,848 |
| `bls_qcew_county.csv` | County employment, establishments and wages, 2024 annual, total plus 12 private NAICS sectors | 30,624 |
| `bls_oews_national.csv` | Occupational employment and wage percentiles, U.S., May 2024 | 1,403 |
| `bls_oews_msa.csv` | Same, for 393 metro areas | 150,176 |
| `bls_qcew_county_2023.csv` | Same layout as the 2024 QCEW file, for 2023; `app.R` uses it only to flag implausible year-over-year jumps in weekly wages | 32,252 |
| `bls_qcew_county_2024q1.csv` | QCEW 2024 Q1 (quarterly columns: `qtrly_estabs`, `month1..3_emplvl`, `avg_wkly_wage`) | 32,020 |
| `bls_oews_state.csv` | OEWS for 50 states, DC and territories | 37,609 |
| `bls_oews_nonmetro.csv` | OEWS for 137 nonmetropolitan areas | 48,828 |
| `bls_qcew_us000.csv` | BLS's official national (`US000`) private-sector rows for the 12 NAICS sectors, 2024 annual, same layout as the QCEW county file; `app.R` uses them to verify its county-summed weighted averages (Task 3) | 12 |

Known gaps: CPI (except gasoline) and both unemployment rates are `NA` for 2025-10-01 (2025 lapse in appropriations; see the `footnotes` column).

`fetch_bls_data.R` forces HTTP/1.1 because `api.bls.gov` currently sends a malformed header over HTTP/2 that makes R's curl fail.

Source: U.S. Bureau of Labor Statistics.
