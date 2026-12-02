---
source: Final Project.html
format: html
converted: 2026-12-02
description: DATASCI 306 FA 2026 期末项目（BLS 工资/通胀/地理 Shiny 数据故事）Canvas 作业说明，英文原文全文
---

# Final Project — Canvas Assignment Page (DATASCI 306 200 FA 2026)

> Markdown 版本由 `Final Project.html`（Canvas 英文原版另存）转换而来，正文全文保留；删去了 Canvas 导航/提交界面文字和 "Links to an external site." 等无障碍提示文本，
> 上下标改写为 `x_i`、`R^2` 形式。以本文件为准，无需读取 HTML 与 `Final Project_files/`。

## Assignment Metadata (from Canvas page header)

- **Due:** Fri Dec 11, 2026 9:00pm
- **Points:** 20 points possible (Canvas shows "Ungraded"); +0.5 extra credit for Posit Connect Cloud deployment
- **Attempts:** Unlimited
- **Group project:** at most 5 students per group
- **Submission:** zip file or GitHub repository link, plus video URL (≤ 10 min) on Canvas

---

**Starter zip:** [306.zip](https://umich.instructure.com/courses/862152/files/48986852?wrap=1) ([direct download](https://umich.instructure.com/courses/862152/files/48986852/download?download_frd=1))

**This is a group project. Please form groups of at most 5 students each using this[link.](https://umich.instructure.com/courses/862152/groups#tab-72858)**

# **Final Project: Where Work Pays - U.S. Wages, Inflation, and Geography**

In this final project, you will use official **U.S. Bureau of Labor Statistics (BLS)** datasets and R (**tidyverse** , **ggplot2** , **shiny** , **shinydashboard** , and **lm()**) to build an **interactive 3-tab R Shiny Data Story (app.R)** investigating how wages, inflation, job turnover, and geographic location interact across the American labor market. Together, these datasets provide monthly macroeconomic time series (**2015–2025**), county-level industry distributions, and occupational wage percentiles across more than 300 Metropolitan Statistical Areas (MSAs).

> **Important:** The datasets are **not** included in this repository - you must download them yourself by running the starter script **fetch_bls_data.R**. Use **at least 2 of the 4 BLS datasets** tailored to your chosen lens, and build your dashboard on top of the provided 3-tab starter template **app.R** (which already includes all responsive layout CSS and **# TODO** markers showing exactly where to place your R code). If you wish, you may download other datasets of your choosing, though this is not required.

### **Project Deliverables ("What Goes Where")**

Your project has **two code deliverables** (run locally via **Rscript fetch_bls_data.R** and **shiny::runApp()** ; cloud deployment to Posit Connect Cloud is **optional extra credit**):

File | Responsibility
---|---
**fetch_bls_data.R** | Acquires the BLS datasets into **data/** (customized with your chosen NAICS sectors / time series). Run this locally to populate **data/** ; **never** call live BLS APIs inside **app.R**.
**app.R** (starting from the provided **app.R** template, plus **data/**) | **Your complete 3-tab interactive Shiny Data Story** : loads and cleans your chosen **data/*.csv** files, runs your statistical hypothesis test, presents your introduction, data audit, **6+ interactive ggplot2 visualizations (EDA)** , written insights, and - in the final modeling section - builds your **lm()** model with diagnostics and a live **predict()** predictor tailored to your chosen topic (e.g., wages, inflation, unemployment, job turnover, employment scale, etc.).

* * *

## **Setup & Fetching the Data**

### **Prerequisites: Install R & RStudio First**

Before running **fetch_bls_data.R** or **shiny::runApp()** , make sure you have **R ( >= 4.1.0, recommended R 4.4.x or 4.5.x)** and **RStudio Desktop** installed on your computer (see _Module 1: Installing R and RStudio Desktop_ if you need setup instructions).

### **Install Required R Packages**

    install.packages(c(
      "httr2", "jsonlite", "tidyverse", "readxl", "scales",
      "broom", "shiny", "shinydashboard", "ggridges"
    ))

### **Run the Data-Fetching Script**

From inside the **306/** directory:

    Rscript fetch_bls_data.R

_(Optional)_ If you modify **fetch_bls_data.R** to pull 20 years in a single API call instead of 10-year chunks and raise the daily rate limit from 25 to 500 queries, register for a free key at [https://data.bls.gov/registrationEngine/](https://data.bls.gov/registrationEngine/) and set **BLS_API_KEY** before running:

    export BLS_API_KEY="your_key_here"
    Rscript fetch_bls_data.R

* * *

### **BLS Acronyms & Glossary**

  * **BLS** \- _Bureau of Labor Statistics_ , the principal U.S. federal agency measuring labor market activity, working conditions, and price changes.
  * **CPI / CPI-U** \- _Consumer Price Index (All Urban Consumers)_ , measuring monthly inflation across consumer goods and services (overall, core, food, shelter, energy).
  * **CES** \- _Current Employment Statistics_ , an employer payroll survey tracking total nonfarm jobs and average hourly earnings.
  * **LAUS / CPS** \- _Local Area Unemployment Statistics / Current Population Survey_ , household-based data producing the official unemployment rate (U-3).
  * **JOLTS** \- _Job Openings and Labor Turnover Survey_ , tracking monthly job openings, hires, voluntary quits, and layoffs/discharges.
  * **QCEW** \- _Quarterly Census of Employment and Wages_ , near-complete county-level employment and weekly wage counts derived from Unemployment Insurance filings.
  * **OEWS** \- _Occupational Employment and Wage Statistics_ , annual estimates of employment and wage percentiles (10th–90th) by occupation and region.
  * **NAICS** \- _North American Industry Classification System_ , numeric codes grouping businesses by industry (e.g., **51** Information, **62** Healthcare).
  * **SOC** \- _Standard Occupational Classification_ , hierarchical codes grouping workers by occupation.
  * **MSA** \- _Metropolitan Statistical Area_ , a U.S. metro region (city + surrounding suburbs).
  * **FIPS & US000** \- _Federal Information Processing Standards_ 5-character geographic ID used in QCEW: e.g., **"06085"** = a single county (Santa Clara County, CA), **"06000"** = an entire state (California statewide total), and **"US000"** = the **entire United States national total** (dropped by **fetch_bls_data.R** from **bls_qcew_county.csv** to avoid double-counting, but useful as an official national benchmark in Task 3).
  * **Location Quotient (loc_quotient)** \- Ratio measuring whether an occupation is more (**> 1.0**) or less (**< 1.0**) concentrated in a metro area than the U.S. average.

### **Real-World Chart & Dashboard Examples Online**

Explore how these exact datasets are visualized publicly for inspiration (notice that official portals mostly use line, bar, and map views; your violin, ridgeline, and dumbbell charts will go deeper):

  * **Official BLS Visuals:** [BLS News Release Charts](https://www.bls.gov/charts/) · [The Economics Daily (TED)](https://www.bls.gov/opub/ted/) · [QCEW County Map](https://data.bls.gov/maps/cew/us) · [OEWS Maps](https://www.bls.gov/oes/current/oessrcst.htm) & [Charts](https://www.bls.gov/oes/current/oessrci.htm)
  * [USAFacts](https://usafacts.org/) (nominal vs. real wage comparisons)
  * **Interactive Series Explorers (FRED):** [Hourly Earnings (**CES0500000003**)](https://fred.stlouisfed.org/series/CES0500000003) · [CPI (**CPIAUCSL**)](https://fred.stlouisfed.org/series/CPIAUCSL) · [JOLTS Openings (**JTSJOL**)](https://fred.stlouisfed.org/series/JTSJOL) · [Unemployment (**UNRATE**)](https://fred.stlouisfed.org/series/UNRATE)

* * *

## **Project Tasks & Execution Hints**

### **Task 1: Acquire Data & Define Your Analytical Focus**

  1. **Download the starter datasets and expand your scope:**
     * Run **Rscript fetch_bls_data.R** to generate the starter CSVs in **data/**.
     * Open **fetch_bls_data.R** and **uncomment or add extra datasets** that fit your topic - for example, additional NAICS industries in **qcew_industries** , extra BLS series IDs in **series_map** , or the commented-out blocks for OEWS statewide (**st**), nonmetropolitan (**bos**), or prior-year/quarterly QCEW data.
  2. **Choose one primary focus area (or design your own), pick at least 2 of the 4 BLS datasets, and write 3–5 research questions** that connect across them. _(Wages are a great focus, or you can explore inflation, unemployment, hiring/quits, business size, or regional job mix - choose whichever topic interests you most!)_
     * **Wages, Inflation & Job Turnover (bls_timeseries.csv + QCEW or OEWS):** Compare how paychecks (**Avg_Hourly_Earnings_Private**), inflation (`CPI_*` for Shelter, Food, Energy), unemployment, and JOLTS hiring, quits, and layoffs moved from 2015–2025.
       * _Hint:_ Pivot wide (**pivot_wider()**), rescale series to **Index = 100** for your chosen window, compare Year-over-Year % changes across eras (**2015–2019** , **2020** , **2021–2023** , **2024–2025**), and engineer **Real_Wage** or **quits_to_layoffs**.
     * **Industry Spotlight (bls_qcew_county.csv + bls_oews_national.csv):** Compare sectors such as Tech, Healthcare, Manufacturing, Finance, or Retail/Hospitality on wages, total jobs, business count, or workplace size (**workers_per_estab**).
       * _Hint:_ Drop total/non-county QCEW rows and group detailed OEWS jobs by 2-digit SOC prefixes (**"15-"** Tech/Math, **"29-"** Healthcare, **"51-"** Production, **"41-"** Sales, **"35-"** Food Prep).
     * **Geographic Divide (bls_qcew_county.csv + bls_oews_msa.csv):** Compare 3–5 states, U.S. regions, or metro areas (e.g., San Jose, Detroit, Las Vegas, DC) on pay levels, local job mix (**jobs_1000**), and occupational specialization (**loc_quotient**).
       * _Hint:_ Join **state_lookup** on the 2-digit **state_fips** prefix in QCEW, and compare **o_group == "major"** or **"detailed"** roles across MSAs.
     * **Career Earnings & Pay Gaps (bls_oews_national.csv + bls_oews_msa.csv):** Contrast entry-level (**a_pct10**), typical (**a_median**), and senior (**a_pct90**) pay across occupations and metro areas.
       * _Hint:_ Filter to **o_group == "detailed"** and compute **spread_ratio** (**a_pct90 / a_pct10**), dollar gap (**a_pct90 - a_pct10**), or **pay_skew**.

* * *

### **Task 2: Audit, Clean & Prepare the Datasets**

**fetch_bls_data.R** already parses API dates, drops **"M13"** annual-average duplicates from monthly series, coerces OEWS `*` / `#` / `**` suppression markers to **NA** , and drops QCEW **"N"** suppressed rows. **Real-world gaps and quirks still remain in the downloaded CSVs; you must audit, clean, and document your preparation steps** at the top of **app.R** (running once at startup before **ui** /**server**) and summarize them in your app's **Overview & Data Audit** tab:

  1. **Missing Values in bls_timeseries.csv (2025-10-01):**
     * _Hint:_ Inspect missing values (**colSums(is.na(...))**) and read the **footnotes** column. Several CPI metrics and the unemployment rate are **NA** in October 2025 due to the 2025 lapse in appropriations. Decide and justify how to handle them (e.g., check how **lag(value, 12)** behaves around **2025-10-01** , mask/drop missing dates in real-wage or YoY calculations, and annotate the gap on charts).
  2. **Suppressed & Top-Coded Wages in bls_oews_*.csv:**
     * _Hint:_ Check **NA** counts across wage and employment columns. Jobs without standard 2,080-hour schedules (e.g., teachers, airline/commercial pilots) have **NA** in hourly columns (**h_mean** , **h_median**), ultra-high-paid roles (e.g., CEOs, surgeons) hit BLS's top-coding ceiling (**NA** in **a_pct90** , and even **a_median** for surgeons), and nearly 3,000 MSA rows lack **tot_emp** and/or **loc_quotient**. Use annual columns when comparing across all occupations, and explicitly handle or annotate **NA** s before dumbbells, scatter plots, or regression models.
  3. **Leading Zeros, Non-County Rows & Territories in bls_qcew_county.csv:**
     * _Hint:_ Always force character type when reading **area_fips** (and OEWS **area**) with **read_csv(..., col_types = cols(area_fips = col_character()))** so **"01001"** doesn't become **1001**. Drop unknown/unassigned county rows ending in **"999"** (like **"06999"** , plus any statewide **"000"** rows if you download non-county slices - an end-anchored regex **(000|999)$** handles both cleanly), and filter **str_sub(area_fips, 1, 2) <= "56"** if mapping only the 50 states + DC (excluding Puerto Rico **"72"** and Virgin Islands **"78"**). Guard against zero/non-positive values before computing ratios or log scales. Also check county counts per industry; notice that private-sector Healthcare has noticeably fewer reported counties than Retail due to county-level disclosure suppression, which is worth documenting.
  4. **SOC Hierarchy Double-Counting (bls_oews_*.csv):**
     * _Hint:_ OEWS files stack **nested summary levels** in the same table via the **o_group** column. For example, in **bls_oews_national.csv** , the exact same 1.65M **Software Developers** are counted **five separate times** \- as **detailed** (**15-1252** _Software Developers_), inside **broad** (**15-1250**), inside **minor** (**15-1200**), inside **major** (**15-0000** _Computer & Mathematical_), and inside **total** (**00-0000** _All Occupations_). Summing **tot_emp** without filtering **o_group** gives **~771M** U.S. workers instead of the real **154M** (5× overcounted!), and a "Top 10 Jobs" chart would rank _"All Occupations"_ alongside individual careers. Always filter to **one** **o_group** level per chart or summary - use **filter(o_group == "detailed")** for individual jobs or **filter(o_group == "major")** for broad career families _(note:**bls_oews_msa.csv** has three levels: **"total"** , **"major"** , and **"detailed"**)_.
  5. **Small-Area Outlier Noise (bls_oews_msa.csv & bls_qcew_county.csv):**
     * _Hint:_ Because **loc_quotient** is a share ratio (local job share ÷ U.S. job share), a tiny MSA with only ~150–200 workers in a rare occupation can spike above **150–300** and squash the x-axis of a scatter plot; similarly, a small rural county with just a few establishments (e.g., one large factory or data center) can produce extreme **workers_per_estab** or weekly wage outliers that stretch violin/ridgeline plots. Test a minimum employment cutoff (e.g., **tot_emp >= 500** or **>= 1,000**) for MSA scatter plots and inspect/annotate upper-tail outliers in county distributions.
  6. **Mixed Time-Series Units (bls_timeseries.csv):**
     * _Hint:_ **value** mixes dollars, percentages, thousands of workers/openings, and CPI index points. Never plot raw values on one shared y-axis - instead, **rescale each series's values for the time segment you are displaying** (for example, normalize to **Index = 100** at the start of the selected window via **100 * value / first_value_in_window** so all lines start at **100** and show % change over that segment, or apply min-max / z-score scaling), compute YoY % changes, or use faceted small multiples (**facet_wrap(~ metric, scales = "free_y")**).
  7. **String Cleaning, Dates & Feature Engineering:**
     * _Hint:_ In **bls_timeseries.csv** , parse **date** and use ordered month labels (**month(date, label = TRUE)**) so heatmaps stay in calendar order (**Jan** → **Dec**) rather than alphabetical order (**Apr** → **Sep**). In **bls_qcew_county.csv** , the **qtr** column contains the letter **"A"** (**Annual average**) rather than a number **1** –**4** , so keep it as text rather than converting it to a numeric quarter (only optional quarterly QCEW downloads use **"1"** –**"4"**). Clean display labels (**industry_label** underscores, long hyphenated MSA names like **"San Jose-Sunnyvale-Santa Clara, CA"** , or **", All Other"** suffixes via **stringr**), and engineer derived features from the table below:

Engineered Feature | Dataset(s) | Formula | What It Measures
---|---|---|---
**Real_Wage** | **bls_timeseries.csv** (pivoted wide) | **Avg_Hourly_Earnings_Private × (CPI_base / CPI_All_Items)** | Inflation-adjusted purchasing power of hourly pay in constant dollars of your chosen reference month (where **CPI_base** is that reference month's **CPI_All_Items** value, e.g., Dec 2025).
**quits_to_layoffs** | **bls_timeseries.csv** (pivoted wide) | **JOLTS_Quits_k / JOLTS_Layoffs_Discharges_k** | Worker bargaining power / labor tightness - values well above **1** mean workers are voluntarily quitting faster than they are being laid off.
**workers_per_estab** | **bls_qcew_county.csv** | **annual_avg_emplvl / annual_avg_estabs** | Average workplace size (**total employees ÷ number of business locations**) in a county and industry - e.g., **1,000** workers across **50** stores = **20** workers per business.
**spread_ratio** | **bls_oews_national.csv** (or MSA) | **a_pct90 / a_pct10** | Career earnings upside - how many times more the top 10% earn than the bottom 10% in the same occupation.
**pay_skew** | **bls_oews_national.csv** (or MSA) | **(a_mean - a_median) / a_median** | Top-heaviness of pay - how far high-end earners pull the average (**a_mean**) above the typical worker (**a_median**).
**Metro Pay Premium (%)** | **bls_oews_msa.csv** \+ **bls_oews_national.csv** (joined on **occ_code**) | **100 × (a_median_msa - a_median_nat) / a_median_nat** | Percentage premium (or discount) a metro area pays for the same occupation compared to the U.S. national median.

* * *

### **Task 3: "Typical Geographic Unit" vs. "Typical Worker / Business" (Weighted vs. Unweighted)**

> **Important - Applies to Any Metric (Not Just Wages!):** Comparing a _typical place_ (unweighted) vs. a _typical worker or business_ (weighted) works for any county- or metro-level average:
>
>   * **Weekly Wages (annual_avg_wkly_wage in QCEW - worked example below):** Unweighted county median (_typical county_) vs. employment-weighted average (_typical worker_).
>   * **Workplace Size (workers_per_estab in QCEW):** Unweighted median across counties vs. weighted average across all businesses (**sum(annual_avg_emplvl) / sum(annual_avg_estabs)**).
>   * **Metro Occupation Share (jobs_1000 in OEWS MSA - jobs in that occupation per 1,000 local jobs):** Unweighted median across metro areas vs. weighted average across all U.S. metro workers.
>

**Worked Example (Weekly Wages in bls_qcew_county.csv):** Each county row gives one worker's average weekly paycheck (**annual_avg_wkly_wage**) and the county's combined annual payroll (**total_annual_wages ≈ 52 × annual_avg_emplvl × annual_avg_wkly_wage** , using **52** weeks/year). Consider two counties in the same industry:

  * **County A:** 10 workers earning **$500/week** → **$500 × 52 weeks × 10 workers** → **total_annual_wages** = **$260,000**
  * **County B:** 990 workers earning **$1,500/week** → **$1,500 × 52 weeks × 990 workers** → **total_annual_wages** = **$77,220,000**
  * **Unweighted county median/mean:** Gives both counties equal weight (**1** vote each) → **($500 + $1,500) / 2 = $1,000/week** (_typical county_).
  * **Employment-weighted average:** Divides combined payroll by **52 × total employment** (converting back to a weekly paycheck) → **($260,000 + $77,220,000) / (52 × 1,000) = $1,490/week** (_typical worker_).

**What you need to do:**

  1. Pick a metric that fits your chosen lens (e.g., **annual_avg_wkly_wage** or **workers_per_estab** in **bls_qcew_county.csv** , after removing **Total_All_Industries** and non-county **000** /**999** rows; or **jobs_1000** / **a_median** in **bls_oews_msa.csv**). Compute **both** the unweighted geographic median and the weighted average across your groups, and explain which groups exhibit the largest gap and what that reveals about geographic concentration.
     * _Visualization Hint (**ggplot2**):_ Show the geographic distribution alongside the weighted metric - for example, a violin/boxplot layered with a **geom_point()** summary marker, a dumbbell chart (**geom_segment()**), a grouped bar chart (**position = "dodge"**), or a 50-state scatter of **unweighted_median** vs. **weighted_avg** against a **y = x** (**geom_abline()**) reference line.
  2. **Verify against official BLS national totals outside your calculations (US000):** What is **US000**? In QCEW's 5-character **area_fips** system (**"06085"** = county, **"06000"** = state), **"US000"** is BLS's official **entire-United-States national total row** (which **fetch_bls_data.R** strips out so counties aren't double-counted). Compare your county-summed weighted averages against BLS's published national or state totals from any of these official sources:
     * **Raw QCEW CSV summary rows:** The same BLS endpoints used by **fetch_bls_data.R** (e.g., **https://data.bls.gov/cew/data/api/2024/a/industry/51.csv**) include pre-computed **US000** (**agglvl_code == 14** , **own_code == 5** for private sectors; **10** /**0** for Total) and statewide **"XX000"** (**agglvl_code == 54** or **50**) rows.
     * **[BLS QCEW Data Viewer](https://www.bls.gov/cew/data-viewer.htm):** Interactive tables for U.S., state, and county private-sector figures.
     * **[BLS QCEW State & County Map](https://data.bls.gov/maps/cew/us):** Interactive map showing national, state, and county figures side by side.
     * _Hint:_ If your county sum differs slightly from **US000** , think about why - small counties with confidential values (**disclosure_code == "N"**) are excluded from **bls_qcew_county.csv** but **included** in BLS's official **US000** national aggregate. Documenting that discrepancy is a great data-literacy check!

* * *

### **Task 4: Visualizations (ggplot2 - 6+ Distinct Chart Types)**

Your Shiny app must include **at least 6 distinct chart types** (with interactive Shiny controls such as dropdowns, sliders, or radio buttons), each answering a specific question with clear titles, subtitles, axis labels with units, zero overlapping text and, source captions (**Source: U.S. Bureau of Labor Statistics**), and **written insights** displayed right beside or below each visualization.

You may choose from the following **10 chart prompts & R hints** (adapt them to your chosen Task 1 focus area):

  1. **Indexed / Multi-Series Line Chart (bls_timeseries.csv)**
     * _Question:_ Are private-sector wages keeping pace with inflation across categories (Shelter, Food, Energy)?
     * _Hint:_ Rescale each series's values for your chosen time window (e.g., **100 * value / first_value_in_window** so every line starts at **100** at the start of that segment) before plotting with **geom_line()**.
  2. **Bar / Grouped Bar Chart (bls_oews_national.csv or bls_timeseries.csv)**
     * _Question:_ Which occupations pay the highest/lowest median wages, or how do annual JOLTS Hires, Quits, and Layoffs compare over time?
     * _Hint:_ Use **geom_col()** with **reorder()** and **coord_flip()** for long occupation titles, or **position = "dodge"** for annual JOLTS turnover comparisons.
  3. **Violin Plot with Boxplot / Quartile Overlay (bls_qcew_county.csv or bls_oews_msa.csv)**
     * _Question:_ How unequal are county-level weekly wages within each industry, or occupational medians across ~390 MSAs?
     * _Hint:_ Layer **geom_violin()** with an embedded **geom_boxplot(width = 0.12)** (and optionally handle extreme upper-tail outliers or log scales) to expose bimodal or heavy-tailed distributions that averages hide.
  4. **Dumbbell / Range Plot (bls_oews_national.csv)**
     * _Question:_ Which occupations have the widest gap between entry-level (**a_pct10**) and senior-level (**a_pct90**) annual pay?
     * _Hint:_ Combine **geom_segment()** connecting **a_pct10** to **a_pct90** with **geom_point()** endpoints across 12–18 detailed occupations, and handle top-coded **NA** s first.
  5. **Scatter / Bubble Plot (bls_oews_msa.csv)**
     * _Question:_ Does regional job concentration (**loc_quotient**) correlate with higher median pay (**a_median**) across metro areas?
     * _Hint:_ Filter to 1–2 occupations, map bubble size to total employment (**tot_emp** , dropping **NA** s first), apply an employment floor to avoid tiny-MSA noise, and highlight key metro labels cleanly.
  6. **Calendar Heatmap (bls_timeseries.csv)**
     * _Question:_ How do seasonality and macroeconomic shocks appear across months and years?
     * _Hint:_ Plot **Year × Month** (**month(date, label = TRUE)**) for **Unemployment_Rate_Pct** or MoM CPI % change using **geom_tile()** and a perceptually uniform palette (**scale_fill_viridis_c()**), and note/highlight the missing **2025-10** cell.
  7. **Ridgeline Plot or Histogram with Density (bls_qcew_county.csv)**
     * _Question:_ How do county wage distributions compare across sectors or selected states (**CA** , **TX** , **NY** , **OH**)?
     * _Hint:_ Use **ggridges::geom_density_ridges()** or raincloud/half-violin layouts (**geom_violin()** \+ **geom_jitter()**) to compare full shapes side by side.
  8. **Choropleth Map (bls_qcew_county.csv)**
     * _Question:_ Where are high- and low-wage counties clustered geographically for a given industry?
     * _Hint:_ Install the optional [**usmap** package](https://cran.r-project.org/package=usmap) (**install.packages("usmap")** ; see its [Mapping vignette](https://cran.r-project.org/web/packages/usmap/vignettes/usmap2.html)), filter to one **industry_label** (50 states + DC), rename **area_fips** to **fips** , and call **plot_usmap(regions = "counties", data = df, values = "annual_avg_wkly_wage") + scale_fill_viridis_c()**.
  9. **Small Multiples (Faceted Line Chart) or Slopegraph (bls_timeseries.csv)**
     * _Question:_ How did JOLTS Openings, Hires, Quits, and Layoffs evolve around 2020–2025, or how much did CPI categories shift between two benchmark years?
     * _Hint:_ For faceted small multiples across mixed-scale series, use **facet_wrap(~ metric, scales = "free_y")** ; for slopegraphs, aggregate to annual means for two years (e.g., **2019** vs. **2024**).
  10. **Strip / Beeswarm Plot or Stacked Bar / Treemap (bls_oews_national.csv)**
     * _Question:_ How do total employment (**tot_emp**) and median pay (**a_median**) distribute across major occupation groups or detailed 2-digit SOC families?
     * _Hint:_ A jittered strip plot (**geom_jitter()** , built into **ggplot2**) sized by **tot_emp** across 2-digit SOC families shows both workforce size and pay spread at once (optional add-on packages if you want beeswarms or treemaps: **install.packages("ggbeeswarm")** for [**ggbeeswarm**](https://cran.r-project.org/package=ggbeeswarm), or **install.packages("treemapify")** for [**treemapify**](https://cran.r-project.org/package=treemapify)).

#### **(Optional) Extra NAICS Sectors You Can Uncomment in fetch_bls_data.R**

Beyond the 4 starter sectors in **qcew_industries** , **fetch_bls_data.R** includes commented-out 2-digit NAICS sectors ready to uncomment (note that BLS uses underscores for ranges like **48_49**):

NAICS Code | Industry | Analytical & Visual Hook
---|---|---
**31_33** | Manufacturing | Broadly distributed industrial employment; pairs well with Construction (**23**) and Retail (**44_45**).
**72** | Accommodation & Food Services | Low median wages with resort/urban outliers - strong contrast against Tech (**51**).
**52** | Finance & Insurance | Even sharper hub concentration than Tech (NYC, Charlotte, Chicago) - extreme upper-tail violin and weighted-vs-unweighted gap.
**54** | Professional, Scientific & Technical Services | Pairs with **51** (Tech) and **52** (Finance) for a **"Knowledge Economy Trio."**
**21** | Mining, Quarrying & Oil/Gas Extraction | Flips the urban-vs-rural pattern: peak wages appear in rural energy counties (West Texas, North Dakota, Wyoming).
**23** | Construction | Broadly present across nearly all counties; pairs naturally with **31_33** (Manufacturing).
**48_49** | Transportation & Warehousing | Highlights regional logistics/fulfillment hubs vs. **44_45** (Retail Trade).
**61** | Educational Services (Private) | Contrasts college-town/institutional counties against **62** (Healthcare).
**71** | Arts, Entertainment & Recreation | Exposes tourism/resort outlier counties on violin + strip plots.

_Suggested 4-Sector Bundles:_ White-Collar Hubs (**51** , **52** , **54** , **62**) · Goods, Logistics & Retail (**23** , **31_33** , **48_49** , **44_45**) · Urban vs. Rural Wealth Engines (**51** , **52** , **21** , **31_33**) · Experience & Care Economy (**61** , **62** , **71** , **72**).

* * *

### **Task 5: Statistical Hypothesis Testing & Linear Regression Modeling (lm())**

#### **Part A: Required Statistical Hypothesis Test (At Least 1 Test)**

Move beyond visual inspection by formally testing at least **one** research question using a statistical hypothesis test from Module 18 (_Hypothesis Testing_):

Test Type | R Function | Example BLS Research Questions
---|---|---
**Two-Sample t-Test** (1 continuous vs. 2 groups) | **t.test(group1, group2)** (optional non-parametric check: **wilcox.test()**) | Did mean **Real_Wage** change significantly between **2015–2019** and **2021–2025** (**bls_timeseries.csv**), or do coastal vs. inland counties differ in Tech weekly wages (**bls_qcew_county.csv**)?
**One-Way ANOVA** (1 continuous vs. 3+ groups) | **aov(numeric ~ category, data = df)** | Do mean county weekly wages (or **log(annual_avg_wkly_wage)**) differ significantly across all selected private industries (**bls_qcew_county.csv**)?
**Chi-Squared Test** (2 categorical variables) | **chisq.test(table(var1, var2))** | Is paying above the industry median (**high_wage**) independent of U.S. region or coastal status (**bls_qcew_county.csv**)?
**Correlation Test** (2 continuous variables) | **cor.test(x, y)** | Is regional job concentration (**loc_quotient**) significantly correlated with metro median pay (**a_median**) for a given occupation (**bls_oews_msa.csv** , with **tot_emp >= 500**)?

**What Must Be Displayed in app.R for Your Hypothesis Test:**

  * Clear **Null Hypothesis (H_0)** and **Alternative Hypothesis (H_1)** stated in plain language (what "no difference" means for your question)
  * Test name, variables/groups compared, and sample size
  * **p-value** where applicable and explicit **decision at α = 0.05** (*Reject H_0* vs. *Fail to reject H_0*) **plus a plain-English conclusion** that explains the real-world takeaway (e.g., _"After adjusting for inflation into Dec 2025 dollars, average hourly pay was $1.39/hr higher in 2021–2025 than in 2015–2019, a gap far too large to be explained by random chance (**p < 0.001**)."_)

#### **Part B: Required Linear Regression Modeling (lm()) & Live Prediction Tab**

Choose a dataset and research question where a **linear regression model (lm())** is well-suited, build the model cleanly inside **app.R** , display its statistical evaluation and diagnostics, and provide an interactive prediction interface for users.

##### **1\. Example Dataset & Target Ideas Where lm() Applies Well**

_(These are**examples** ; you do **not** have to predict salary! Pick whichever target fits your chosen lens. Plain linear **lm()** models are completely fine; log-transforms and Prediction Intervals are optional enhancements.)_

  * **bls_timeseries.csv - Non-Salary:** Model **Unemployment_Rate_Pct** as a function of **JOLTS_Job_Openings_k** (and pre- vs. post-2020 era), or model **JOLTS_Quits_k** from **JOLTS_Job_Openings_k** and **Unemployment_Rate_Pct** (dropping the missing **2025-10-01** month).
  * **bls_timeseries.csv - Non-Salary:** Model **CPI_All_Items** YoY % change from **CPI_Shelter** , **CPI_Food** , and **CPI_Energy** YoY % changes.
  * **bls_qcew_county.csv:** Model **annual_avg_emplvl** (or **log(annual_avg_emplvl)**) from **annual_avg_estabs** and **industry_label** to quantify how business count scales into local jobs across sectors.
  * **bls_timeseries.csv:** Model **wage_yoy_pct** against **Unemployment_Rate_Pct** or **quits_to_layoffs** across post-2015 eras using Year-over-Year % changes rather than raw trending levels.
  * **bls_qcew_county.csv:** Model **annual_avg_wkly_wage** (or **log(annual_avg_wkly_wage)**) from **annual_avg_estabs** / **workers_per_estab** and **industry_label** (after removing **Total_All_Industries** , **000** /**999** non-county rows, territories **> "56"**, and non-positive values).
  * **Metro Concentration vs. Pay (bls_oews_msa.csv):** Filter to one **detailed** occupation with an employment floor (e.g., **tot_emp >= 500**) and model **a_median** from **loc_quotient** and **tot_emp** (or **log(tot_emp)**).

##### **2\. How to Build lm() Inside app.R (Last Section - After EDA & Hypothesis Testing)**

Every **app.R** file has **three sections from top to bottom** : (1) **Data loading, cleaning & hypothesis testing at the top of app.R** (above **ui** and **server**), (2) **ui <\- dashboardPage(...)**, and (3) **server <\- function(input, output, session) { ... }**, where you build your **EDA charts first** and place **linear regression model building (lm()) LAST** (after EDA and hypothesis testing, outside any **reactive()** so **lm()** fits once per session rather than refitting every time a slider moves):

    # ===== TOP OF app.R (Data Cleaning & Hypothesis Testing) =====
    qcew_clean <- read_csv("data/bls_qcew_county.csv", ...) |> filter(...)
    my_test    <- aov(annual_avg_wkly_wage ~ industry_clean, data = qcew_clean)

    # ===== MIDDLE OF app.R (UI Layout) =====
    ui <- dashboardPage(...)

    # ===== BOTTOM OF app.R (Server: EDA Charts First -> Model Building LAST) =====
    server <- function(input, output, session) {
      # 1. Tab 1 (Data Audit) & Tab 2 (EDA / 6+ ggplot2 Charts) outputs go here first...
      # 2. Tab 3A (Statistical Hypothesis Test) output goes here...

      # 3. Tab 3B (LAST): Fit lm() ONCE per session (outside reactive()), then predict() reactively
      wage_lm <- lm(annual_avg_wkly_wage ~ annual_avg_estabs + workers_per_estab + industry_clean,
                    data = qcew_clean)

      pred_ci <- reactive({
        user_row <- tibble(
          annual_avg_estabs = input$pred_estabs,
          workers_per_estab = input$pred_wpe,
          industry_clean    = input$pred_industry
        )
        predict(wage_lm, newdata = user_row, interval = "confidence")
        # If you modeled log(wage), back-transform with exp(...)
      })
    }

_(Why keep**wage_lm <\- lm(...)** outside **reactive()** in the final modeling section? Because code directly inside **server()** fits **once** when a session starts, whereas code inside **reactive()** would refit the whole model every time a user drags a slider. Always exclude summary/suppressed rows and **NA** s before fitting, and avoid target leakage.)_

##### **3\. What Must Be Displayed on Your Tab 3 (Test, lm() & Predictor)**

Your Shiny app's modeling tab should display **all five** of the following elements:

  1. **Model Specification & Rationale:** A brief written card explaining your target variable, predictors, why **lm()** is appropriate for this subset, and the fitted regression equation.
  2. **Goodness-of-Fit KPIs:** Display **Sample Size (N)** , **R^2 / Adjusted R^2** , and **F-statistic / p-value** (and optionally Residual Standard Error) in **valueBox()** cards or a clean summary table.
  3. **Coefficient Table:** Display Term, Estimate, Std. Error, t-statistic, p-value, and a plain-language practical interpretation of what each slope means.
  4. **Trend & Diagnostic Plots + Limitations:**
     * **Linear Trend Plot:** Scatter plot of actual observations overlaid with **geom_smooth(method = "lm")**.
     * **Residuals vs. Fitted Plot:** Residuals plotted against fitted values with a zero reference line (**geom_hline(yintercept = 0)**) and brief written notes on linearity, spread, outliers, and model limitations.
  5. **Interactive Prediction Controls & Live Output:**
     * Input widgets (**selectInput()** , **numericInput()** , **sliderInput()**) for every predictor in your **lm()** formula.
     * Live outputs showing the **predicted outcome** (e.g., predicted wage, unemployment rate, CPI YoY %, or county employment).

* * *

### **Task 6: Build Your 3-Tab Shiny App Using app.R (Cloud Deployment Optional)**

Start from the provided 3-tab starter template **app.R** \- all responsive layout CSS (side-by-side KPI cards, smooth right-pane scrolling, mobile/narrow overlay sidebar, and auto-resizing plots) is **already written for you** , with **# TODO (STEP 1..6)** comments showing the exact places to put your R code. _(You are welcome to customize the styling or design a different layout if you like, but it is not required.)_

#### **1\. Project Folder Layout**

Keep your project folder flat and clean (keep the app file named **app.R** so RStudio's green **Run App** button and **shiny::runApp()** detect it automatically):

    your-bls-shiny-project/
    ├── fetch_bls_data.R   # Deliverable 1: downloads raw BLS CSVs into data/
    ├── app.R              # Deliverable 2: your 3-tab Shiny Data Story (built from starter app.R)
    └── data/              # Downloaded BLS CSVs loaded via relative paths (read_csv("data/..."))
        ├── bls_timeseries.csv
        ├── bls_qcew_county.csv
        ├── bls_oews_msa.csv
        └── bls_oews_national.csv

> **Important:** Always load CSVs with relative paths (**read_csv("data/...")**). Never put **install.packages()** or live BLS API calls inside **app.R**.

#### **2\. The 3-Tab Layout Inside app.R**

  * **Tab 1 - Overview & Data Audit:** Project focus lens, 3–5 research questions, 3 side-by-side KPI cards, data-audit summary table (**2025-10-01** gaps / OEWS suppression / QCEW FIPS filtering), and engineered-features table.
  * **Tab 2 - Interactive Data Story & Charts:** Sidebar filters (**conditionalPanel**), Task 3 Weighted-vs-Unweighted KPI cards & summary table (with BLS **US000** verification note), and **6+ distinct ggplot2 chart types** with plain-English insights directly beneath each chart.
  * **Tab 3 - Test, lm() & Predictor:** Task 5A formal hypothesis test table + plain-English conclusion, plus Task 5B **lm()** diagnostics and live prediction interface.

#### **3\. Test Locally (RStudio or R Console)**

_(Make sure**R** (**>= 4.1.0**) and the required packages from the Setup section are installed on your computer first.)_

Launch your app from your project folder (the folder containing **app.R** and **data/**) using either of these options:

  * **Option A - RStudio (easiest, 1-click):** Open **app.R** in RStudio and click the green **Run App** button at the top-right of the script editor pane.
  * **Option B - R Console (the > prompt - NOT bash/Terminal):**
    * _Inside RStudio:_ Click the **Console** tab (bottom-left pane showing the **>** prompt, _not_ the Terminal tab), set your working directory (_Session → Set Working Directory → To Source File Location_), and run:

          shiny::runApp()

    * _From a system Terminal (macOS / Linux / Windows):_ First **cd** into your project folder, type **R** and press Enter to open the interactive **R Console** (**>**), then run **shiny::runApp()** at the **>** prompt (type **q()** to exit R when done):

          cd path/to/your-bls-shiny-project
          R

Then at the **>** R Console prompt:

          shiny::runApp()

#### **4\. Extra Credit (Optional) Deploying to Posit Connect Cloud - 0.5 pt**

Deploying online is **totally optional** (receives **0.5 pt extra credit**), and provides a live portfolio URL to share. Follow these steps (modeled on the course [ER Injuries Repo](https://github.com/jravi123/ebooks/tree/main/r-eda/shiny-project-er-injuries) · [Live Demo](https://connect.posit.cloud/jravi123/content/01a204fc-7f04-0149-2390-5e7ab630b838)):

  1. **Use a supported R version (4.4.x or 4.5.x):** Posit Connect Cloud supports **R 4.0.0–4.6.0** (and **|>** requires **R >= 4.1.0**).
  2. **Generate renv.lock right next to app.R:** Copy **setup.R** from **shiny-project-er-injuries/** into your project folder and run **source("setup.R")** (or copy the template's **renv.lock** directly if you only use **shiny** , **shinydashboard** , **tidyverse** , **scales** , and **broom**).
  3. **Create a GitHub account & push to a public GitHub repository:**
     * Sign up for a free account at [https://github.com](https://github.com/) (if you don't already have one), click **\+ → New repository** , name it (e.g., **bls-shiny-project**), select **Public** , leave **Add a README file** unchecked, and click **Create repository**.
     * In your Terminal (from inside your local project folder containing **app.R** , **fetch_bls_data.R** , **data/** , and **renv.lock**), connect the remote and push your files:

           cd path/to/your-bls-shiny-project

           # Initialize a local Git repository and set the default branch to main
           git init
           git branch -M main

           # Connect your local folder to your new GitHub repository
           git remote add origin https://github.com/YOUR_USERNAME/bls-shiny-project.git

           # Stage all files, commit, and push to GitHub
           git add -A
           git commit -m "Initial commit: BLS Shiny final project"
           git push -u origin main

     * _(Whenever you make updates later, run**git add -A** , **git commit -m "Describe your update"** , and **git push**.)_
  4. **Publish:** Sign in at [Posit Connect Cloud](https://connect.posit.cloud/) (free account) → **Publish** → authorize the GitHub App → select **Shiny** , pick your repo/branch, set **Primary file** to **app.R** , and click **Publish**.

> **Note on Public Repositories & Originality:** Because Posit Connect Cloud's free tier requires a **public** GitHub repository, another student or group could view your repo. If two submissions are identical or appear copied, **we will inspect the Git commit and push history to see who pushed the work to GitHub first, and only the original author/team will receive credit.** Commit and push your progress regularly as you build so your Git history clearly reflects your own work.

* * *

## **R Wrangling Tips: Where to Apply Course Skills**

Not sure where to apply the **tidyverse** tools covered throughout the course? Here are concrete places where **regex/strings, pivoting, dates, and joins** solve real problems in these BLS datasets:

### **1\. Strings & Regular Expressions (stringr)**

  * **Drop non-county QCEW rows with an end-anchored regex:** **filter(!str_detect(area_fips, "(000|999)$"))** cleanly removes unassigned/unknown-county rows (**"06999"**) and any statewide (**"06000"**) aggregates without accidentally matching real counties that contain **"000"** elsewhere.
  * **Slice FIPS & SOC hierarchy prefixes:** Use **str_sub(area_fips, 1, 2)** to extract the 2-digit State FIPS code (**"06"** = CA, **"36"** = NY) and **str_sub(occ_code, 1, 2)** to group detailed OEWS jobs into major families (**"15"** = Tech/Math, **"29"** = Healthcare).
  * **Shorten long metro and occupation labels for clean charts:**
    * Remove underscores with an empty string/space
    * Condense hyphenated metro names (**"San Jose-Sunnyvale-Santa Clara, CA"** → **"San Jose, CA"**)
    * Truncate long labels before plotting
  * **Keyword filtering:** Filter targeted career subsets (**"engineer|developer|analyst|scientist"**) or inspect missing-value notes.

### **2\. Reshaping & Pivoting (tidyr::pivot_wider() & pivot_longer())**

  * **Long → Wide on bls_timeseries.csv (pivot_wider()):** The raw time series is stacked in long format (**date** , **metric** , **value**). Pivot wide (**pivot_wider(names_from = metric, values_from = value)**) so each series is its own column - essential for computing cross-series formulas like **Real_Wage** (**Avg_Hourly_Earnings_Private * (CPI_base / CPI_All_Items)**), **quits_to_layoffs** , etc.
  * **Long → Wide on bls_qcew_county.csv (pivot_wider()):** Pivot county wages wide by **industry_label** (**pivot_wider(id_cols = area_fips, names_from = industry_label, values_from = annual_avg_wkly_wage)**) to compare two industries _within the exact same county_ (e.g., computing each county's Tech-minus-Retail wage gap or plotting a county-level scatter of Tech vs. Manufacturing pay).
  * **Wide → Long for ggplot2 facets & grouped bars (pivot_longer()):** After engineering **Real_Wage** and **quits_to_layoffs** on your wide time-series table, pivot the columns you want to visualize back into long format (**pivot_longer(-date, names_to = "metric", values_to = "value")**) to drive **facet_wrap(~ metric, scales = "free_y")** or grouped annual JOLTS bar charts. You can also pivot **a_pct10** , **a_median** , and **a_pct90** long to compare wage percentiles across groups.

### **3\. Dates & Time-Series Windows (lubridate & dplyr::lag())**

  * **Keep calendar months in Jan–Dec order on heatmaps:** Plain text month names (e.g., **format(date, "%b")**) sort alphabetically (**Apr, Aug, Dec, ...**) on a **ggplot2** axis. Using **year(date)** and **month(date, label = TRUE, abbr = TRUE)** returns an **ordered factor** (**Jan < Feb < ... < Dec**) so Year × Month calendar heatmaps stay in true chronological order.
  * **Compute Year-over-Year (YoY) % changes with lag(value, 12):** Because **dplyr::lag(x, 12)** simply looks **12 rows above the current row** (it does _not_ inspect calendar dates on its own), follow three rules:
    1. **Always arrange(date) first** so rows are in ascending monthly order (otherwise looking 12 rows back compares against the wrong year).
    2. **Do not drop the 2025-10-01 NA row before calling lag():** If you **filter(!is.na(value))** first, November and December 2025 shift up by one row and **lag(value, 12)** silently compares **Nov 2025 against Dec 2024** instead of Nov 2024. Keep the **2025-10-01** row as **NA** so every month stays aligned 12 rows apart, compute **100 * (value / lag(value, 12) - 1)** , and only filter **NA** s afterward if needed.
    3. **If your table is still in long format, group_by(metric) first** (**group_by(metric) |> arrange(date, .by_group = TRUE) |> mutate(...)**), or run **lag()** after **pivot_wider()** , so the first 12 rows of one metric never accidentally lag into the last rows of a different metric.

### **4\. Relational Joins (dplyr::left_join())**

  * **Join OEWS Metro + National (by = "occ_code"):** Filter both **bls_oews_msa.csv** and **bls_oews_national.csv** to **o_group == "detailed"** , then **left_join()** on **occ_code** to compute **Metro Pay Premium (%)** (**100 * (a_median_msa - a_median_nat) / a_median_nat**).
  * **Attach State Abbreviations & U.S. Regions to QCEW (state_lookup provided in starter app.R):** Starter **app.R** already includes the 51-row **state_lookup** tibble below (mapping every 2-digit **state_fips** to **state_abbr** and official U.S. Census **region** : **Northeast** , **Midwest** , **South** , **West**). Extract **state_fips = str_sub(area_fips, 1, 2)** and call **left_join(state_lookup, by = "state_fips")** to enable readable state filters in Shiny, multi-state density plots, and regional **chisq.test()** / **aov()** comparisons:

    state_lookup <- tibble(
      state_fips = c(
        "01","02","04","05","06","08","09","10","11","12","13","15","16","17","18",
        "19","20","21","22","23","24","25","26","27","28","29","30","31","32","33",
        "34","35","36","37","38","39","40","41","42","44","45","46","47","48","49",
        "50","51","53","54","55","56"
      ),
      state_abbr = c(
        "AL","AK","AZ","AR","CA","CO","CT","DE","DC","FL","GA","HI","ID","IL","IN",
        "IA","KS","KY","LA","ME","MD","MA","MI","MN","MS","MO","MT","NE","NV","NH",
        "NJ","NM","NY","NC","ND","OH","OK","OR","PA","RI","SC","SD","TN","TX","UT",
        "VT","VA","WA","WV","WI","WY"
      ),
      region = c(
        "South","West","West","South","West","West","Northeast","South","South","South","South","West","West","Midwest","Midwest",
        "Midwest","Midwest","South","South","Northeast","South","Northeast","Midwest","Midwest","South","Midwest","West","Midwest","West","Northeast",
        "Northeast","West","Northeast","South","Midwest","Midwest","South","West","Northeast","Northeast","South","Midwest","South","South","West",
        "Northeast","South","West","South","Midwest","West"
      )
    )

* * *

## **Deliverables & Grading Rubric (20 Points)**

Submit a **zip file or GitHub repository link** containing your **fetch_bls_data.R** , **app.R** (3-tab Shiny dashboard built from the starter **app.R**), and **data/** folder. Your app must run cleanly via **shiny::runApp()** without runtime errors _(Posit Connect Cloud deployment is optional extra credit)_ :

  * **Introduction & Research Questions** (2 pts) - cohesive focus lens, context, at least 2 BLS datasets selected, and 3–5 clear questions presented on Tab 1
  * **Data Cleaning & Preparation** (3 pts) - documented startup pipeline handling missing values (**2025-10-01** gaps / OEWS suppression & top-coding), **o_group** /FIPS filtering, small-area cutoffs, and feature engineering, summarized on Tab 1
  * **Visualizations (6 distinct chart types - 1 pt each)** (6 pts) - 6 distinct **ggplot2** chart types connected to Shiny controls on Tab 2 with appropriate encodings, legible labels and zero overlapping text.
  * **Task 3: Weighted vs. Unweighted Investigation ("Typical County" vs. "Typical Worker")** (1 pt) - computing and comparing an unweighted vs. employment-weighted metric across groups (e.g., county median vs. employment-weighted average weekly wages in **bls_qcew_county.csv** , or unweighted vs. weighted **workers_per_estab**), explaining what the gap reveals about geographic concentration, and verifying against official BLS **US000** / Data Viewer totals (noting small-county disclosure suppression)
  * **Statistical Hypothesis Testing** (2 pts) - at least one formal test (**t.test()** , **aov()** , **chisq.test()** , or **cor.test()**) displaying H_0/H_1, test statistic, p-value, decision at α = 0.05, and a clear plain-English conclusion on Tab 3
  * **Linear Regression Modeling (lm()) & Live Predictor** (4 pts) - well-suited dataset & **lm()** model built in the final modeling section (after EDA and hypothesis testing), displaying rationale/equation, _R_ ^2 & **broom::tidy()** coefficients, **geom_smooth(method = "lm")** \+ Residuals vs. Fitted diagnostics, and interactive prediction inputs calling **predict()** with a 95% confidence interval and benchmark comparison on Tab 3
  * **Written Insights & Narrative** (2 pts) - clear, plain-English interpretation displayed beside each chart, hypothesis test, and model diagnostic inside the Shiny app
  * **Extra Credit - Working Shiny app deployed to Posit Connect Cloud** (0.5 pt)

### **Video Presentation Requirement (Max 10 Minutes)**

You will present your findings by creating a video of a **maximum of 10 minutes duration** , explaining the code and the workings of your project; **all team members must explain their part in the project to receive credit** _(or walk through the full project if working individually)_. Share the **video URL on Canvas** for evaluation. **Failing to provide the video will result in a deduction of 2 points.** The easiest way to record this video is to start a **Google Meet** or **Zoom** meeting and record the session while each team member takes turns walking through their contribution.

* * *

## **Statistical & Derived Metric Definitions**

Use this reference to interpret and explain every statistical quantity and derived metric used across the BLS datasets, visualizations, and **lm()** model.

### **1\. Weighting & Central Tendency**

Term | Formula / Definition | Plain-Language Meaning & When to Use It
---|---|---
**Unweighted Mean** | x̄ = (1 / n) Σ_{i=1..n} x_i | Simple arithmetic average where every county, metro, or occupation counts equally (**1** vote each), regardless of workforce size. Sensitive to extreme outliers.
**Unweighted Median ("Typical County")** | Middle value (50th percentile) after sorting x_1 ≤ x_2 ≤ … ≤ x_n | Half of all counties pay below this value and half pay above it. Resistant to extreme outliers, but treats a county with 10 workers identically to one with 500,000 workers.
**Weighted Average / Weighted Mean ("Typical Worker")** | w̄_w = (Σ n_i w_i) / (Σ n_i) = (Σ total_annual_wages_i) / (52 × Σ annual_avg_emplvl_i) | Averages wages in proportion to each county's employment (n_i). Represents the paycheck of the **typical U.S. worker** rather than the typical geographic county.
**Weighted Median** | Smallest sorted wage w_k where cumulative weight reaches 50%: Σ_{i=1..k} n_i ≥ 0.5 × Σ_{i=1..n} n_i | The wage where **half of all workers** earn less and half earn more (unlike the unweighted median, where half of counties earn less). Combines outlier resistance with workforce weighting.
**Weighted-vs-Unweighted Gap (%)** | 100 × (Weighted Avg / Unweighted Median − 1) | Measures how sharply high-wage jobs concentrate in large metro hubs. A huge positive gap (e.g., **+174%** in Tech) signals extreme geographic concentration; a small gap signals broad nationwide dispersion.

### **2\. Time-Series & Labor-Market Derived Metrics**

Term | Formula / Definition | Plain-Language Meaning
---|---|---
**Real Wage (Real_Wage)** | Avg_Hourly_Earnings_t × (CPI_{base} / CPI_t) | Inflation-adjusted hourly pay expressed in constant purchasing-power dollars of your chosen reference month (**CPI_base**). Shows whether paychecks actually buy more over time.
**Window-Indexed Series (Index = 100)** | 100 × (x_t / x_{t0}) | Rescales mixed-unit series (dollars, CPI points, thousands of workers) to **100** at the start month (t_0) of a chart window so lines compare cumulative percentage change fairly on one y-axis.
**Year-over-Year (YoY) % Change** | 100 × (x_t / x_{t−12} − 1) | Percentage growth compared to the exact same calendar month one year earlier (**lag(value, 12)** in R). Removes recurring seasonal swings and converts trending levels into stationary growth rates.
**Quits-to-Layoffs Ratio (quits_to_layoffs)** | JOLTS_Quits_k / JOLTS_Layoffs_Discharges_k | Indicator of worker bargaining power and labor-market tightness. Values well above **1.0** mean workers are voluntarily leaving jobs far faster than employers are laying them off.

### **3\. Distribution, Inequality & Geographic Concentration Metrics**

Term | Formula / Definition | Plain-Language Meaning
---|---|---
**Wage Percentiles (p10, p25, p50, p75, p90) & IQR** | Value below which p% of workers earn; IQR = p_{75} − p_{25} | Positional benchmarks describing entry-level (**p10**), typical (**p50** = median), and senior (**p90**) pay; IQR captures the spread of the middle **50%** of workers without distortion from extreme tails.
**90/10 Spread Ratio (spread_ratio) & Dollar Gap** | a_{pct90} / a_{pct10} and a_{pct90} − a_{pct10} | Measures career earnings upside - how many times (or how many dollars) more top-decile earners make than entry-level workers in the same occupation.
**Pay Skewness (pay_skew)** | (a_{mean} − a_{median}) / a_{median} | Captures right-tail top-heaviness: when **pay_skew > 0**, a small group of very high earners pulls the mean above the median (common in Arts/Sports, Sales, and Legal occupations).
**Average Workplace Size (workers_per_estab)** | annual_avg_emplvl / annual_avg_estabs | Total employees (**annual_avg_emplvl**) divided by number of business locations (**annual_avg_estabs**) in a county and industry (e.g., **1,000** workers ÷ **50** stores = **20** workers per business), distinguishing small-shop markets from large-facility hubs.
**Location Quotient (loc_quotient)** | (Local occupation employment share) / (U.S. occupation employment share) | Measures geographic specialization: **LQ = 1.0** matches the U.S. average, **LQ > 1.0** indicates a regional cluster (e.g., Software Developers in Silicon Valley), and **LQ < 1.0** indicates under-representation.
**Metro Pay Premium (%)** | 100 × (a_{median, MSA} − a_{median, US}) / a_{median, US} | Percentage premium (**> 0%**) or discount (**< 0%**) that a specific metro area pays for the exact same occupation compared to the U.S. national median.

### **4\. Linear Regression (lm()) & Inference Terms**

Term | Formula / Definition | Plain-Language Meaning
---|---|---
**Ordinary Least Squares (OLS) Slope (β̂_j)** | Minimizes Σ_{i=1..n} (y_i − ŷ_i)^2 | Expected change in the response Y for a one-unit increase in predictor X_j, holding all other predictors in the model constant.
**Log-Log Elasticity** | log(Y) = β_0 + β_1 log(X) + ε | A 1% increase in X is associated with roughly a β_1% change in Y; exactly doubling X shifts Y by 100 × (2^(β_1) − 1)%.
**R^2 & Adjusted R^2** | R^2 = 1 − [Σ (y_i − ŷ_i)^2] / [Σ (y_i − ȳ)^2] | Fraction of total variance in Y explained by the model (**0** to **1**). **Adjusted R^2** penalizes adding extra predictors that do not meaningfully improve fit.
**Residual (e_i) & Residual Std. Error (RSE)** | e_i = y_i − ŷ_i; RSE = √[Σ e_i^2 / (n − p − 1)] | Prediction error for observation i (**Actual - Fitted**). Plotting residuals vs. fitted values checks linearity and constant variance; RSE measures typical error size in the units of Y.

* * *

## **Official BLS Dataset Field & Column Documentation**

For complete definitions of raw columns in your downloaded **data/*.csv** files (such as **a_mean** , **a_median** , **a_pct10** –**a_pct90** , **h_mean** , **loc_quotient** , **jobs_1000** , **o_group** , **area_fips** , **agglvl_code** , **annual_avg_wkly_wage** , and BLS series IDs), consult the official BLS documentation:

Dataset(s) | Key Columns | Official BLS Reference
---|---|---
**bls_timeseries.csv** | **series_id** , **metric** , **date** , **value** , **footnotes** | [BLS Series ID Formats (**hlpforma.htm**)](https://www.bls.gov/help/hlpforma.htm)
**bls_qcew_county.csv** | **area_fips** , **own_code** , **agglvl_code** , **annual_avg_estabs** , **annual_avg_emplvl** , **total_annual_wages** , **annual_avg_wkly_wage** , **avg_annual_pay** | [QCEW Annual CSV Field Layout](https://www.bls.gov/cew/about-data/downloadable-file-layouts/annual/naics-based-annual-layout.htm)
**bls_oews_national.csv** & **bls_oews_msa.csv** | **area** , **occ_code** , **o_group** , **tot_emp** , **jobs_1000** , **loc_quotient** , **h_mean** /**h_median** /**h_pct10** –**90** , **a_mean** /**a_median** /**a_pct10** –**90** , **emp_prse** , **mean_prse** | [OEWS Data Tables & Field Descriptions](https://www.bls.gov/oes/tables.htm) · [OEWS Technical Notes](https://www.bls.gov/oes/current/oes_tec.htm) · [OEWS FAQs](https://www.bls.gov/oes/oes_ques.htm)

* * *

## **Using AI Coding Assistants (Encouraged - Industry Standard)**

You are welcome and encouraged to use **Google Antigravity (AGY)** , **Claude** , or any other AI coding assistant of your choice (such as ChatGPT, or GitHub Copilot) while building this project. In today's data science and software industry, collaborating effectively with AI assistants to write **tidyverse** pipelines, debug Shiny reactivity, and iterate on visualizations is an expected day-to-day skill.

### **Recommended Free-to-Start AI Assistants**

  * **Google Antigravity (AGY):** [https://antigravity.google](https://antigravity.google/) \- **Free to download and use** within standard usage limits. Antigravity is an agentic AI IDE & CLI that works directly inside your local project folder, so it can inspect your BLS CSVs, help write and debug **fetch_bls_data.R** and **app.R** , and run checks locally.
  * **Claude (Anthropic):** [https://claude.ai](https://claude.ai/) \- **Free tier available ($0/month, no credit card required)** via web, desktop, and mobile apps (subject to periodic usage/message caps; paid Pro plans add higher limits and Claude Code). Great for brainstorming research questions, debugging **ggplot2** / Shiny code, and refining plain-English statistical explanations.
  * **Any Other Assistant You Prefer:** Feel free to use ChatGPT, GitHub Copilot, etc. - whichever fits your workflow best.

> **Your Responsibility as the Analyst:** Treat AI as a pair programmer, not an autopilot. **Do a thorough code review and read, understand, and digest every single line of code the AI generates** before accepting it. Never copy-paste code you cannot explain. Always run the code yourself, verify every number against your actual BLS CSVs, double-check edge cases (like **2025-10-01** **NA** s, **area_fips** leading zeros, and **o_group** double-counting), and make sure you can clearly walk through every line of your code, chart, hypothesis test, and **lm()** coefficient in your own words during your video presentation.
