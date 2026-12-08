# ==============================================================================
# WAGES WENT UP. WHO ACTUALLY GOT RICHER?  (DATASCI 306 FINAL PROJECT - app.R)
# 3-tab Shiny data story on U.S. wages, inflation and geography, built on the
# instructor's starter template (same layout, CSS and output IDs).
# ==============================================================================
# How to run this app:
#   0. Prerequisites: Make sure R (>= 4.1.0, recommended 4.4.x or 4.5.x) and
#      RStudio Desktop are installed on your computer first, along with these
#      packages (install them once from the R Console, never from this file):
#        shiny, shinydashboard, tidyverse, scales, broom, ggridges, usmap
#   1. Download the BLS CSVs into `data/` (run once in Terminal):
#        Rscript fetch_bls_data.R
#   2. Do NOT rename this file - leave it named `app.R` right next to the `data/`
#      folder so RStudio's green "Run App" button and `shiny::runApp()` find it.
#   3. Launch the app using either method:
#      (a) RStudio (easiest): Open `app.R` and click the green "Run App" button
#          at the top-right of the script editor.
#      (b) R Console (the `>` prompt - NOT bash/Terminal!):
#          - In RStudio: click the "Console" tab (bottom-left pane with the `>`
#            prompt), set your working directory (Session -> Set Working
#            Directory -> To Source File Location), then type:
#              shiny::runApp()
#          - From a system Terminal (macOS / Linux / Windows): first `cd` into
#            your project folder, type `R` and press Enter to open the
#            interactive R Console (`>`), then type:
#              shiny::runApp()
#            (Type `q()` to exit the R Console when finished. Do NOT type
#            `shiny::runApp()` directly into bash/Terminal.)
#      To stop the app, click the red Stop icon in RStudio (or press Ctrl+C).
#
# File layout (top to bottom):
#   STEP 1  Load, audit and clean the data; engineer features      (runs once)
#   STEP 2  Hypothesis tests                                       (runs once)
#   STEP 2b Chart and insight helper functions (one per chart)
#   STEP 3-5 UI: three tabs
#   STEP 6  Server: Tab 1, then Tab 2 charts, then the hypothesis test table
#   STEP 7  Server (last): lm() fitted once, diagnostics, live predict()
#
# All responsive CSS (side-by-side KPI cards, smooth right-pane scrolling,
# mobile/narrow sidebar overlay, and auto-resizing plots) comes from the starter
# template and is unchanged.
# ==============================================================================

library(shiny)
library(shinydashboard)
library(tidyverse)
library(lubridate)
library(scales)
library(broom)
library(ggridges)   # Chart 5: ridgeline plot
library(usmap)      # Chart 6: county choropleth map (also supplies county names)

# Shared colorblind-safe ggplot2 theme (feel free to customize)
theme_bls <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title       = element_text(face = "bold", size = base_size + 1.5, margin = margin(b = 4)),
      plot.subtitle    = element_text(color = "#4a5568", size = base_size - 0.8, margin = margin(b = 8)),
      plot.caption     = element_text(color = "#718096", size = base_size - 2.5, hjust = 0, margin = margin(t = 8)),
      panel.grid.minor = element_blank(),
      strip.text       = element_text(face = "bold", size = base_size - 0.8),
      legend.position  = "top",
      plot.margin      = margin(10, 18, 10, 10)
    )
}

# Helper placeholder plot: shown when a filter leaves nothing to draw
placeholder_plot <- function(msg) {
  ggplot() +
    annotate("text", x = 0.5, y = 0.5, label = msg, size = 4.5, color = "#718096", fontface = "italic") +
    theme_void()
}

# Ready-to-use lookup table: 2-digit State FIPS -> postal abbreviation & U.S. Census Region
# Use with QCEW via: mutate(state_fips = str_sub(area_fips, 1, 2)) |> left_join(state_lookup, by = "state_fips")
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

# ------------------------------------------------------------------------------
# Small helpers: number formats, month labels, text wrapping, plot labels
# ------------------------------------------------------------------------------
usd      <- function(x, accuracy = 1) dollar(x, accuracy = accuracy)            # 1238 -> "$1,238"
pct      <- function(x, digits = 1) sprintf(paste0("%.", digits, "f%%"), x)     # 7.74 -> "7.7%"
pct_sign <- function(x, digits = 1) {                                           # 7.74 -> "+7.7%"
  x <- round(x, digits)
  ifelse(x == 0, pct(0, digits), sprintf(paste0("%+.", digits, "f%%"), x))      # never "-0.0%"
}
fmt_p    <- function(p) ifelse(p < 0.001, "<\u00a00.001", sprintf("%.3f", p))        # table cells (\u00a0 = no line break)
p_text   <- function(p) ifelse(p < 0.001, "p &lt; 0.001", sprintf("p = %.3f", p))    # inside HTML sentences

# "Apr 2022" built from base R's month.abb, so labels stay English on any computer
fmt_month <- function(d) paste(month.abb[month(d)], year(d))

# c("a", "b", "c") -> "a, b and c"
and_list <- function(x) {
  if (length(x) == 0) return("")
  if (length(x) == 1) return(as.character(x))
  paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
}

# First and last month of the longest unbroken run of TRUE values (NA counts as FALSE)
longest_run <- function(dates, flag) {
  flag[is.na(flag)] <- FALSE
  runs   <- rle(flag)
  ends   <- cumsum(runs$lengths)
  starts <- ends - runs$lengths + 1
  hits   <- which(runs$values)
  if (length(hits) == 0) return(NULL)
  best <- hits[which.max(runs$lengths[hits])]
  list(n = runs$lengths[best], from = dates[starts[best]], to = dates[ends[best]])
}

# Plot text does not wrap by itself, and the default font differs between
# computers: the Linux server that hosts the deployed app draws wider letters than
# macOS or Windows, so a subtitle that fits on a laptop is cut off online. The
# helpers below therefore MEASURE text with the font of the graphics device that
# is drawing the plot, instead of assuming a number of pixels per character.

# Width in inches of each string at a font size (in points). Inside renderPlot()
# a device is always open, so the real font is measured; with no device open
# (e.g. when a plot function is called from the console) a cautious estimate is used.
text_width_in <- function(strings, size_pt, bold = FALSE) {
  if (dev.cur() == 1) return(nchar(strings) * size_pt * (if (bold) 0.66 else 0.60) / 72)
  strwidth(strings, units = "inches", cex = size_pt / par("ps"), font = if (bold) 2 else 1)
}

# Break text into lines that fit a plot `width_px` wide (Shiny reports the width of
# each plot in CSS pixels, 96 to the inch). Words are added to a line until the
# next one would not fit.
wrap_px <- function(text, width_px, size_pt, bold = FALSE) {
  max_in <- 0.97 * (width_px - 40) / 96          # 40 px of plot margin, 3% safety
  words  <- str_split(text, " ")[[1]]
  widths <- text_width_in(words, size_pt, bold)
  space  <- text_width_in(" ", size_pt, bold)
  lines  <- character(0)
  line   <- words[1]
  line_w <- widths[1]
  for (i in seq_along(words)[-1]) {
    if (line_w + space + widths[i] > max_in) {   # next word does not fit: start a new line
      lines  <- c(lines, line)
      line   <- words[i]
      line_w <- widths[i]
    } else {
      line   <- paste(line, words[i])
      line_w <- line_w + space + widths[i]
    }
  }
  paste(c(lines, line), collapse = "\n")
}

# Title + subtitle + the required BLS source caption, wrapped to the plot width.
# Add it AFTER theme_bls() (it also lets the title span the full plot width).
bls_labs <- function(title, subtitle, width_px = 900, source_detail = NULL, note = NULL, ...) {
  caption <- paste0("Source: U.S. Bureau of Labor Statistics",
                    if (!is.null(source_detail)) paste0(" (", source_detail, ")"), ".")
  if (!is.null(note)) caption <- paste(caption, note)
  list(
    labs(
      # font sizes set by theme_bls(): title 13.5 pt bold, subtitle 11.2 pt, caption 9.5 pt
      title    = wrap_px(title,    width_px, 13.5, bold = TRUE),
      subtitle = wrap_px(subtitle, width_px, 11.2),
      caption  = wrap_px(caption,  width_px, 9.5),
      ...
    ),
    theme(plot.title.position = "plot", plot.caption.position = "plot",
          axis.title = element_text(size = 10.5))
  )
}

# Number of rows a top legend needs so that it is never wider than the plot
legend_rows <- function(labels, width_px) {
  needed_in <- sum(text_width_in(labels, 9.6)) + 0.5 * length(labels)   # 9.6 pt labels + key and gap
  max(1, ceiling(needed_in / ((width_px - 40) / 96)))
}

# Colors: validated colorblind-safe set (every pair stays distinguishable)
col_blue   <- "#257de0"
col_orange <- "#f47230"
col_aqua   <- "#00b894"
col_yellow <- "#f2a600"
col_green  <- "#008a17"
col_red    <- "#ec4647"
col_muted  <- "#c9d3e0"   # de-emphasized marks
col_ink    <- "#191919"   # outlines and reference lines

# ==============================================================================
# STEP 1: LOAD & CLEAN THE BLS DATASETS (AT THE TOP OF app.R)
# ==============================================================================
# Everything in STEP 1 and STEP 2 runs ONCE when the app starts; every object
# created here is available inside `server()` below. app.R only reads the CSVs
# that fetch_bls_data.R saved into data/ and never contacts the BLS API.
#
# Datasets used (2 of the 4 BLS datasets, plus two small check files):
#   bls_timeseries.csv        monthly national series, 2015-2025         -> Q1, Q2, Q3
#   bls_qcew_county.csv       2024 county employment & wages by industry -> Q4, Q5
#   bls_qcew_us000.csv        BLS's own national (US000) rows            -> Task 3 check
#   bls_qcew_county_2023.csv  the same county file one year earlier      -> outlier check
# The OEWS files in data/ are not used.
#
# --- STEP 1a: Load CSVs from data/ -------------------------------------------
# area_fips must be read as text, otherwise "01001" (Autauga County, AL) becomes 1001.
qcew_raw <- read_csv(
  "data/bls_qcew_county.csv",
  col_types = cols(area_fips = col_character(), industry_code = col_character(), .default = col_guess()),
  show_col_types = FALSE
)
ts_raw <- read_csv("data/bls_timeseries.csv", show_col_types = FALSE)
us000_raw <- read_csv(
  "data/bls_qcew_us000.csv",
  col_types = cols(area_fips = col_character(), industry_code = col_character(), .default = col_guess()),
  show_col_types = FALSE
)
qcew_2023_raw <- read_csv(
  "data/bls_qcew_county_2023.csv",
  col_types = cols(area_fips = col_character(), industry_code = col_character(), .default = col_guess()),
  show_col_types = FALSE
)
# --- END STEP 1a -------------------------------------------------------------

# --- STEP 1b: Clean, Audit & Engineer Features (Task 2) ----------------------

# ---- Time series (bls_timeseries.csv) ----------------------------------------
# Audit: every missing value sits on 2025-10-01 (2025 lapse in appropriations).
ts_na <- ts_raw |> filter(is.na(value))

# Year-over-year and month-over-month changes, on the long table.
# lag(value, 12) just looks 12 ROWS up, so three things must hold:
#   1. rows sorted by date,  2. one group per metric,
#   3. the 2025-10-01 NA rows are still in the table (dropping them first would
#      shift Nov/Dec 2025 up one row and compare Nov 2025 with Dec 2024).
# NAs are only filtered later, inside the charts that use these columns.
ts_long <- ts_raw |>
  group_by(metric) |>
  arrange(date, .by_group = TRUE) |>
  mutate(
    yoy_pct = 100 * (value / lag(value, 12) - 1),
    mom_pct = 100 * (value / lag(value, 1) - 1)
  ) |>
  ungroup()

# Wide table: one row per month, one column per series. The series mix dollars,
# percents, thousands of workers and index points, so they are never plotted raw
# on one axis (Chart 2 re-indexes them, Chart 4 uses one unit only).
ts_wide <- ts_raw |>
  select(date, metric, value) |>
  pivot_wider(names_from = metric, values_from = value) |>
  arrange(date)

# Real wage reference month: the latest month in the file (Dec 2025)
cpi_base_date <- max(ts_wide$date)
cpi_base      <- ts_wide$CPI_All_Items[ts_wide$date == cpi_base_date]
stopifnot(!is.na(cpi_base))

ts_wide <- ts_wide |>
  mutate(
    year             = year(date),
    # hourly pay in constant Dec 2025 dollars (NA in Oct 2025 because CPI is NA)
    Real_Wage        = Avg_Hourly_Earnings_Private * cpi_base / CPI_All_Items,
    real_wage_yoy    = 100 * (Real_Wage / lag(Real_Wage, 12) - 1),
    # voluntary quits per layoff: a measure of worker bargaining power
    quits_to_layoffs = JOLTS_Quits_k / JOLTS_Layoffs_Discharges_k
  )

# ---- QCEW county file (bls_qcew_county.csv) ----------------------------------
# One filter per step, so the audit table on Tab 1 can count the rows each removes.
qcew_step1 <- qcew_raw   |> filter(industry_label != "Total_All_Industries")   # industry_code 10
qcew_step2 <- qcew_step1 |> filter(!str_detect(area_fips, "(000|999)$"))       # statewide / unknown-county rows
qcew_step3 <- qcew_step2 |> filter(str_sub(area_fips, 1, 2) <= "56")           # 50 states + DC only
qcew_step4 <- qcew_step3 |>                                                    # guard for ratios and logs
  filter(annual_avg_wkly_wage > 0, annual_avg_estabs > 0,
         annual_avg_emplvl > 0, total_annual_wages > 0)

# The Total_All_Industries rows (all industries, all ownerships) are not analyzed,
# but they rank counties by overall size: big_county = the 100 largest.
qcew_total <- qcew_raw |>
  filter(industry_label == "Total_All_Industries",
         !str_detect(area_fips, "(000|999)$"),
         str_sub(area_fips, 1, 2) <= "56")
big_county_fips <- qcew_total |>
  slice_max(annual_avg_emplvl, n = 100, with_ties = FALSE) |>
  pull(area_fips)

# County names for readable insights (lookup table shipped with the usmap package)
county_names <- usmap::fips_info(unique(qcew_step4$area_fips)) |>
  as_tibble() |>
  select(area_fips = fips, county_name = county)

qcew_clean <- qcew_step4 |>
  mutate(
    state_fips        = str_sub(area_fips, 1, 2),
    industry          = str_replace_all(industry_label, "_", " "),   # readable label
    workers_per_estab = annual_avg_emplvl / annual_avg_estabs,       # average workplace size
    big_county        = area_fips %in% big_county_fips
  ) |>
  left_join(state_lookup, by = "state_fips") |>
  left_join(county_names, by = "area_fips") |>
  mutate(county_label = paste0(county_name, ", ", state_abbr))
# Note: qtr is the letter "A" (annual average) and stays text. Counties whose value
# BLS keeps confidential are simply absent from the file (there is no flag column),
# which is why each industry has a different number of counties.

# ---- Upper-tail outlier check: the same county-industry cell one year earlier ----
# A weekly wage that is several times last year's value for the same county and
# industry is far more likely a reporting anomaly or a one-off payment than a real
# raise (a normal year-over-year change is a few percent). Such rows are FLAGGED,
# not deleted: they stay in the charts and in the regression, are named in the text,
# and are left out of "highest-paying county" lists.
anomaly_ratio <- 3     # flag: 2024 weekly wage more than 3 times the 2023 value
qcew_prior_year <- qcew_2023_raw |>
  distinct(area_fips, industry_label, .keep_all = TRUE) |>
  transmute(area_fips, industry_label,
            wkly_wage_2023 = annual_avg_wkly_wage,
            emplvl_2023    = annual_avg_emplvl)

qcew_clean <- qcew_clean |>
  left_join(qcew_prior_year, by = c("area_fips", "industry_label")) |>
  mutate(
    wage_vs_2023 = annual_avg_wkly_wage / wkly_wage_2023,
    # compared only where both years have 50+ workers, so tiny noisy cells are not flagged
    comparable   = !is.na(wage_vs_2023) & annual_avg_emplvl >= 50 & emplvl_2023 >= 50,
    wage_anomaly = comparable & wage_vs_2023 > anomaly_ratio
  )
wage_anomalies <- qcew_clean |> filter(wage_anomaly) |> arrange(desc(wage_vs_2023))

# "Montgomery County, IL ($8,024, 21 times its 2023 value)" for each flagged row
anomaly_text <- function(rows) {
  and_list(sprintf("%s (%s, %s times its 2023 value)", rows$county_label,
                   usd(rows$annual_avg_wkly_wage), formatC(rows$wage_vs_2023, format = "f", digits = 1)))
}

# ---- Official BLS national rows (bls_qcew_us000.csv) -------------------------
us000 <- us000_raw |>
  transmute(industry_label,
            us000_wkly_wage = annual_avg_wkly_wage,
            us000_emplvl    = annual_avg_emplvl)

# ---- Task 3: typical county (unweighted median) vs. typical worker (weighted) --
# For any set of county rows: the unweighted median gives every county one vote,
# the employment-weighted average gives every worker one vote.
wage_summary <- function(df) {
  df |>
    group_by(industry_label, industry) |>
    summarise(
      n_counties    = n(),
      county_median = median(annual_avg_wkly_wage),
      weighted_avg  = sum(total_annual_wages) / (52 * sum(annual_avg_emplvl)),
      employment    = sum(annual_avg_emplvl),
      top100_share  = 100 * sum(annual_avg_emplvl[big_county]) / sum(annual_avg_emplvl),
      .groups = "drop"
    ) |>
    mutate(gap_pct = 100 * (weighted_avg / county_median - 1))
}

# The Task 3 table uses ALL cleaned rows (no employment floor) so that it can be
# checked against BLS's official national (US000) figures.
task3_tbl <- wage_summary(qcew_clean) |>
  left_join(us000, by = "industry_label") |>
  mutate(
    vs_us000_pct = 100 * (weighted_avg / us000_wkly_wage - 1),   # our figure vs. BLS's
    coverage_pct = 100 * employment / us000_emplvl               # share of national jobs in our file
  ) |>
  arrange(desc(gap_pct))

# Share of all U.S. employment (Total rows) located in the 100 largest counties
top100_total_share <- 100 * sum(qcew_total$annual_avg_emplvl[qcew_total$area_fips %in% big_county_fips]) /
  sum(qcew_total$annual_avg_emplvl)

# ---- Audit tables shown on Tab 1 (all counts computed, none typed in) --------
audit_tbl <- tibble(
  Dataset = c(
    rep("bls_timeseries.csv", 3),
    rep("bls_qcew_county.csv", 7),
    "bls_qcew_us000.csv",
    "bls_qcew_county_2023.csv",
    "bls_oews_*.csv"
  ),
  `Audit check / cleaning step` = c(
    sprintf("Raw file: %d monthly series x %d months (long format: dollars, %%, thousands, index points)",
            n_distinct(ts_raw$metric), n_distinct(ts_raw$date)),
    sprintf("Missing values: %d, all on %s (%d CPI series, %d unemployment series; footnote: lapse in appropriations). Kept as NA rows so lag(value, 12) stays aligned; NAs are filtered only after YoY/MoM are computed",
            nrow(ts_na), paste(unique(ts_na$date), collapse = ", "),
            sum(str_starts(ts_na$metric, "CPI")), sum(str_starts(ts_na$metric, "Unemployment"))),
    sprintf("Pivot to wide (one row per month), add Real_Wage and quits_to_layoffs; %d months have a Real_Wage",
            sum(!is.na(ts_wide$Real_Wage))),
    sprintf("Raw file; area_fips read as text so %s rows keep their leading zero",
            comma(sum(str_starts(qcew_raw$area_fips, "0")))),
    "Drop Total_All_Industries (industry_code 10); kept aside only to rank county size",
    "Drop non-county rows whose area_fips ends in 000 or 999 (regex \"(000|999)$\")",
    "Drop territories (state FIPS above 56: Puerto Rico, Virgin Islands)",
    "Drop rows with a non-positive wage, establishment count or employment",
    sprintf("Clean file: %s counties x %d industries. %s rows have fewer than 50 workers: kept (the regression uses them) but hidden in county charts by the employment slider",
            comma(n_distinct(qcew_clean$area_fips)), n_distinct(qcew_clean$industry),
            comma(sum(qcew_clean$annual_avg_emplvl < 50))),
    sprintf("Upper-tail outlier check against the 2023 file: of %s county-industry cells with 50+ workers in both years, %d have a 2024 weekly wage more than %d times their 2023 value (largest jump: %s in %s, %s vs. %s in 2023). Flagged, not removed: named in the text and left out of highest-paying county lists",
            comma(sum(qcew_clean$comparable)), nrow(wage_anomalies), anomaly_ratio,
            wage_anomalies$industry[1], wage_anomalies$county_label[1],
            usd(wage_anomalies$annual_avg_wkly_wage[1]), usd(wage_anomalies$wkly_wage_2023[1])),
    "Official national (US000) private-sector rows, one per industry; used only to verify Task 3",
    "Same county file one year earlier; used only for the outlier check above",
    "Not used in this project, so the OEWS issues (suppressed and top-coded wages, o_group double-counting) do not apply"
  ),
  `Rows removed` = c(
    "-", "0", "-",
    "-",
    comma(nrow(qcew_raw)   - nrow(qcew_step1)),
    comma(nrow(qcew_step1) - nrow(qcew_step2)),
    comma(nrow(qcew_step2) - nrow(qcew_step3)),
    comma(nrow(qcew_step3) - nrow(qcew_step4)),
    "-",
    "0",
    "-",
    "-",
    "-"
  ),
  `Rows left` = c(
    comma(nrow(ts_raw)), comma(nrow(ts_long)), comma(nrow(ts_wide)),
    comma(nrow(qcew_raw)), comma(nrow(qcew_step1)), comma(nrow(qcew_step2)),
    comma(nrow(qcew_step3)), comma(nrow(qcew_step4)), comma(nrow(qcew_clean)), comma(nrow(qcew_clean)),
    comma(nrow(us000)), comma(nrow(qcew_2023_raw)), "-"
  )
)

# Counties reporting per industry: confidential county-industry cells are absent
coverage_tbl <- qcew_clean |>
  group_by(Industry = industry) |>
  summarise(
    counties = n(),
    small    = sum(annual_avg_emplvl < 50),
    .groups  = "drop"
  ) |>
  arrange(desc(counties)) |>
  transmute(
    Industry,
    `Counties reporting`     = comma(counties),
    `Share of all counties`  = pct(100 * counties / n_distinct(qcew_total$area_fips), 0),
    `Rows under 50 workers`  = comma(small)
  )

first_month <- ts_wide |> slice_min(date, n = 1)
last_month  <- ts_wide |> slice_max(date, n = 1)
q2l_peak    <- ts_wide |> slice_max(quits_to_layoffs, n = 1, with_ties = FALSE)
q2l_2019    <- mean(ts_wide$quits_to_layoffs[ts_wide$year == 2019])
real_wage_growth <- 100 * (last_month$Real_Wage / first_month$Real_Wage - 1)

features_tbl <- tibble(
  Feature = c("Real_Wage", "yoy_pct, mom_pct", "quits_to_layoffs", "workers_per_estab",
              "state_abbr, region", "big_county", "industry"),
  Formula = c(
    sprintf("Avg_Hourly_Earnings_Private x CPI_All_Items(%s) / CPI_All_Items", fmt_month(cpi_base_date)),
    "100 x (value / lag(value, 12) - 1); lag 1 for month-over-month",
    "JOLTS_Quits_k / JOLTS_Layoffs_Discharges_k",
    "annual_avg_emplvl / annual_avg_estabs",
    "str_sub(area_fips, 1, 2) joined to state_lookup",
    "TRUE for the 100 counties with the most total employment",
    "str_replace_all(industry_label, \"_\", \" \")"
  ),
  `What it measures` = c(
    sprintf("Hourly pay in constant %s dollars (purchasing power)", fmt_month(cpi_base_date)),
    "Growth vs. the same month one year (or one month) earlier",
    "Worker bargaining power: voluntary quits per layoff",
    "Average workplace size in a county and industry",
    "State and Census region of each county",
    "Whether a county is one of the largest job markets",
    "Readable industry name for labels and menus"
  ),
  `In our data` = c(
    sprintf("%s (%s) to %s (%s)", usd(first_month$Real_Wage, 0.01), fmt_month(first_month$date),
            usd(last_month$Real_Wage, 0.01), fmt_month(last_month$date)),
    sprintf("%d of %s YoY values are NA (first 12 months of each series, plus Oct 2025)",
            sum(is.na(ts_long$yoy_pct)), comma(nrow(ts_long))),
    sprintf("Peak %.2f in %s; 2019 average %.2f", q2l_peak$quits_to_layoffs, fmt_month(q2l_peak$date), q2l_2019),
    sprintf("Median %.1f workers; 99th percentile %.0f",
            median(qcew_clean$workers_per_estab), quantile(qcew_clean$workers_per_estab, 0.99)),
    sprintf("%d state-level areas (states and DC) in %d Census regions", n_distinct(qcew_clean$state_abbr), n_distinct(qcew_clean$region)),
    sprintf("%d counties hold %s of all U.S. jobs", length(big_county_fips), pct(top100_total_share, 0)),
    sprintf("%d private industries", n_distinct(qcew_clean$industry))
  ),
  `Used in` = c("Q1, Chart 2, t-test", "Chart 3", "Q3, Chart 3, KPI", "Regression, predictor",
                "Chart 5 filter, Chart 6", "Q5, Task 3 table", "All charts")
)
# --- END STEP 1b -------------------------------------------------------------

# Dropdown choices come from the cleaned data
filter_choices <- sort(unique(qcew_clean$industry))
state_choices  <- sort(unique(qcew_clean$state_abbr))

# ==============================================================================
# STEP 2: STATISTICAL HYPOTHESIS TESTS (Task 5A)
# ==============================================================================
# Note: linear regression model building (lm()) goes LAST, in STEP 7 at the
# bottom of server(), after the EDA charts.
#
# Primary test (Q1): Welch two-sample t-test on monthly real hourly wages.
#   H0: mean real wage in 2021-2025 = mean real wage in 2015-2019
#   H1: the two means differ
# 2020 is excluded: real pay spiked in spring 2020 only because millions of
# low-paid workers lost their jobs, which raised the average without any raise.
# Oct 2025 drops out on its own because CPI (and so Real_Wage) is NA.
test_data <- ts_wide |>
  filter(year != 2020, !is.na(Real_Wage)) |>
  mutate(era = factor(if_else(year <= 2019, "2015-2019", "2021-2025"),
                      levels = c("2021-2025", "2015-2019")))   # difference = later minus earlier

my_test         <- t.test(Real_Wage ~ era, data = test_data)   # Welch (unequal variances) by default
my_test_summary <- broom::tidy(my_test)

# Robustness check: monthly values are autocorrelated, so 119 months are not 119
# independent observations and the p-value above is too optimistic. Repeat the
# test on yearly averages (5 years per era).
test_data_annual <- test_data |>
  group_by(era, year) |>
  summarise(Real_Wage = mean(Real_Wage), .groups = "drop")
my_test_annual         <- t.test(Real_Wage ~ era, data = test_data_annual)
my_test_annual_summary <- broom::tidy(my_test_annual)

# Secondary test (Q3): Pearson correlation between job openings and unemployment.
#   H0: no linear association (rho = 0);  H1: rho is not 0
cor_all  <- cor.test(~ JOLTS_Job_Openings_k + Unemployment_Rate_Pct, data = ts_wide)
cor_post <- cor.test(~ JOLTS_Job_Openings_k + Unemployment_Rate_Pct, data = filter(ts_wide, year >= 2021))

# Robustness check, for the same reason as above: both series move slowly, so
# each month is almost a copy of the month before and the monthly p-value is too
# optimistic. Repeat the test with one value per year.
cor_data_annual <- ts_wide |>
  group_by(year) |>
  summarise(JOLTS_Job_Openings_k  = mean(JOLTS_Job_Openings_k, na.rm = TRUE),
            Unemployment_Rate_Pct = mean(Unemployment_Rate_Pct, na.rm = TRUE),
            .groups = "drop")
cor_annual <- cor.test(~ JOLTS_Job_Openings_k + Unemployment_Rate_Pct, data = cor_data_annual)

cor_all_summary    <- broom::tidy(cor_all)
cor_annual_summary <- broom::tidy(cor_annual)
cor_post_summary   <- broom::tidy(cor_post)

# How slowly the two series move: correlation between each month and the month before
month_to_month <- function(x) cor(x[-1], x[-length(x)], use = "complete.obs")
openings_persistence     <- month_to_month(ts_wide$JOLTS_Job_Openings_k)
unemployment_persistence <- month_to_month(ts_wide$Unemployment_Rate_Pct)

decision    <- function(p) if_else(p < 0.05, "Reject H0", "Fail to reject H0")
lower_first <- function(x) paste0(tolower(str_sub(x, 1, 1)), str_sub(x, 2))

# One table row per correlation test
cor_row <- function(test_name, variables, summary, unit) {
  tibble(
    Test                       = test_name,
    `Groups / variables`       = variables,
    `Sample size`              = sprintf("%d %s", as.integer(summary$parameter + 2), unit),
    Estimate                   = sprintf("r = %.2f (95%% CI %.2f to %.2f)", summary$estimate, summary$conf.low, summary$conf.high),
    `Test statistic`           = sprintf("t = %.2f, df = %d", summary$statistic, as.integer(summary$parameter)),
    `p-value`                  = fmt_p(summary$p.value),
    `Decision at alpha = 0.05` = decision(summary$p.value)
  )
}
# One table row per t-test
ttest_row <- function(test_name, variables, sample_size, summary) {
  tibble(
    Test                       = test_name,
    `Groups / variables`       = variables,
    `Sample size`              = sample_size,
    Estimate                   = sprintf("Difference %s/hour (95%% CI %s to %s)", usd(summary$estimate, 0.01),
                                         usd(summary$conf.low, 0.01), usd(summary$conf.high, 0.01)),
    `Test statistic`           = sprintf("t = %.2f, df = %.1f", summary$statistic, summary$parameter),
    `p-value`                  = fmt_p(summary$p.value),
    `Decision at alpha = 0.05` = decision(summary$p.value)
  )
}

hypothesis_tbl <- bind_rows(
  ttest_row("Welch two-sample t-test (primary, Q1)",
            "Monthly real hourly wage, 2021-2025 vs. 2015-2019 (2020 excluded)",
            sprintf("%d vs. %d months", sum(test_data$era == "2021-2025"), sum(test_data$era == "2015-2019")),
            my_test_summary),
  ttest_row("Welch t-test on yearly averages (robustness check)",
            "Yearly average real hourly wage, 2021-2025 vs. 2015-2019",
            sprintf("%d vs. %d years", sum(test_data_annual$era == "2021-2025"), sum(test_data_annual$era == "2015-2019")),
            my_test_annual_summary),
  cor_row("Pearson correlation test (Q3), all months",
          "Job openings vs. unemployment rate", cor_all_summary, "months"),
  cor_row("Pearson correlation on yearly averages (robustness check)",
          "Yearly average job openings vs. yearly average unemployment rate", cor_annual_summary, "years"),
  cor_row("Pearson correlation test (Q3), 2021 onward",
          "Job openings vs. unemployment rate", cor_post_summary, "months")
)
# --- END STEP 2 --------------------------------------------------------------

# ==============================================================================
# STEP 2b: CHART & INSIGHT HELPERS (Task 3 + Task 4)
# ==============================================================================
# One plot_chart_N() and one insight_chart_N() per chart. Each takes the current
# values of the Shiny controls and returns a ggplot (or the sentence shown under
# it, with every number computed from the same data). server() below only
# connects inputs to these functions.

# County rows at or above the sidebar's employment floor (Charts 1, 5, 6)
apply_floor <- function(min_emp) qcew_clean |> filter(annual_avg_emplvl >= min_emp)

floor_text <- function(min_emp) {
  if (min_emp <= 0) "all reporting counties" else sprintf("counties with at least %s workers in the industry", comma(min_emp))
}

wage_breaks <- c(100, 250, 500, 1000, 2000, 4000, 8000)
wage_labels <- label_dollar(accuracy = 1)   # "$1,000", not "$1,000.00"

# ---- Chart 1: violin + boxplot + weighted-average marker (Task 3, Q4, Q5) ----
plot_chart_1 <- function(df, min_emp = 50, log_scale = TRUE, highlight = NULL, width_px = 900) {
  if (nrow(df) == 0) return(placeholder_plot("No county meets this employment floor. Lower the slider."))

  stats <- wage_summary(df) |> arrange(gap_pct)                 # widest gap ends up on top
  df    <- df    |> mutate(industry = factor(industry, levels = stats$industry),
                           selected = industry %in% highlight)
  stats <- stats |> mutate(industry = factor(industry, levels = industry))

  p <- ggplot(df, aes(x = annual_avg_wkly_wage, y = industry)) +
    geom_violin(aes(fill = selected), color = NA, scale = "width", width = 0.9) +
    geom_boxplot(width = 0.12, outlier.shape = NA, fill = "white", color = col_ink, linewidth = 0.35) +
    geom_point(
      data = stats,
      aes(x = weighted_avg, shape = "Employment-weighted average (typical worker)"),
      size = 3.2, fill = col_orange, color = col_ink, stroke = 0.5
    ) +
    scale_fill_manual(values = c(`TRUE` = col_blue, `FALSE` = col_muted), guide = "none") +
    scale_shape_manual(values = 23, name = NULL)

  note <- NULL
  if (log_scale) {
    p <- p + scale_x_log10(breaks = wage_breaks, labels = wage_labels)
    x_title <- "Average weekly wage per worker (US$, log scale)"
  } else {
    # Linear axis: stop at the 99.5th percentile so a few extreme counties do not flatten every violin
    x_max <- 1.05 * max(quantile(df$annual_avg_wkly_wage, 0.995), stats$weighted_avg)
    p <- p + scale_x_continuous(labels = wage_labels) + coord_cartesian(xlim = c(0, x_max))
    x_title <- "Average weekly wage per worker (US$)"
    note <- sprintf("%d values above %s lie beyond the axis.", sum(df$annual_avg_wkly_wage > x_max), usd(x_max))
  }

  p +
    labs(x = x_title, y = "Industry (private sector)") +
    theme_bls() +
    bls_labs(
      title    = "Typical county vs. typical worker: weekly wages by industry",
      subtitle = sprintf(
        "County-level average weekly wages in 2024, %s (%s values). White box = quartiles and median county (typical county); orange diamond = employment-weighted average (typical worker). Sorted by the gap between the two; blue = industry selected in the sidebar.",
        floor_text(min_emp), comma(nrow(df))),
      width_px = width_px, source_detail = "QCEW, 2024 annual averages, private sector", note = note
    )
}

insight_chart_1 <- function(df, min_emp, highlight) {
  if (nrow(df) == 0) return("No county meets this employment floor. Lower the slider to see the distributions.")
  stats   <- wage_summary(df) |> arrange(desc(gap_pct))
  top     <- stats[1, ]
  bottom  <- stats[nrow(stats), ]
  top_all <- task3_tbl |> filter(industry == top$industry)
  sel     <- stats     |> filter(industry == highlight)
  sel_all <- task3_tbl |> filter(industry == highlight)

  txt <- sprintf(
    "<b>%s</b> has the widest gap: its median county pays %s a week, but its average worker earns %s (%s).",
    top$industry, usd(top$county_median), usd(top$weighted_avg), pct_sign(top$gap_pct, 0))
  # Only claim "jobs sit in the big counties" when the data say so
  txt <- paste(txt, if (top_all$top100_share > top100_total_share + 10) {
    sprintf("The diamond sits far to the right of the box because the jobs are not where most counties are: the 100 largest counties hold %s of %s jobs, compared with %s of all U.S. jobs.",
            pct(top_all$top100_share, 0), top$industry, pct(top100_total_share, 0))
  } else {
    sprintf("The 100 largest counties hold %s of its jobs (%s of all U.S. jobs), so the gap comes from a few very high-wage counties rather than from big cities.",
            pct(top_all$top100_share, 0), pct(top100_total_share, 0))
  })
  txt <- paste(txt, sprintf("The gap is smallest in %s (%s), where pay is similar wherever people work.",
                            bottom$industry, pct_sign(bottom$gap_pct, 0)))

  if (nrow(sel) == 1 && min_emp > 0) {
    txt <- paste(txt, sprintf(
      "<b>Effect of the floor</b> on the selected industry (%s): %s of its %s reporting counties have at least %s workers. Dropping the smaller ones moves the median county from %s to %s (%s) and the average worker from %s to %s (%s), so the gap changes from %s to %s. The table below uses every county.",
      highlight, comma(sel$n_counties), comma(sel_all$n_counties), comma(min_emp),
      usd(sel_all$county_median), usd(sel$county_median), pct_sign(100 * (sel$county_median / sel_all$county_median - 1)),
      usd(sel_all$weighted_avg),  usd(sel$weighted_avg),  pct_sign(100 * (sel$weighted_avg / sel_all$weighted_avg - 1)),
      pct_sign(sel_all$gap_pct, 0), pct_sign(sel$gap_pct, 0)
    ))
  } else if (nrow(sel) == 1) {
    txt <- paste(txt, sprintf("Selected industry (%s): median county %s, average worker %s (%s), all %s reporting counties included.",
                              highlight, usd(sel$county_median), usd(sel$weighted_avg), pct_sign(sel$gap_pct, 0), comma(sel$n_counties)))
  }
  txt
}

# ---- Chart 2: indexed multi-series line chart (Q1, Q2) -----------------------
ts_series_choices <- c(
  "Average hourly earnings (private)" = "Avg_Hourly_Earnings_Private",
  "CPI: All items"                    = "CPI_All_Items",
  "CPI: Shelter"                      = "CPI_Shelter",
  "CPI: Food"                         = "CPI_Food",
  "CPI: Energy"                       = "CPI_Energy"
)
# Each series keeps its color no matter which other series are switched on
ts_series_colors <- setNames(c(col_blue, col_green, col_aqua, col_yellow, col_red), names(ts_series_choices))
ts_series_widths <- setNames(c(1.6, 0.9, 0.9, 0.9, 0.9), names(ts_series_choices))   # pay is the thick line

# Re-index the chosen series to 100 at the first month of the window.
# wage_mode = "real" first divides every series by the all-items CPI.
index_window <- function(window, series, wage_mode = "nominal") {
  window <- floor_date(as.Date(window), "month")
  if (length(series) == 0) return(NULL)
  d <- ts_wide |>
    filter(date >= window[1], date <= window[2]) |>
    mutate(deflator = CPI_All_Items) |>
    select(date, deflator, all_of(series))
  # Keep only months where every plotted series (and the CPI) was published
  complete <- d |> filter(if_all(everything(), ~ !is.na(.x)))
  if (nrow(complete) < 2) return(NULL)

  long <- complete |>
    pivot_longer(all_of(series), names_to = "metric", values_to = "value") |>
    mutate(value = if (wage_mode == "real") value / deflator else value) |>
    group_by(metric) |>
    arrange(date, .by_group = TRUE) |>
    mutate(index = 100 * value / first(value)) |>
    ungroup() |>
    mutate(series = factor(names(ts_series_choices)[match(metric, ts_series_choices)],
                           levels = names(ts_series_choices)))

  list(data = long, base_date = min(complete$date), end_date = max(complete$date),
       skipped = setdiff(d$date, complete$date) |> as.Date(origin = "1970-01-01"))
}

plot_chart_2 <- function(window, series, wage_mode = "nominal", width_px = 900) {
  idx <- index_window(window, series, wage_mode)
  if (is.null(idx)) return(placeholder_plot("Select at least one series and a window of two or more months."))

  # Year labels when every tick is a January, month labels otherwise (never locale-dependent)
  date_labels <- function(x) if (all(month(x) == 1, na.rm = TRUE)) as.character(year(x)) else fmt_month(x)
  n_rows  <- legend_rows(levels(droplevels(idx$data$series)), width_px)
  y_title <- sprintf("Index (%s = 100)", fmt_month(idx$base_date))

  if (wage_mode == "real") {
    title    <- sprintf("After inflation: pay and prices relative to overall CPI since %s", fmt_month(idx$base_date))
    subtitle <- sprintf("Every series is divided by the all-items CPI, then set to 100 in %s. Above 100 = grew faster than overall prices; the thick pay line is the real wage.", fmt_month(idx$base_date))
  } else {
    title    <- sprintf("Paychecks vs. prices: growth since %s", fmt_month(idx$base_date))
    subtitle <- sprintf("Every series is set to 100 in %s, so a line at 130 has grown 30%%. A price line above the thick pay line means that cost rose faster than hourly earnings.", fmt_month(idx$base_date))
  }
  note <- if (length(idx$skipped) > 0) {
    sprintf("%s omitted: CPI was not published (2025 lapse in appropriations).", and_list(fmt_month(idx$skipped)))
  }

  ggplot(idx$data, aes(x = date, y = index, color = series, linewidth = series)) +
    geom_hline(yintercept = 100, color = "#9aa5b1", linewidth = 0.4) +
    geom_line() +
    scale_color_manual(values = ts_series_colors, name = NULL) +
    scale_linewidth_manual(values = ts_series_widths, name = NULL) +
    scale_x_date(breaks = breaks_pretty(n = max(3, min(7, floor(width_px / 120)))), labels = date_labels) +
    scale_y_continuous(labels = label_number(accuracy = 1)) +
    guides(color = guide_legend(nrow = n_rows, byrow = TRUE), linewidth = guide_legend(nrow = n_rows, byrow = TRUE)) +
    labs(x = "Month", y = y_title) +
    theme_bls() +
    bls_labs(title, subtitle, width_px = width_px,
             source_detail = "CES average hourly earnings; CPI-U, seasonally adjusted", note = note)
}

# Percent growth of pay, each CPI series and the real wage between two months
growth_between <- function(start, end) {
  cols <- c(unname(ts_series_choices), "Real_Wage")
  a <- ts_wide |> filter(date == as.Date(start))
  b <- ts_wide |> filter(date == as.Date(end))
  100 * (unlist(b[cols]) / unlist(a[cols]) - 1)
}

cost_names <- c(CPI_Shelter = "shelter", CPI_Food = "food", CPI_Energy = "energy")

# "shelter (+53.2%) rose faster than pay; food (+40.0%) and energy (+42.9%) rose more slowly"
compare_costs_to_pay <- function(g, costs = names(cost_names)) {
  pay    <- g[["Avg_Hourly_Earnings_Private"]]
  label  <- sprintf("%s (%s)", cost_names[costs], pct_sign(g[costs]))
  diff   <- g[costs] - pay
  faster <- label[diff > 0.5]
  same   <- label[abs(diff) <= 0.5]
  slower <- label[diff < -0.5]
  parts <- c(
    if (length(faster) > 0) paste(and_list(faster), "rose faster than pay"),
    if (length(same)   > 0) paste(and_list(same), "roughly matched pay"),
    if (length(slower) > 0) paste(and_list(slower), "rose more slowly")
  )
  paste(parts, collapse = "; ")
}

insight_chart_2 <- function(window, series, wage_mode = "nominal") {
  idx <- index_window(window, series, wage_mode)
  if (is.null(idx)) return("Select at least one series and a window of two or more months.")
  g      <- growth_between(idx$base_date, idx$end_date)
  from   <- fmt_month(idx$base_date)
  to     <- fmt_month(idx$end_date)
  pay    <- ts_wide |> filter(date %in% c(idx$base_date, idx$end_date)) |> pull(Avg_Hourly_Earnings_Private)
  costs  <- intersect(names(cost_names), series)
  real_g <- g[["Real_Wage"]]

  txt <- sprintf("From %s to %s, average hourly earnings rose %s (%s to %s) while overall prices rose %s, so an hour of work buys <b>%s %s</b> than at the start of the window.",
                 from, to, pct(g[["Avg_Hourly_Earnings_Private"]]), usd(pay[1], 0.01), usd(pay[2], 0.01),
                 pct(g[["CPI_All_Items"]]), pct(abs(real_g)), if (real_g >= 0) "more" else "less")
  if (length(costs) > 0) {
    txt <- paste0(txt, " In this window, ", compare_costs_to_pay(g, costs), ".")
  }

  # Q2: the same comparison from fixed starting points (computed, not typed in)
  last_date <- max(ts_wide$date)
  g15 <- growth_between("2015-01-01", last_date)
  g20 <- growth_between("2020-01-01", last_date)
  g21 <- growth_between("2021-01-01", "2022-06-01")
  paste0(
    txt,
    sprintf(" <b>The answer depends on the starting month.</b> Since Jan 2015 (pay %s): %s. Since Jan 2020 (pay %s): %s. In the Jan 2021 to Jun 2022 inflation burst, energy rose %s and real pay fell %s. Drag the time window to check.",
            pct_sign(g15[["Avg_Hourly_Earnings_Private"]]), compare_costs_to_pay(g15),
            pct_sign(g20[["Avg_Hourly_Earnings_Private"]]), compare_costs_to_pay(g20),
            pct(g21[["CPI_Energy"]]), pct(abs(g21[["Real_Wage"]])))
  )
}

# ---- Chart 3: calendar heatmap, year x month (Q1, Q3) ------------------------
heat_info <- tribble(
  ~key,            ~label,                                        ~legend,             ~title,                                                  ~source,                                          ~skip_first_year, ~digits, ~unit,
  "unemp",         "Unemployment rate (%)",                       "Rate (%)",          "Unemployment rate by month",                            "Current Population Survey, seasonally adjusted", FALSE,            1,       "%",
  "cpi_mom",       "CPI all items: month-over-month change (%)",  "Change (%)",        "Monthly change in consumer prices (CPI, all items)",    "CPI-U, seasonally adjusted",                     FALSE,            1,       "%",
  "cpi_yoy",       "CPI all items: year-over-year change (%)",    "Change (%)",        "12-month inflation rate (CPI, all items)",              "CPI-U, seasonally adjusted",                     TRUE,             1,       "%",
  "real_wage_yoy", "Real hourly wage: year-over-year change (%)", "Change (%)",        "12-month change in real hourly pay",                    "CES average hourly earnings deflated by CPI-U",  TRUE,             1,       "%",
  "q2l",           "Quits-to-layoffs ratio",                      "Quits per\nlayoff", "Quits per layoff: how freely workers leave their jobs", "JOLTS, total nonfarm, seasonally adjusted",      FALSE,            2,       ""
)
heat_choices <- setNames(heat_info$key, heat_info$label)

heat_data <- bind_rows(
  ts_long |> filter(metric == "Unemployment_Rate_Pct") |> transmute(date, key = "unemp",   value),
  ts_long |> filter(metric == "CPI_All_Items")         |> transmute(date, key = "cpi_mom", value = mom_pct),
  ts_long |> filter(metric == "CPI_All_Items")         |> transmute(date, key = "cpi_yoy", value = yoy_pct),
  ts_wide |> transmute(date, key = "real_wage_yoy", value = real_wage_yoy),
  ts_wide |> transmute(date, key = "q2l",           value = quits_to_layoffs)
) |>
  # month(label = TRUE) gives an ordered factor Jan < Feb < ... < Dec, so the columns stay in
  # calendar order instead of alphabetical order; locale = "C" keeps the labels in English
  mutate(year  = year(date),
         month = month(date, label = TRUE, abbr = TRUE, locale = "C"))

# Rows for one metric. YoY metrics have no value in the first year, so that year is not drawn.
heat_metric_data <- function(metric_key) {
  info <- heat_info |> filter(key == metric_key)
  d    <- heat_data |> filter(key == metric_key)
  if (info$skip_first_year) d <- d |> filter(year > min(year))
  d
}

plot_chart_3 <- function(metric_key = "unemp", width_px = 900) {
  info     <- heat_info |> filter(key == metric_key)
  d        <- heat_metric_data(metric_key)
  na_cells <- d |> filter(is.na(value))     # filtered AFTER the lag-based changes were computed

  p <- ggplot(d, aes(x = month, y = factor(year), fill = value)) +
    geom_tile(color = "white", linewidth = 0.8) +
    scale_fill_viridis_c(na.value = "#dfe5ec", name = info$legend) +
    scale_x_discrete(expand = c(0, 0)) +
    scale_y_discrete(limits = rev, expand = c(0, 0)) +
    labs(x = "Month", y = "Year") +
    theme_bls() +
    theme(legend.position = "right", panel.grid = element_blank())

  note <- NULL
  if (nrow(na_cells) > 0) {
    p <- p + geom_text(data = na_cells, label = "n/a", size = 2.8, color = "#4a5568")
    note <- if (nrow(na_cells) == 1) {
      sprintf("Grey (n/a): %s was never published (2025 lapse in appropriations).", fmt_month(na_cells$date))
    } else {
      sprintf("Grey (n/a): %s. Oct 2025 was never published (2025 lapse in appropriations), and a monthly change needs the month before it.",
              and_list(fmt_month(na_cells$date)))
    }
  }

  p + bls_labs(
    title    = info$title,
    subtitle = sprintf("%s for every month, %d to %d. Each row is a year and each column a calendar month; brighter = higher.",
                       info$label, min(d$year), max(d$year)),
    width_px = width_px, source_detail = info$source, note = note
  )
}

insight_chart_3 <- function(metric_key) {
  info <- heat_info |> filter(key == metric_key)
  d    <- heat_metric_data(metric_key) |> filter(!is.na(value)) |> arrange(date)
  val  <- function(x) paste0(formatC(x, format = "f", digits = info$digits), info$unit)
  hi   <- d |> slice_max(value, n = 1, with_ties = FALSE)
  lo   <- d |> slice_min(value, n = 1, with_ties = FALSE)
  last <- d |> slice_max(date,  n = 1)

  base <- sprintf("Highest: <b>%s in %s</b>; lowest: %s in %s; latest: %s in %s.",
                  val(hi$value), fmt_month(hi$date), val(lo$value), fmt_month(lo$date),
                  val(last$value), fmt_month(last$date))

  extra <- switch(
    metric_key,
    unemp = {
      before   <- d |> filter(date == as.Date("2020-02-01"))
      recovery <- d |> filter(date > hi$date, value <= 4) |> slice_min(date, n = 1)
      sprintf("The pandemic shows up as one bright block, not a seasonal pattern: unemployment jumped from %s in Feb 2020 to %s two months later and did not return to 4%% or below until %s. In every other year the columns look alike, because the series is seasonally adjusted.",
              val(before$value), val(hi$value), fmt_month(recovery$date))
    },
    cpi_mom = {
      big   <- d |> filter(value >= 0.5)
      falls <- d |> filter(value < 0) |> count(year, sort = TRUE)
      sprintf("Monthly price jumps of 0.5%% or more happened %d times in %d months, and %d of them fall in 2021-2022: that cluster is the inflation burst. Prices fell in only %d months, most often in %s.",
              nrow(big), nrow(d), sum(big$year %in% 2021:2022), sum(falls$n),
              and_list(sprintf("%d (%d months)", falls$year[1:2], falls$n[1:2])))
    },
    cpi_yoy = {
      run    <- longest_run(d$date, d$value > 5)
      before <- d |> filter(year < year(run$from)) |> slice_max(value, n = 1, with_ties = FALSE)
      sprintf("Inflation stayed above 5%% for %d straight months (%s to %s), the bright band in the lower rows; in all the years before %d its highest reading was %s (%s).",
              run$n, fmt_month(run$from), fmt_month(run$to), year(run$from), val(before$value), fmt_month(before$date))
    },
    real_wage_yoy = {
      run <- longest_run(d$date, d$value < 0)
      sprintf("Real pay shrank for %d straight months (%s to %s): raises were real, but prices rose faster. The bright cells in spring 2020 are not a raise either: low-paid workers lost their jobs, which lifted the average.",
              run$n, fmt_month(run$from), fmt_month(run$to))
    },
    q2l = {
      above <- d |> filter(value >= 3)
      sprintf("The Great Resignation is the bright band: the ratio was 3 or higher in %d months, all between %s and %s, against a 2019 average of %.2f. %s Spring 2020 is the mirror image: layoffs far outnumbered quits.",
              nrow(above), fmt_month(min(above$date)), fmt_month(max(above$date)), q2l_2019,
              if (last$value <= 1.05 * q2l_2019) "The latest value is back at the pre-pandemic level, so the episode is over."
              else "The latest value is still above the pre-pandemic level.")
    }
  )
  paste(base, extra)
}

# ---- Chart 4: grouped bar chart of yearly JOLTS flows (Q3) -------------------
jolts_flows <- c(JOLTS_Hires_k = "Hires", JOLTS_Quits_k = "Quits", JOLTS_Layoffs_Discharges_k = "Layoffs and discharges")

jolts_annual <- ts_long |>
  filter(metric %in% names(jolts_flows)) |>
  mutate(year = year(date),
         flow = factor(jolts_flows[metric], levels = unname(jolts_flows))) |>
  group_by(year, flow) |>
  summarise(avg_millions = mean(value) / 1000, .groups = "drop")   # file is in thousands

# Same numbers, one row per year, for the insight text
jolts_by_year <- ts_wide |>
  group_by(year) |>
  summarise(hires   = mean(JOLTS_Hires_k) / 1000,
            quits   = mean(JOLTS_Quits_k) / 1000,
            layoffs = mean(JOLTS_Layoffs_Discharges_k) / 1000,
            .groups = "drop") |>
  mutate(ratio = quits / layoffs)

plot_chart_4 <- function(years = c(2015, 2025), width_px = 900) {
  d <- jolts_annual |> filter(year >= years[1], year <= years[2])
  ggplot(d, aes(x = factor(year), y = avg_millions, fill = flow)) +
    geom_col(position = position_dodge(width = 0.8), width = 0.72) +
    scale_fill_manual(values = setNames(c(col_blue, col_orange, col_aqua), unname(jolts_flows)), name = NULL) +
    scale_y_continuous(labels = label_number(accuracy = 1, suffix = "M"), expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Year", y = "Workers per month (millions)") +
    theme_bls() +
    theme(panel.grid.major.x = element_blank()) +
    bls_labs(
      title    = "Hires, quits and layoffs in an average month of each year",
      subtitle = "Monthly JOLTS flows averaged within each calendar year. Quits are voluntary, layoffs are not: quits far above layoffs means workers feel free to leave.",
      width_px = width_px, source_detail = "JOLTS, total nonfarm, seasonally adjusted"
    )
}

insight_chart_4 <- function(years = c(2015, 2025)) {
  d       <- jolts_by_year |> filter(year >= years[1], year <= years[2])
  peak_q  <- d |> slice_max(quits, n = 1, with_ties = FALSE)
  peak_h  <- d |> slice_max(hires, n = 1, with_ties = FALSE)
  latest  <- jolts_by_year |> slice_max(year, n = 1)
  ref     <- jolts_by_year |> filter(year == 2019)
  inverted <- d |> filter(layoffs > quits)

  txt <- sprintf("In the years shown, quits peaked in <b>%d at %.1f million a month, %.1f for every layoff</b>, and hiring peaked in %d at %.1f million.",
                 peak_q$year, peak_q$quits, peak_q$ratio, peak_h$year, peak_h$hires)
  if (nrow(inverted) > 0) {
    txt <- paste(txt, sprintf("%s the only year in which layoffs (%.1f million a month) outnumbered quits (%.1f million).",
                              paste(and_list(inverted$year), if (nrow(inverted) == 1) "is" else "are"),
                              inverted$layoffs[1], inverted$quits[1]))
  }
  paste(txt, sprintf("For comparison, in %d quits averaged %.1f million a month (2019: %.1f million; %.1f per layoff against %.1f) and hires %.1f million (2019: %.1f million). %s",
                     latest$year, latest$quits, ref$quits, latest$ratio, ref$ratio, latest$hires, ref$hires,
                     if (latest$quits <= ref$quits && latest$hires <= ref$hires) {
                       "Both are at or below their pre-pandemic levels: the Great Resignation is over, and workers now change jobs less than they did before the pandemic."
                     } else {
                       "Turnover is still above its pre-pandemic level."
                     }))
}

# ---- Chart 5: ridgeline of county wages by state (Q4) ------------------------
min_ridge_counties <- 5   # a density estimate from fewer counties is not meaningful

ridge_data <- function(df, industry_name, states) {
  d      <- df |> filter(industry == industry_name, state_abbr %in% states)
  counts <- d |> count(state_abbr, name = "n_counties")
  keep   <- counts |> filter(n_counties >= min_ridge_counties)
  list(data    = d |> filter(state_abbr %in% keep$state_abbr),
       dropped = setdiff(states, keep$state_abbr))
}

plot_chart_5 <- function(df, industry_name, states, min_emp = 50, log_scale = TRUE, width_px = 900) {
  rd <- ridge_data(df, industry_name, states)
  d  <- rd$data
  if (nrow(d) == 0) {
    return(placeholder_plot(sprintf("Pick states with at least %d reporting counties\n(or lower the employment floor).", min_ridge_counties)))
  }
  stats <- d |>
    group_by(state_abbr) |>
    summarise(n_counties = n(), median_wage = median(annual_avg_wkly_wage), .groups = "drop") |>
    arrange(median_wage)                                           # highest median on top
  d <- d |>
    mutate(state_label = factor(state_abbr, levels = stats$state_abbr,
                                labels = sprintf("%s (%d counties)", stats$state_abbr, stats$n_counties)))

  # One shared kernel bandwidth: the average of each state's rule-of-thumb value, on the plotted scale
  x_plotted <- if (log_scale) log10(d$annual_avg_wkly_wage) else d$annual_avg_wkly_wage
  bandwidth <- mean(tapply(x_plotted, d$state_abbr, bw.nrd0))

  p <- ggplot(d, aes(x = annual_avg_wkly_wage, y = state_label)) +
    geom_density_ridges(
      bandwidth = bandwidth,
      scale = 1.3, rel_min_height = 0.01, fill = col_blue, alpha = 0.55, color = "white",
      quantile_lines = TRUE, quantiles = 2, vline_color = col_ink,
      jittered_points = TRUE, position = position_points_jitter(width = 0, height = 0),
      point_shape = "|", point_size = 2.6, point_alpha = 0.7, point_color = col_ink
    )

  note <- if (length(rd$dropped) > 0) {
    sprintf("Not drawn (fewer than %d reporting counties): %s.", min_ridge_counties, paste(sort(rd$dropped), collapse = ", "))
  }
  if (log_scale) {
    p <- p + scale_x_log10(breaks = wage_breaks, labels = wage_labels)
    x_title <- "Average weekly wage per worker (US$, log scale)"
  } else {
    x_max <- 1.05 * quantile(d$annual_avg_wkly_wage, 0.99)
    p <- p + scale_x_continuous(labels = wage_labels) +
      coord_cartesian(xlim = c(0.9 * min(d$annual_avg_wkly_wage), x_max))
    x_title <- "Average weekly wage per worker (US$)"
    note <- paste(c(note, sprintf("%d values above %s lie beyond the axis.", sum(d$annual_avg_wkly_wage > x_max), usd(x_max))),
                  collapse = " ")
  }

  p +
    scale_y_discrete(expand = expansion(add = c(0.25, 1.5))) +      # head-room for the top ridge
    labs(x = x_title, y = "State (counties shown)") +
    theme_bls() +
    bls_labs(
      title    = sprintf("How unequal are counties within a state? %s", industry_name),
      subtitle = sprintf("Distribution of county-level average weekly wages in 2024, %s. Each tick is one county, the vertical line is the state's median county; states sorted by that median.",
                         floor_text(min_emp)),
      width_px = width_px, source_detail = "QCEW, 2024 annual averages, private sector", note = note
    )
}

insight_chart_5 <- function(df, industry_name, states, min_emp = 50) {
  d <- ridge_data(df, industry_name, states)$data
  if (nrow(d) == 0) return("No selected state has enough reporting counties for this industry and floor.")
  stats <- d |>
    group_by(state_abbr) |>
    summarise(median_wage = median(annual_avg_wkly_wage),
              p10 = quantile(annual_avg_wkly_wage, 0.10),
              p90 = quantile(annual_avg_wkly_wage, 0.90),
              .groups = "drop") |>
    mutate(spread = p90 / p10)
  hi   <- stats |> slice_max(median_wage, n = 1, with_ties = FALSE)
  lo   <- stats |> slice_min(median_wage, n = 1, with_ties = FALSE)
  wide <- stats |> slice_max(spread, n = 1, with_ties = FALSE)
  best <- d |> filter(state_abbr == wide$state_abbr, !wage_anomaly) |> slice_max(annual_avg_wkly_wage, n = 1, with_ties = FALSE)

  between <- hi$median_wage / lo$median_wage     # best vs. worst state median
  txt <- sprintf("In %s, the same industry pays very differently depending on the county.", industry_name)
  if (nrow(stats) > 1) {
    txt <- paste(txt, sprintf("Among the selected states the median county pays the most in %s (%s a week) and the least in %s (%s), a ratio of %.1f.",
                              hi$state_abbr, usd(hi$median_wage), lo$state_abbr, usd(lo$median_wage), between))
  }
  lead <- if (nrow(stats) > 1 && wide$spread > between) {
    "The gap <b>within</b> a state is larger than the gap between states:"
  } else {
    "Within a state the spread is wide too:"
  }
  paste(txt, sprintf("%s in %s a county at the 90th percentile pays %.1f times a county at the 10th percentile (%s vs. %s), and its top county, %s, pays %s. Each ridge has a long right tail: a few hub counties pay far more than the hump of ordinary counties on the left.",
                     lead, wide$state_abbr, wide$spread, usd(wide$p90), usd(wide$p10), best$county_label, usd(best$annual_avg_wkly_wage)))
}

# ---- Chart 6: county choropleth map (Q4, Q5) ---------------------------------
state_borders <- usmap::us_map(regions = "states")

plot_chart_6 <- function(df, industry_name, min_emp = 50, width_px = 900, height_px = 560) {
  d <- df |>
    filter(industry == industry_name) |>
    transmute(fips = area_fips, annual_avg_wkly_wage)
  if (nrow(d) == 0) return(placeholder_plot("No county meets this employment floor. Lower the slider."))

  # Clip the color scale at the 2nd and 98th percentiles so a few extreme counties do not wash out the map
  limits <- unname(quantile(d$annual_avg_wkly_wage, c(0.02, 0.98)))
  if (limits[1] == limits[2]) limits <- range(d$annual_avg_wkly_wage) * c(0.9, 1.1)

  # A map keeps its shape (about 1.57 wide per 1 tall), so on a wide screen the drawing is
  # narrower than the plot area and the title must wrap to the drawing, not to the screen.
  text_width <- min(width_px, 1.57 * (height_px - 190) + 190)

  plot_usmap(regions = "counties", data = d, values = "annual_avg_wkly_wage", color = "white", linewidth = 0.05) +
    geom_sf(data = state_borders, fill = NA, color = "white", linewidth = 0.4, inherit.aes = FALSE) +
    scale_fill_viridis_c(
      trans = "log10", limits = limits, oob = squish, breaks = breaks_log(n = 5), labels = wage_labels,
      na.value = "#dfe5ec", name = "Average\nweekly wage\n(US$, log scale)"
    ) +
    theme_bls() +
    theme(legend.position = "right", axis.text = element_blank(), axis.title = element_blank(),
          panel.grid = element_blank()) +
    bls_labs(
      title    = sprintf("Where the pay is: %s", industry_name),
      subtitle = sprintf("Average weekly wage by county in 2024, %s: %s of %s counties are colored. Grey = no published value (confidential) or below the employment floor.",
                         floor_text(min_emp), comma(nrow(d)), comma(n_distinct(qcew_total$area_fips))),
      width_px = text_width, source_detail = "QCEW, 2024 annual averages, private sector",
      note = sprintf("Colors are clipped at the 2nd and 98th percentiles (%s and %s).", usd(limits[1]), usd(limits[2]))
    )
}

insight_chart_6 <- function(df, industry_name, min_emp = 50) {
  d <- df |> filter(industry == industry_name)
  if (nrow(d) == 0) return("No county meets this employment floor.")
  top3    <- d |> filter(!wage_anomaly) |> slice_max(annual_avg_wkly_wage, n = 3, with_ties = FALSE)
  flagged <- d |> filter(wage_anomaly) |> arrange(desc(wage_vs_2023))
  flagged_note <- if (nrow(flagged) > 0) {
    sprintf(" Not ranked: %s. A jump that size is more likely a reporting anomaly or a one-off payment than typical pay (see the data audit on the first tab).",
            anomaly_text(flagged))
  } else ""
  regions <- d |> group_by(region) |> summarise(median_wage = median(annual_avg_wkly_wage), .groups = "drop") |> arrange(desc(median_wage))
  # Q5: is the pay concentrated in the largest counties? (all reporting counties of the industry, no floor)
  all_rows <- qcew_clean |> filter(industry == industry_name)
  big      <- all_rows |>
    group_by(big_county) |>
    summarise(jobs = sum(annual_avg_emplvl),
              weighted_avg = sum(total_annual_wages) / (52 * sum(annual_avg_emplvl)), .groups = "drop")
  big_yes <- big |> filter(big_county)
  big_no  <- big |> filter(!big_county)

  share_big <- 100 * big_yes$jobs / sum(big$jobs)
  q5 <- if (share_big > top100_total_share) {
    sprintf("<b>High pay is concentrated in the largest counties:</b> the 100 largest counties hold %s of all %s jobs (they hold %s of all U.S. jobs) and pay %s a week on average, against %s in the rest of the country.",
            pct(share_big, 0), industry_name, pct(top100_total_share, 0), usd(big_yes$weighted_avg), usd(big_no$weighted_avg))
  } else {
    sprintf("<b>This industry is not a big-city industry:</b> the 100 largest counties hold only %s of %s jobs (they hold %s of all U.S. jobs), although the jobs there pay more (%s a week on average, against %s elsewhere).",
            pct(share_big, 0), industry_name, pct(top100_total_share, 0), usd(big_yes$weighted_avg), usd(big_no$weighted_avg))
  }

  sprintf("The median colored county pays %s a week, and the brightest counties are few: the top three are %s.%s By region, the median county pays the most in the %s (%s) and the least in the %s (%s). %s The grey areas are part of the story too: only %s of %s counties report this industry at all.",
          usd(median(d$annual_avg_wkly_wage)),
          and_list(sprintf("%s (%s)", top3$county_label, usd(top3$annual_avg_wkly_wage))), flagged_note,
          regions$region[1], usd(regions$median_wage[1]),
          regions$region[nrow(regions)], usd(regions$median_wage[nrow(regions)]),
          q5, comma(nrow(all_rows)), comma(n_distinct(qcew_total$area_fips)))
}

# ---- Tab 3 plots: prediction benchmark, linear trend, residuals --------------
# (the model itself is fitted in STEP 7 inside server(); these only draw)
plot_prediction <- function(industry_name, pred, width_px = 700) {
  d     <- qcew_clean |> filter(industry == industry_name)
  lines <- tibble(x    = c(pred$fit, median(d$annual_avg_wkly_wage)),
                  what = factor(c("Model prediction", "Actual median county"),
                                levels = c("Model prediction", "Actual median county")))
  ggplot(d, aes(x = annual_avg_wkly_wage)) +
    annotate("rect", xmin = pred$pi_low, xmax = pred$pi_high, ymin = -Inf, ymax = Inf, fill = col_blue, alpha = 0.12) +
    geom_histogram(bins = 40, fill = col_muted, color = "white", linewidth = 0.2) +
    geom_vline(data = lines, aes(xintercept = x, color = what, linetype = what), linewidth = 1) +
    scale_color_manual(values = c("Model prediction" = col_blue, "Actual median county" = col_ink), name = NULL) +
    scale_linetype_manual(values = c("Model prediction" = "solid", "Actual median county" = "dashed"), name = NULL) +
    scale_x_log10(breaks = wage_breaks, labels = wage_labels) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    labs(x = "Average weekly wage per worker (US$, log scale)", y = "Counties") +
    theme_bls() +
    bls_labs(
      title    = sprintf("Prediction vs. real counties: %s", industry_name),
      subtitle = sprintf("Bars: actual 2024 weekly wages in the %s counties that report this industry. Shaded band: 95%% prediction interval for one county with the chosen inputs.",
                         comma(nrow(d))),
      width_px = width_px, source_detail = "QCEW, 2024 annual averages, private sector"
    )
}

plot_lm_trend <- function(industry_name, width_px = 500) {
  sel    <- qcew_clean |> filter(industry == industry_name)
  pooled <- "All 12 industries pooled"
  ggplot(qcew_clean, aes(x = workers_per_estab, y = annual_avg_wkly_wage)) +
    geom_point(color = col_muted, alpha = 0.35, size = 0.5) +
    geom_point(data = sel, color = col_blue, alpha = 0.45, size = 0.7) +
    # a white line under each fit keeps it visible on top of the dots
    geom_smooth(method = "lm", formula = y ~ x, se = FALSE, color = "white", linewidth = 2.6) +
    geom_smooth(aes(color = pooled), method = "lm", formula = y ~ x, se = FALSE, linewidth = 1.1) +
    geom_smooth(data = sel, method = "lm", formula = y ~ x, se = FALSE, color = "white", linewidth = 2.6) +
    geom_smooth(data = sel, aes(color = industry_name), method = "lm", formula = y ~ x, se = FALSE, linewidth = 1.3) +
    scale_color_manual(values = setNames(c(col_ink, "#0f4a96"), c(pooled, industry_name)),
                       breaks = c(pooled, industry_name), name = NULL) +
    scale_x_log10(breaks = c(1, 3, 10, 30, 100, 300), labels = label_number(accuracy = 1)) +
    scale_y_log10(breaks = wage_breaks, labels = wage_labels) +
    guides(color = guide_legend(nrow = legend_rows(c(pooled, industry_name), width_px), byrow = TRUE)) +
    labs(x = "Workers per establishment (log scale)", y = "Weekly wage (US$, log scale)") +
    theme_bls() +
    bls_labs(
      title    = "Bigger workplaces pay more, within an industry",
      subtitle = sprintf("Each dot is one county-industry row (%s in all); blue = %s. Lines are one-predictor linear fits (geom_smooth, method = \"lm\").",
                         comma(nrow(qcew_clean)), industry_name),
      width_px = width_px, source_detail = "QCEW, 2024"
    )
}

plot_lm_resid <- function(aug, width_px = 500) {
  small <- "Fewer than 50 workers"
  large <- "50 or more workers"
  aug <- aug |>
    mutate(size_group = factor(if_else(annual_avg_emplvl < 50, small, large), levels = c(large, small))) |>
    arrange(size_group)                                  # small counties drawn last, on top
  dollars <- c(250, 500, 1000, 2000, 4000)
  ggplot(aug, aes(x = .fitted, y = .resid, color = size_group)) +
    geom_point(alpha = 0.3, size = 0.6) +
    geom_hline(yintercept = 0, color = col_ink, linewidth = 0.6) +
    scale_color_manual(values = setNames(c(col_blue, col_orange), c(large, small)), name = NULL) +
    scale_x_continuous(breaks = log(dollars), labels = usd(dollars)) +
    guides(color = guide_legend(override.aes = list(alpha = 1, size = 2.5))) +
    labs(x = "Fitted weekly wage (US$, log scale)", y = "Residual (log points)") +
    theme_bls() +
    bls_labs(
      title    = "Residuals vs. fitted values",
      subtitle = "Actual minus predicted log weekly wage for every county-industry row (0.1 log points is about 10%). A good fit scatters evenly around the zero line.",
      width_px = width_px, source_detail = "QCEW, 2024"
    )
}

# ==============================================================================
# 3. USER INTERFACE (UI) - 3-TAB LAYOUT WITH ALL CSS PRE-BUILT
# ==============================================================================
ui <- dashboardPage(
  skin = "blue",

  dashboardHeader(title = "BLS: Who Got Richer?", titleWidth = 260),

  dashboardSidebar(
    width = 260,
    div(class = "sidebar-section-label", "Navigation"),
    sidebarMenu(
      id = "tabs",
      menuItem("Overview & Data Audit",  tabName = "overview", icon = icon("info-circle")),
      menuItem("Data Story & Charts",    tabName = "charts",   icon = icon("chart-bar")),
      menuItem("Test, lm() & Predictor", tabName = "model",    icon = icon("calculator"))
    ),

    # --- Sidebar Filters for Tab 2 (Charts) ---
    # STEP 4A: every chart control lives here, grouped by the charts it drives
    conditionalPanel(
      condition = "input.tabs == 'charts'",
      div(
        class = "sidebar-filter-card",
        div(class = "sidebar-card-title", icon("sliders-h"), " Chart Filters"),

        div(class = "sidebar-subhead", "County charts (1, 5, 6)"),
        selectInput("selected_industry", "Industry (KPI cards, Charts 1, 5, 6)",
                    choices = filter_choices, selected = "Information Tech Media"),
        sliderInput("min_emp", "Minimum county employment in the industry (Charts 1, 5, 6)",
                    min = 0, max = 5000, value = 50, step = 50, ticks = FALSE),
        checkboxInput("log_wage", "Log scale for weekly wages (Charts 1, 5)", value = TRUE),
        selectizeInput("ridge_states", "States to compare (Chart 5, up to 10)",
                       choices = state_choices, selected = c("CA", "NY", "TX", "WA", "OH", "MI"),
                       multiple = TRUE, options = list(maxItems = 10)),

        div(class = "sidebar-subhead", "National charts (2, 3, 4)"),
        sliderInput("ts_window", "Time window (Chart 2)",
                    min = min(ts_wide$date), max = max(ts_wide$date),
                    value = c(min(ts_wide$date), max(ts_wide$date)),
                    timeFormat = "%b %Y", ticks = FALSE),
        checkboxGroupInput("ts_series", "Series to plot (Chart 2)",
                           choices = ts_series_choices, selected = ts_series_choices),
        radioButtons("wage_mode", "Dollars (Chart 2)",
                     choices = c("Nominal (as published)" = "nominal",
                                 "Real (divided by overall CPI)" = "real")),
        selectInput("heat_metric", "Heatmap metric (Chart 3)", choices = heat_choices),
        sliderInput("jolts_years", "Years (Chart 4)",
                    min = min(jolts_by_year$year), max = max(jolts_by_year$year),
                    value = range(jolts_by_year$year), step = 1, sep = "", ticks = FALSE)
      )
    ),

    # --- Sidebar Note for Tab 3 (Model) ---
    conditionalPanel(
      condition = "input.tabs == 'model'",
      div(
        class = "sidebar-filter-card",
        div(class = "sidebar-card-title", icon("chart-line"), " Task 5 Model Summary"),
        p("Top: the hypothesis tests on the national series. Below: one lm() fitted on every county-industry row, its diagnostics, and a live predictor. The industry you pick in the predictor is also highlighted in the trend plot.",
          style = "font-size: 12px; color: #475569; margin-bottom: 0;")
      )
    ),

    div(
      class = "sidebar-footer-note",
      "Source: U.S. Bureau of Labor Statistics (BLS)."
    )
  ),

  dashboardBody(
    # --------------------------------------------------------------------------
    # PRE-BUILT RESPONSIVE CSS & JS (OPTIONAL TO EDIT)
    # You are welcome to customize or build a different dashboard layout,
    # but it is not required. Fixes: (1) Side-by-side equal-height KPI cards,
    # (2) Smooth scrolling when sidebar opens, (3) Overlay sidebar on narrow
    # screens so plots never clip, and (4) Auto-resize plots on sidebar toggle.
    # --------------------------------------------------------------------------
    tags$head(
      tags$style(HTML("
        /* Modern clean header & light pill-based sidebar navigation */
        .skin-blue .main-header .logo {
          background-color: #1e3a5f;
          font-weight: 700;
          letter-spacing: -0.01em;
          border-right: 1px solid rgba(255, 255, 255, 0.08);
        }
        .skin-blue .main-header .logo:hover { background-color: #172e4d; }
        .skin-blue .main-header .navbar {
          background-color: #1e3a5f;
          box-shadow: 0 1px 4px rgba(15, 23, 42, 0.12);
        }
        .skin-blue .main-header .navbar .sidebar-toggle:hover { background-color: #172e4d; }

        .skin-blue .main-sidebar,
        .skin-blue .left-side {
          background-color: #ffffff !important;
          border-right: 1px solid #e2e8f0;
          color: #334155;
        }
        .sidebar-section-label {
          padding: 16px 18px 6px 18px;
          font-size: 11px;
          font-weight: 700;
          letter-spacing: 0.08em;
          text-transform: uppercase;
          color: #94a3b8;
        }
        .skin-blue .sidebar-menu { padding: 0 10px; }
        .skin-blue .sidebar-menu > li { margin-bottom: 4px; }
        .skin-blue .sidebar-menu > li > a {
          color: #334155;
          font-size: 13.5px;
          font-weight: 500;
          border-left: none !important;
          border-radius: 8px;
          padding: 10px 12px;
          transition: background-color 0.15s ease, color 0.15s ease;
        }
        .skin-blue .sidebar-menu > li > a .fa,
        .skin-blue .sidebar-menu > li > a .fas,
        .skin-blue .sidebar-menu > li > a .far {
          width: 20px;
          color: #64748b;
          margin-right: 6px;
        }
        .skin-blue .sidebar-menu > li:hover > a {
          background-color: #f1f5f9 !important;
          color: #0f172a !important;
        }
        .skin-blue .sidebar-menu > li.active > a {
          background-color: #eff6ff !important;
          color: #1d4ed8 !important;
          font-weight: 600;
          box-shadow: inset 3px 0 0 #2563eb;
        }
        .skin-blue .sidebar-menu > li.active > a .fa,
        .skin-blue .sidebar-menu > li.active > a .fas,
        .skin-blue .sidebar-menu > li.active > a .far {
          color: #2563eb;
        }
        .sidebar-filter-card {
          background-color: #f8fafc;
          border: 1px solid #e2e8f0;
          border-radius: 10px;
          margin: 14px 12px 10px 12px;
          padding: 12px 12px 6px 12px;
          color: #1e293b;
        }
        .sidebar-card-title {
          font-size: 11.5px;
          font-weight: 700;
          text-transform: uppercase;
          letter-spacing: 0.06em;
          color: #475569;
          margin-bottom: 10px;
          padding-bottom: 6px;
          border-bottom: 1px solid #e2e8f0;
        }
        .sidebar-filter-card .shiny-input-container {
          padding: 0 !important;
          margin-bottom: 12px !important;
          width: 100% !important;
        }
        .sidebar-filter-card label,
        .sidebar-filter-card .control-label {
          color: #334155 !important;
          font-size: 12.5px;
          font-weight: 600;
        }
        .sidebar-filter-card .radio label,
        .sidebar-filter-card .checkbox label {
          font-weight: 400;
          color: #334155 !important;
        }
        .sidebar-footer-note {
          margin: 14px 14px 20px 14px;
          padding-top: 12px;
          border-top: 1px solid #e2e8f0;
          font-size: 11.5px;
          line-height: 1.45;
          color: #64748b;
        }

        .kpi-row {
          display: flex;
          flex-wrap: nowrap;
          gap: 14px;
          margin: 0 0 18px 0;
          align-items: stretch;
        }
        .kpi-row > div {
          flex: 1 1 0;
          min-width: 0;
          width: auto !important;
          float: none !important;
          padding: 0 !important;
          display: flex;
        }
        .kpi-row .shiny-html-output > div {
          width: 100% !important;
          float: none !important;
          padding: 0 !important;
        }
        .kpi-row .small-box {
          width: 100%;
          margin-bottom: 0 !important;
          display: flex;
          flex-direction: column;
          justify-content: space-between;
        }
        .kpi-row .small-box .inner { padding: 12px 14px; }
        .kpi-row .small-box h3 {
          font-size: clamp(18px, 2vw, 28px);
          margin: 0 0 6px 0;
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .kpi-row .small-box p { font-size: 13px; margin: 0; line-height: 1.3; }
        @media (max-width: 680px) {
          .kpi-row { flex-wrap: wrap; }
          .kpi-row > div { flex: 1 1 46%; }
        }

        html, body {
          height: auto !important;
          min-height: 100%;
          overflow-y: auto !important;
          overflow-x: hidden;
        }
        .wrapper {
          height: auto !important;
          min-height: 100vh;
          overflow: visible !important;
        }
        .main-header { position: fixed; top: 0; left: 0; right: 0; z-index: 1050; }
        .main-sidebar {
          position: fixed !important;
          top: 0; bottom: 0;
          overflow-y: auto !important;
          z-index: 1040;
        }
        .content-wrapper, .right-side {
          padding-top: 50px;
          min-height: 100vh !important;
          height: auto !important;
          overflow-x: auto !important;
          overflow-y: visible !important;
          box-sizing: border-box;
        }
        @media (min-width: 768px) {
          .content-wrapper, .right-side { margin-left: 260px; }
          .sidebar-collapse .content-wrapper,
          .sidebar-collapse .right-side { margin-left: 0 !important; }
        }
        @media (max-width: 767px) {
          body.sidebar-open { overflow-y: auto !important; }
          .sidebar-open .content-wrapper,
          .sidebar-open .right-side {
            -webkit-transform: none !important;
            transform: none !important;
            margin-left: 0 !important;
          }
          .sidebar-open .main-sidebar { box-shadow: 4px 0 18px rgba(0, 0, 0, 0.35); }
          .content-wrapper, .right-side { padding-top: 100px; }
        }

        .box-body {
          overflow-x: auto;
          -webkit-overflow-scrolling: touch;
        }
        .shiny-plot-output {
          width: 100% !important;
          max-width: 100% !important;
          overflow-x: auto !important;
          -webkit-overflow-scrolling: touch;
        }
        .shiny-plot-output img {
          min-width: 480px;
          width: 100%;
          height: auto !important;
          display: block;
        }
      ")),
      tags$script(HTML("
        $(document).on('click', '.sidebar-toggle', function() {
          setTimeout(function() { $(window).trigger('resize'); }, 350);
        });
      "))
    ),

    # Extra styles for this project's text blocks (the template CSS above is unchanged)
    tags$head(
      tags$style(HTML("
        .sidebar-subhead {
          font-size: 11.5px;
          font-weight: 700;
          color: #1d4ed8;
          margin: 4px 0 8px 0;
          padding-top: 10px;
          border-top: 1px solid #e2e8f0;
        }
        .sidebar-subhead.first { border-top: none; padding-top: 0; }
        .insight { margin-top: 8px; color: #4a5568; line-height: 1.5; }
        .control-hint { font-size: 12px; color: #64748b; margin-bottom: 6px; }
        .box-body table { font-size: 13px; }
        .box-body li { margin-bottom: 6px; }
      "))
    ),

    tabItems(
      # =======================================================================
      # TAB 1: OVERVIEW & DATA AUDIT (Task 1 & Task 2)
      # STEP 3: title, focus lens and research questions
      # =======================================================================
      tabItem(
        tabName = "overview",
        fluidRow(
          box(
            width = 12, status = "primary",
            h3("Wages Went Up. Who Actually Got Richer?", style = "margin-top: 0; font-weight: 600;"),
            p("Focus area: wages, inflation and job turnover, followed by the industry and county divide. Paychecks in the U.S. private sector are much larger in dollars than they were in 2015, but so are rent, groceries and energy bills. This data story first asks whether national pay really outran prices, then uses county data to ask which industries and which places collected the high wages.",
              style = "color: #4a5568;"),
            uiOutput("intro_data"),
            tags$ol(
              tags$li(tags$b("Real pay. "), "After inflation, how much did private-sector hourly pay grow from 2015 to 2025, and is the post-pandemic average (2021-2025) significantly higher than the pre-pandemic average (2015-2019)? (Chart 2, t-test)"),
              tags$li(tags$b("Which prices. "), "Did shelter, food or energy rise faster than pay, and does the answer depend on the starting month? (Chart 2)"),
              tags$li(tags$b("Job turnover. "), "How strong was the Great Resignation, is it over, and is unemployment lower when job openings are high? (Charts 3 and 4, correlation test)"),
              tags$li(tags$b("County divide. "), "Within the same industry, how much do weekly wages differ from county to county, and how much of that do industry and business size explain? (Charts 1, 5, 6, regression)"),
              tags$li(tags$b("Typical county vs. typical worker. "), "In which industry is the gap between the two largest, and is high pay concentrated in the largest counties? (Chart 1, Task 3 table)")
            )
          )
        ),

        # Side-by-side KPI cards (always use width = NULL inside .kpi-row)
        div(
          class = "kpi-row",
          valueBoxOutput("kpi_overview_1", width = NULL),
          valueBoxOutput("kpi_overview_2", width = NULL),
          valueBoxOutput("kpi_overview_3", width = NULL)
        ),

        fluidRow(
          box(
            title = "Short Answers (every number is computed from the data at startup)",
            status = "primary", solidHeader = TRUE, width = 12,
            uiOutput("key_findings")
          )
        ),

        fluidRow(
          box(
            title = "Data Cleaning & Audit Summary (Task 2)",
            status = "warning", solidHeader = TRUE, width = 12,
            p("All cleaning runs once at the top of app.R, before the UI and server. The table follows each file from its raw rows to the rows used in the charts and models; the counts are produced by the cleaning code itself."),
            tableOutput("audit_table")
          )
        ),

        fluidRow(
          box(
            title = "Engineered Features Summary (Task 2)",
            status = "success", solidHeader = TRUE, width = 12,
            p("Derived columns created at startup and where each one is used."),
            tableOutput("features_table")
          )
        ),

        fluidRow(
          box(
            title = "Counties Reporting, by Industry: Disclosure Suppression and Small-County Noise (Task 2)",
            status = "warning", solidHeader = TRUE, width = 12,
            fluidRow(
              column(width = 6, tableOutput("coverage_table")),
              column(width = 6, uiOutput("coverage_note"))
            )
          )
        )
      ),

      # =======================================================================
      # TAB 2: INTERACTIVE DATA STORY & CHARTS (Task 3 + Task 4: 6 Chart Types)
      # STEP 4B: six distinct ggplot2 charts, each driven by sidebar controls,
      # each with an insight computed from the data it shows
      # =======================================================================
      tabItem(
        tabName = "charts",
        # Task 3 Weighted vs. Unweighted KPIs (for the industry selected in the sidebar)
        div(
          class = "kpi-row",
          valueBoxOutput("kpi_total_emp", width = NULL),
          valueBoxOutput("kpi_weighted_avg", width = NULL),
          valueBoxOutput("kpi_unweighted_med", width = NULL)
        ),

        # Chart 1
        fluidRow(
          box(
            title = "Chart 1 (Task 3 - Weighted vs. Unweighted): Violin + Boxplot + Weighted Mean",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar controls: Industry (highlight), Minimum county employment, Log scale."),
            plotOutput("chart_1", height = 500),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_1", inline = TRUE))
          )
        ),

        # Task 3 Summary Table
        fluidRow(
          box(
            title = "Task 3 Summary Table (Typical County vs. Typical Worker) with BLS US000 Check",
            status = "info", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "All reporting counties, no employment floor, so the totals can be compared with BLS's official national rows."),
            tableOutput("task3_table"),
            div(class = "insight", tags$b("US000 verification: "), uiOutput("task3_note", inline = TRUE))
          )
        ),

        # Chart 2
        fluidRow(
          box(
            title = "Chart 2: Indexed Multi-Series Line Chart - Pay vs. Prices",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar controls: Time window, Series to plot, Dollars (nominal or real)."),
            plotOutput("chart_2", height = 420),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_2", inline = TRUE))
          )
        ),

        # Chart 3
        fluidRow(
          box(
            title = "Chart 3: Calendar Heatmap - Shocks by Year and Month",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar control: Heatmap metric."),
            plotOutput("chart_3", height = 400),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_3", inline = TRUE))
          )
        ),

        # Chart 4
        fluidRow(
          box(
            title = "Chart 4: Grouped Bar Chart - Hires, Quits and Layoffs by Year",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar control: Years."),
            plotOutput("chart_4", height = 400),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_4", inline = TRUE))
          )
        ),

        # Chart 5
        fluidRow(
          box(
            title = "Chart 5: Ridgeline Plot - County Wages Within States",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar controls: Industry, States to compare, Minimum county employment, Log scale."),
            plotOutput("chart_5", height = 440),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_5", inline = TRUE))
          )
        ),

        # Chart 6
        fluidRow(
          box(
            title = "Chart 6: Choropleth Map - Weekly Wage by County",
            status = "primary", solidHeader = TRUE, width = 12,
            div(class = "control-hint", "Sidebar controls: Industry, Minimum county employment."),
            plotOutput("chart_6", height = 560),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_6", inline = TRUE))
          )
        )
      ),

      # =======================================================================
      # TAB 3: HYPOTHESIS TEST, LINEAR MODEL (lm) & LIVE PREDICTOR (Task 5)
      # STEP 5: labels and prediction inputs match the lm() in STEP 7
      # =======================================================================
      tabItem(
        tabName = "model",
        # Task 5A: Statistical Hypothesis Test
        fluidRow(
          box(
            title = "Task 5A: Statistical Hypothesis Tests (Welch t-test and Pearson correlation test)",
            status = "warning", solidHeader = TRUE, width = 12,
            p(tags$b("Primary test (Q1): did real pay change? "),
              "H0: the average real hourly wage (in constant dollars) was the same in 2015-2019 and in 2021-2025, so any gap is just month-to-month noise. H1: the two averages differ. 2020 is left out because the spring 2020 spike in average pay came from low-paid workers losing their jobs, not from raises. Because monthly values follow each other closely, the months are not independent observations and the first p-value is too optimistic, so the second row repeats the test on yearly averages."),
            p(tags$b("Secondary test (Q3): openings and unemployment. "),
              "H0: there is no linear association between the number of job openings and the unemployment rate (correlation = 0). H1: the correlation is not 0. Tested on all months, on yearly averages (both series move slowly, so monthly values are not independent observations here either) and on 2021 onward."),
            tableOutput("hypothesis_test_table"),
            div(class = "insight", uiOutput("test_conclusion"))
          )
        ),

        # Task 5B: Model Rationale & Goodness-of-Fit KPIs
        fluidRow(
          box(
            width = 12, status = "primary",
            h3("Task 5B: Linear Regression Model (lm) & Live Predictor", style = "margin-top: 0; font-weight: 600;"),
            p(tags$b("Target: "), "log of the average weekly wage in one county and industry (2024). ",
              tags$b("Predictors: "), "log(workers per establishment), log(number of establishments) and industry. ",
              tags$b("Why lm(): "), "wages and both size measures are strongly right-skewed; on the log scale the relationships are close to straight lines and each slope reads as a percentage effect. The number of establishments also stands in for the size of the local market, which ties the model to the question of whether big places pay more.",
              style = "color: #4a5568;"),
            uiOutput("lm_equation")
          )
        ),

        div(
          class = "kpi-row",
          valueBoxOutput("kpi_r2", width = NULL),
          valueBoxOutput("kpi_n", width = NULL),
          valueBoxOutput("kpi_fstat", width = NULL)
        ),

        # Live Prediction Inputs + Benchmark Plot
        fluidRow(
          box(
            title = "Enter Values for Live Prediction (predict())",
            status = "primary", solidHeader = TRUE, width = 4,
            # One control per predictor in the lm() formula; ranges follow the data
            selectInput("pred_industry", "Industry", choices = filter_choices, selected = "Information Tech Media"),
            numericInput("pred_estabs", "Number of establishments in the county (1 to 5,000)", value = 50, min = 1, max = 5000),
            sliderInput("pred_wpe", "Workers per establishment", min = 1, max = 100, value = 10),
            uiOutput("pred_inputs_note")
          ),
          box(
            title = "Live Prediction & Benchmark Comparison",
            status = "primary", solidHeader = TRUE, width = 8,
            plotOutput("pred_plot", height = 360),
            tableOutput("pred_table"),
            div(class = "insight", tags$b("How to read the two intervals: "), uiOutput("pred_note", inline = TRUE))
          )
        ),

        # Coefficient Table + Trend & Residual Diagnostics
        fluidRow(
          box(
            title = "OLS Coefficient Table (broom::tidy)",
            status = "info", solidHeader = TRUE, width = 12,
            tableOutput("lm_coef_table")
          )
        ),

        fluidRow(
          box(
            title = "Linear Trend Plot (geom_smooth(method = 'lm'))",
            status = "primary", solidHeader = TRUE, width = 12,
            plotOutput("lm_trend_plot", height = 440),
            div(class = "insight", tags$b("Insight: "), uiOutput("insight_trend", inline = TRUE))
          )
        ),

        fluidRow(
          box(
            title = "Residual Diagnostic Plot (Residuals vs. Fitted)",
            status = "primary", solidHeader = TRUE, width = 12,
            plotOutput("lm_resid_plot", height = 440),
            div(class = "insight", tags$b("Diagnostics & Limitations: "), uiOutput("insight_resid", inline = TRUE))
          )
        )
      )
    )
  )
)

# ==============================================================================
# STEP 6: SERVER LOGIC (REACTIVES, CHARTS, TABLES, PREDICT)
# ==============================================================================
server <- function(input, output, session) {

  # Current pixel size of a plot output, so titles and subtitles wrap to fit it
  plot_size <- function(id, side, default) {
    px <- session$clientData[[paste0("output_", id, "_", side)]]
    if (is.null(px) || !is.numeric(px) || is.na(px) || px < 200) default else px
  }
  plot_width  <- function(id) plot_size(id, "width", 900)
  plot_height <- function(id) plot_size(id, "height", 560)

  # --- TAB 1 OUTPUTS (Overview & Data Audit) ---------------------------------
  output$intro_data <- renderUI({
    p(HTML(sprintf(
      "<b>Data:</b> <code>bls_timeseries.csv</code> (%d national monthly series, %s to %s: hourly earnings, CPI, unemployment and JOLTS job flows) and <code>bls_qcew_county.csv</code> (2024 employment and wages for %d private industries in %s counties). <code>bls_qcew_us000.csv</code> holds BLS's own national totals, used to check our county sums, and <code>bls_qcew_county_2023.csv</code> is used to spot implausible jumps. Research questions:",
      n_distinct(ts_raw$metric), fmt_month(min(ts_raw$date)), fmt_month(max(ts_raw$date)),
      n_distinct(qcew_clean$industry), comma(n_distinct(qcew_clean$area_fips))
    )), style = "color: #4a5568;")
  })

  output$kpi_overview_1 <- renderValueBox({
    valueBox(
      pct_sign(real_wage_growth),
      sprintf("Real hourly pay, %s to %s (%s to %s in %s dollars)",
              fmt_month(first_month$date), fmt_month(last_month$date),
              usd(first_month$Real_Wage, 0.01), usd(last_month$Real_Wage, 0.01), fmt_month(cpi_base_date)),
      color = "light-blue", width = NULL
    )
  })
  output$kpi_overview_2 <- renderValueBox({
    valueBox(
      sprintf("%.2f", q2l_peak$quits_to_layoffs),
      sprintf("Peak quits per layoff, %s (2019 average: %.2f; %s: %.2f)",
              fmt_month(q2l_peak$date), q2l_2019, fmt_month(last_month$date), last_month$quits_to_layoffs),
      color = "teal", width = NULL
    )
  })
  output$kpi_overview_3 <- renderValueBox({
    top <- task3_tbl[1, ]
    valueBox(
      pct_sign(top$gap_pct, 0),
      sprintf("%s: typical worker (%s a week) vs. typical county (%s), the widest gap of %d industries",
              top$industry, usd(top$weighted_avg), usd(top$county_median), nrow(task3_tbl)),
      color = "purple", width = NULL
    )
  })

  output$audit_table    <- renderTable(audit_tbl,    striped = TRUE, width = "100%")
  output$coverage_table <- renderTable(coverage_tbl, striped = TRUE, width = "100%", align = "lrrr")
  output$features_table <- renderTable(features_tbl, striped = TRUE, width = "100%")

  output$coverage_note <- renderUI({
    n_all   <- n_distinct(qcew_total$area_fips)
    by_ind  <- qcew_clean |>
      group_by(industry) |>
      summarise(counties = n(), small = sum(annual_avg_emplvl < 50), .groups = "drop")
    most    <- by_ind |> slice_max(counties, n = 1, with_ties = FALSE)
    least   <- by_ind |> slice_min(counties, n = 1, with_ties = FALSE)
    health  <- by_ind |> filter(industry == "Healthcare Social Assistance")
    noisy   <- by_ind |> slice_max(small, n = 1, with_ties = FALSE)
    tagList(
      p(HTML(sprintf(
        "<b>Not every industry is published for every county.</b> BLS withholds a county-industry value when it could reveal a single employer, and those rows are simply absent from the file (there is no flag column). %s appears in %s of %s counties (%s), but %s in only %s (%s) and %s in %s (%s).",
        most$industry, comma(most$counties), comma(n_all), pct(100 * most$counties / n_all, 0),
        health$industry, comma(health$counties), pct(100 * health$counties / n_all, 0),
        least$industry, comma(least$counties), pct(100 * least$counties / n_all, 0)))),
      p("What this means for the analysis:"),
      tags$ul(
        tags$li("County medians describe the counties that report an industry, not all counties."),
        tags$li("Our county sums are a little below BLS's national totals; the Task 3 table on the next tab measures the difference for every industry."),
        tags$li("Chart 6 draws the missing counties in grey instead of hiding them."),
        tags$li(HTML(sprintf(
          "<b>Small-county noise:</b> %s of the %s clean rows have fewer than 50 workers (%s alone has %s), and an average over a handful of workers jumps around. These rows are kept in the data and in the regression, but the county charts hide them by default with the Minimum county employment slider.",
          comma(sum(by_ind$small)), comma(nrow(qcew_clean)), noisy$industry, comma(noisy$small))))
      )
    )
  })

  # --- TAB 2 OUTPUTS (Interactive Explorer, Task 3 & 6 Charts) ---------------
  # County rows that pass the employment floor: shared by Charts 1, 5 and 6
  county_filtered <- reactive({
    req(!is.null(input$min_emp))
    apply_floor(input$min_emp)
  })

  # Task 3 numbers for the industry picked in the sidebar (all counties, no floor)
  selected_task3 <- reactive({
    req(input$selected_industry)
    task3_tbl |> filter(industry == input$selected_industry)
  })

  output$kpi_total_emp <- renderValueBox({
    s <- selected_task3()
    valueBox(
      comma(s$employment),
      sprintf("%s: private-sector jobs in %s reporting counties (%s of BLS's national US000 total)",
              s$industry, comma(s$n_counties), pct(s$coverage_pct, 0)),
      color = "light-blue", width = NULL
    )
  })
  output$kpi_weighted_avg <- renderValueBox({
    s <- selected_task3()
    valueBox(
      usd(s$weighted_avg),
      sprintf("Typical worker: employment-weighted average weekly wage (BLS US000: %s)", usd(s$us000_wkly_wage)),
      color = "teal", width = NULL
    )
  })
  output$kpi_unweighted_med <- renderValueBox({
    s <- selected_task3()
    valueBox(
      usd(s$county_median),
      sprintf("Typical county: unweighted median weekly wage (the typical worker earns %s more)", pct(s$gap_pct, 0)),
      color = "purple", width = NULL
    )
  })

  output$task3_table <- renderTable({
    task3_tbl |>
      transmute(
        Industry                                   = industry,
        Counties                                   = comma(n_counties),
        `Typical county (unweighted median)`       = usd(county_median),
        `Typical worker (employment-weighted avg)` = usd(weighted_avg),
        `Gap`                                      = pct_sign(gap_pct, 0),
        `BLS US000 weekly wage`                    = usd(us000_wkly_wage),
        `Ours vs. US000`                           = pct_sign(vs_us000_pct),
        `Jobs covered vs. US000`                   = pct(coverage_pct, 0),
        `Jobs in the 100 largest counties`         = pct(top100_share, 0)
      )
  }, striped = TRUE, width = "100%", align = "lrrrrrrrr")

  output$task3_note <- renderUI({
    worst    <- task3_tbl |> slice_max(abs(vs_us000_pct), n = 1, with_ties = FALSE)
    low_cov  <- task3_tbl |> slice_min(coverage_pct, n = 1, with_ties = FALSE)
    high_cov <- task3_tbl |> slice_max(coverage_pct, n = 1, with_ties = FALSE)
    HTML(sprintf(
      "BLS publishes its own national figure for every industry (the US000 row of the same QCEW files, saved by fetch_bls_data.R). Our county-summed weighted averages match it closely: all %d industries are within %s, and the largest difference is %s (%s). Our county file holds between %s (%s) and %s (%s) of the national jobs. The missing jobs are county-industry cells that BLS keeps confidential, which never appear in the county file, plus the \"unknown county\" 999 rows we dropped; the national total includes both. The gap ranking also lines up with geography: across the %d industries, the correlation between the gap and the share of jobs in the 100 largest counties is %.2f.",
      nrow(task3_tbl), pct(max(abs(task3_tbl$vs_us000_pct))), pct_sign(worst$vs_us000_pct), worst$industry,
      pct(low_cov$coverage_pct, 0), low_cov$industry, pct(high_cov$coverage_pct, 0), high_cov$industry,
      nrow(task3_tbl), cor(task3_tbl$gap_pct, task3_tbl$top100_share)
    ))
  })

  # Chart 1: violin + boxplot + weighted mean
  output$chart_1 <- renderPlot({
    plot_chart_1(county_filtered(), input$min_emp, input$log_wage, input$selected_industry, plot_width("chart_1"))
  }, res = 96)
  output$insight_1 <- renderUI(HTML(insight_chart_1(county_filtered(), input$min_emp, input$selected_industry)))

  # Chart 2: indexed line chart
  output$chart_2 <- renderPlot({
    validate(need(length(input$ts_series) > 0, "Tick at least one series in the sidebar."))
    plot_chart_2(input$ts_window, input$ts_series, input$wage_mode, plot_width("chart_2"))
  }, res = 96)
  output$insight_2 <- renderUI({
    validate(need(length(input$ts_series) > 0, "Tick at least one series in the sidebar."))
    HTML(insight_chart_2(input$ts_window, input$ts_series, input$wage_mode))
  })

  # Chart 3: calendar heatmap
  output$chart_3 <- renderPlot({
    plot_chart_3(input$heat_metric, plot_width("chart_3"))
  }, res = 96)
  output$insight_3 <- renderUI(HTML(insight_chart_3(input$heat_metric)))

  # Chart 4: grouped bar chart
  output$chart_4 <- renderPlot({
    plot_chart_4(input$jolts_years, plot_width("chart_4"))
  }, res = 96)
  output$insight_4 <- renderUI(HTML(insight_chart_4(input$jolts_years)))

  # Chart 5: ridgeline plot
  output$chart_5 <- renderPlot({
    validate(need(length(input$ridge_states) > 0, "Pick at least one state in the sidebar."))
    plot_chart_5(county_filtered(), input$selected_industry, input$ridge_states, input$min_emp,
                 input$log_wage, plot_width("chart_5"))
  }, res = 96)
  output$insight_5 <- renderUI({
    validate(need(length(input$ridge_states) > 0, "Pick at least one state in the sidebar."))
    HTML(insight_chart_5(county_filtered(), input$selected_industry, input$ridge_states, input$min_emp))
  })

  # Chart 6: county choropleth map
  output$chart_6 <- renderPlot({
    plot_chart_6(county_filtered(), input$selected_industry, input$min_emp,
                 plot_width("chart_6"), plot_height("chart_6"))
  }, res = 96)
  output$insight_6 <- renderUI(HTML(insight_chart_6(county_filtered(), input$selected_industry, input$min_emp)))

  # --- TAB 3A OUTPUT: STATISTICAL HYPOTHESIS TEST (Task 5A) ------------------
  output$hypothesis_test_table <- renderTable(hypothesis_tbl, striped = TRUE, width = "100%")

  output$test_conclusion <- renderUI({
    means <- my_test_summary                     # estimate1 = 2021-2025, estimate2 = 2015-2019
    peak  <- ts_wide |> slice_max(Real_Wage, n = 1, with_ties = FALSE)
    q1 <- sprintf(
      "<p><b>Conclusion (Q1): %s.</b> After adjusting for inflation into %s dollars, average hourly pay was %s higher in 2021-2025 (%s) than in 2015-2019 (%s), about %s more purchasing power per hour. A gap that size is far too large to be random month-to-month variation (%s), and it survives the stricter test on yearly averages (%s). The %s spike to %s, the highest value in the whole sample, is excluded with the rest of 2020 because it reflects who lost their jobs, not who got a raise.</p>",
      decision(means$p.value),
      fmt_month(cpi_base_date), usd(means$estimate, 0.01), usd(means$estimate1, 0.01), usd(means$estimate2, 0.01),
      pct(100 * means$estimate / means$estimate2), p_text(means$p.value), p_text(my_test_annual_summary$p.value),
      fmt_month(peak$date), usd(peak$Real_Wage, 0.01)
    )

    # Q3: the headline depends on whether the result survives the yearly-average check
    robust <- cor_annual_summary$p.value < 0.05
    q3 <- sprintf(
      "<p><b>Conclusion (Q3): %s</b> On monthly data, months with more job openings tend to have lower unemployment (r = %.2f, %s; %s). That p-value overstates the evidence: both series move slowly, so each month is nearly a copy of the one before (month-to-month correlation %.2f for openings and %.2f for unemployment), and %d such months carry far less information than %d independent observations would. With one value per year the correlation is about the same size (r = %.2f) but, with only %d years, %s (%s; %s). Since 2021 the monthly link is weak as well (r = %.2f, %s; %s). %s</p>",
      if (robust) "the negative link holds up." else "the link is negative, but the evidence is not conclusive.",
      cor_all_summary$estimate, p_text(cor_all_summary$p.value), lower_first(decision(cor_all_summary$p.value)),
      openings_persistence, unemployment_persistence,
      as.integer(cor_all_summary$parameter + 2), as.integer(cor_all_summary$parameter + 2),
      cor_annual_summary$estimate, as.integer(cor_annual_summary$parameter + 2),
      if (robust) "it is still statistically significant" else "it is not statistically significant",
      p_text(cor_annual_summary$p.value), lower_first(decision(cor_annual_summary$p.value)),
      cor_post_summary$estimate, p_text(cor_post_summary$p.value), lower_first(decision(cor_post_summary$p.value)),
      if (robust) "More openings do go with lower unemployment in this period."
      else "The data are consistent with \"more openings, lower unemployment\", but they are not strong enough to claim it."
    )
    HTML(paste0(q1, q3))
  })

  # ============================================================================
  # STEP 7 (LAST, AFTER EDA): MODEL BUILDING (lm()), DIAGNOSTICS & PREDICT
  # ============================================================================
  # The model is fitted right here, OUTSIDE any reactive(), so it runs once per
  # session (after the EDA and the hypothesis tests) instead of refitting every
  # time a slider moves. Only predict() sits inside a reactive().
  #
  #   log(weekly wage) = b0 + b1 * log(workers per establishment)
  #                         + b2 * log(establishments) + industry effect
  # --- STEP 7: Fit lm() Model -------------------------------------------------
  my_lm        <- lm(log(annual_avg_wkly_wage) ~ log(workers_per_estab) + log(annual_avg_estabs) + industry,
                     data = qcew_clean)
  my_lm_glance <- broom::glance(my_lm)
  my_lm_tidy   <- broom::tidy(my_lm)
  my_lm_aug    <- broom::augment(my_lm, data = qcew_clean)

  # Two smaller models, also fitted once, only to show where the R-squared comes from
  r2_industry_only <- summary(lm(log(annual_avg_wkly_wage) ~ industry, data = qcew_clean))$r.squared
  r2_size_only     <- summary(lm(log(annual_avg_wkly_wage) ~ log(workers_per_estab) + log(annual_avg_estabs),
                                 data = qcew_clean))$r.squared

  ref_industry <- my_lm$xlevels$industry[1]   # baseline category (first alphabetically)
  coefs        <- coef(my_lm)
  # --- END STEP 7 -------------------------------------------------------------

  output$lm_equation <- renderUI({
    example <- "Information Tech Media"
    b_ex    <- coefs[[paste0("industry", example)]]
    HTML(sprintf(
      "<p style='color: #4a5568;'><b>Fitted equation:</b> log(weekly wage) = %.2f + %.3f x log(workers per establishment) + %.3f x log(establishments) + industry effect (coefficient table below; baseline industry: %s). Example: %s adds %.2f, which multiplies the predicted wage by exp(%.2f) = %.1f.</p><p style='color: #4a5568;'><b>Where the fit comes from:</b> industry alone explains %s of the variation in log weekly wages, the two size variables alone explain %s, and together they explain %s. The model is mostly an industry model; size matters, but far less.</p>",
      coefs[["(Intercept)"]], coefs[["log(workers_per_estab)"]], coefs[["log(annual_avg_estabs)"]],
      ref_industry, example, b_ex, b_ex, exp(b_ex),
      pct(100 * r2_industry_only), pct(100 * r2_size_only), pct(100 * my_lm_glance$r.squared)
    ))
  })

  output$kpi_r2 <- renderValueBox({
    valueBox(sprintf("%.3f", my_lm_glance$r.squared),
             sprintf("R² (adjusted R²: %.3f; residual standard error: %.3f log points)",
                     my_lm_glance$adj.r.squared, my_lm_glance$sigma),
             color = "light-blue", width = NULL)
  })
  output$kpi_n <- renderValueBox({
    valueBox(comma(my_lm_glance$nobs),
             sprintf("Model sample size (N): county-industry rows, %s counties x %d industries",
                     comma(n_distinct(qcew_clean$area_fips)), n_distinct(qcew_clean$industry)),
             color = "teal", width = NULL)
  })
  output$kpi_fstat <- renderValueBox({
    valueBox(comma(my_lm_glance$statistic, accuracy = 1),
             sprintf("F-statistic on %d and %s degrees of freedom; p-value %s",
                     as.integer(my_lm_glance$df), comma(my_lm_glance$df.residual), fmt_p(my_lm_glance$p.value)),
             color = "green", width = NULL)
  })

  output$lm_coef_table <- renderTable({
    my_lm_tidy |>
      mutate(
        Term = case_when(
          term == "(Intercept)"            ~ "(Intercept)",
          term == "log(workers_per_estab)" ~ "log(workers per establishment)",
          term == "log(annual_avg_estabs)" ~ "log(establishments)",
          TRUE                             ~ paste("Industry:", str_remove(term, "^industry"))
        ),
        meaning = case_when(
          term == "(Intercept)" ~ sprintf(
            "Starting point: %s with 1 establishment of 1 worker (exp = %s a week). Not a realistic county; the other rows adjust it.",
            ref_industry, usd(exp(estimate))),
          term == "log(workers_per_estab)" ~ sprintf(
            "Doubling workers per establishment goes with %s weekly pay, holding the number of establishments and the industry fixed.",
            pct_sign(100 * (2^estimate - 1))),
          term == "log(annual_avg_estabs)" ~ sprintf(
            "Doubling the number of establishments (a larger local market) goes with %s weekly pay, holding workplace size and the industry fixed.",
            pct_sign(100 * (2^estimate - 1))),
          TRUE ~ sprintf("At the same size, pays %.1f times %s (%s).",
                         exp(estimate), ref_industry, pct_sign(100 * (exp(estimate) - 1), 0))
        )
      ) |>
      transmute(
        Term,
        Estimate                 = sprintf("%.3f", estimate),
        `Std. Error`             = sprintf("%.4f", std.error),
        `t-statistic`            = sprintf("%.1f", statistic),
        `p-value`                = fmt_p(p.value),
        `Plain-English meaning`  = meaning
      )
  }, striped = TRUE, width = "100%", align = "lrrrrl")

  # Live prediction: only predict() is reactive; the model above is never refitted
  prediction <- reactive({
    validate(
      need(is.numeric(input$pred_estabs) && !is.na(input$pred_estabs) &&
             input$pred_estabs >= 1 && input$pred_estabs <= 5000,
           "Enter a number of establishments between 1 and 5,000."),
      need(!is.null(input$pred_wpe) && !is.null(input$pred_industry), "Choose the prediction inputs.")
    )
    user_row <- tibble(
      workers_per_estab = input$pred_wpe,
      annual_avg_estabs = input$pred_estabs,
      industry          = input$pred_industry
    )
    ci <- predict(my_lm, newdata = user_row, interval = "confidence", level = 0.95)   # average county
    pi <- predict(my_lm, newdata = user_row, interval = "prediction", level = 0.95)   # one single county
    # The model predicts log(weekly wage); exp() converts every number back to dollars
    list(fit     = exp(ci[1, "fit"]),
         ci_low  = exp(ci[1, "lwr"]), ci_high = exp(ci[1, "upr"]),
         pi_low  = exp(pi[1, "lwr"]), pi_high = exp(pi[1, "upr"]))
  })

  # Range of each input actually seen in the chosen industry (middle 98% of counties)
  input_ranges <- reactive({
    d <- qcew_clean |> filter(industry == input$pred_industry)
    list(estabs = quantile(d$annual_avg_estabs, c(0.01, 0.99)),
         wpe    = quantile(d$workers_per_estab, c(0.01, 0.99)),
         # size of the county where the "middle" worker of this industry works
         half_of_workers_above = {
           sizes <- sort(d$annual_avg_emplvl)
           sizes[which(cumsum(sizes) >= sum(sizes) / 2)[1]]
         })
  })

  output$pred_inputs_note <- renderUI({
    r <- input_ranges()
    p(HTML(sprintf(
      "In %s, the middle 98%% of counties have %s to %s establishments and %.0f to %.0f workers per establishment. Inputs outside those ranges are extrapolations.",
      input$pred_industry,
      comma(r$estabs[[1]], accuracy = 1), comma(r$estabs[[2]], accuracy = 1), r$wpe[[1]], r$wpe[[2]]
    )), style = "font-size: 12px; color: #64748b; margin-bottom: 0;")
  })

  output$pred_table <- renderTable({
    pr    <- prediction()
    r     <- input_ranges()
    bench <- task3_tbl |> filter(industry == input$pred_industry)
    jobs  <- input$pred_estabs * input$pred_wpe

    # Say plainly when the inputs are outside what the data cover for this industry
    outside <- c(
      if (input$pred_estabs < r$estabs[[1]] || input$pred_estabs > r$estabs[[2]])
        sprintf("%s establishments (typical: %s to %s)", comma(input$pred_estabs),
                comma(r$estabs[[1]], accuracy = 1), comma(r$estabs[[2]], accuracy = 1)),
      if (input$pred_wpe < r$wpe[[1]] || input$pred_wpe > r$wpe[[2]])
        sprintf("%s workers per establishment (typical: %.0f to %.0f)", comma(input$pred_wpe), r$wpe[[1]], r$wpe[[2]])
    )
    typical <- if (length(outside) == 0) {
      "Yes: both inputs are inside the middle 98% of counties in this industry"
    } else {
      paste0("No, this is an extrapolation: ", paste(outside, collapse = " and "),
             ". Treat the prediction with extra caution")
    }
    # The average worker is in a far larger county than most inputs describe: explain the gap
    # whenever the county described here is less than half that size
    vs_worker <- if (jobs < r$half_of_workers_above / 2) {
      sprintf("%s (prediction is %s. Not a like-for-like comparison: half of this industry's workers are in counties with at least %s such jobs, against %s here)",
              usd(bench$weighted_avg), pct_sign(100 * (pr$fit / bench$weighted_avg - 1)),
              comma(r$half_of_workers_above), comma(jobs))
    } else {
      sprintf("%s (prediction is %s vs. the average worker)", usd(bench$weighted_avg),
              pct_sign(100 * (pr$fit / bench$weighted_avg - 1)))
    }

    tibble(
      Metric = c(
        "Predicted average weekly wage",
        "95% confidence interval (average of all counties like this)",
        "95% prediction interval (one single county like this)",
        "Are these inputs typical for the industry?",
        "Benchmark: actual median county in this industry",
        "Benchmark: actual average worker in this industry",
        "Implied county employment in this industry"
      ),
      Value = c(
        usd(pr$fit),
        sprintf("%s to %s", usd(pr$ci_low), usd(pr$ci_high)),
        sprintf("%s to %s", usd(pr$pi_low), usd(pr$pi_high)),
        typical,
        sprintf("%s (prediction is %s vs. the median county)", usd(bench$county_median),
                pct_sign(100 * (pr$fit / bench$county_median - 1))),
        vs_worker,
        sprintf("%s establishments x %s workers = %s workers", comma(input$pred_estabs),
                comma(input$pred_wpe), comma(jobs))
      )
    )
  }, striped = TRUE, width = "100%")

  output$pred_note <- renderUI({
    pr    <- prediction()
    small <- my_lm_aug$annual_avg_emplvl < 50
    HTML(sprintf(
      "The confidence interval (%s to %s) is about the <i>average</i> wage of all counties with these inputs; it is narrow because the model is fitted on %s rows. The prediction interval (%s to %s) is about <i>one</i> county, and its top is %.1f times its bottom: counties in the same industry and of the same size still differ by about %s either way (residual standard error %.3f log points). Quoting only the confidence interval would make the prediction look far more precise than it is. Both intervals also assume the same spread for every county, which the residual plot below contradicts: rows with fewer than 50 workers scatter more (residual SD %.2f against %.2f), so for a small county the real range is wider than shown and for a large one it is narrower.",
      usd(pr$ci_low), usd(pr$ci_high), comma(my_lm_glance$nobs),
      usd(pr$pi_low), usd(pr$pi_high), pr$pi_high / pr$pi_low,
      pct(100 * (exp(my_lm_glance$sigma) - 1), 0), my_lm_glance$sigma,
      sd(my_lm_aug$.resid[small]), sd(my_lm_aug$.resid[!small])
    ))
  })

  output$pred_plot <- renderPlot({
    plot_prediction(input$pred_industry, prediction(), plot_width("pred_plot"))
  }, res = 96)

  output$lm_trend_plot <- renderPlot({
    plot_lm_trend(input$pred_industry, plot_width("lm_trend_plot"))
  }, res = 96)

  output$insight_trend <- renderUI({
    # One-predictor slopes (covariance / variance), pooled and within the chosen industry
    slope <- function(d) cov(log(d$workers_per_estab), log(d$annual_avg_wkly_wage)) / var(log(d$workers_per_estab))
    corr  <- function(d) cor(log(d$workers_per_estab), log(d$annual_avg_wkly_wage))
    sel   <- qcew_clean |> filter(industry == input$pred_industry)
    by_industry <- qcew_clean |>
      group_by(industry) |>
      summarise(median_wage = median(annual_avg_wkly_wage), median_size = median(workers_per_estab), .groups = "drop")
    low  <- by_industry |> slice_min(median_wage, n = 1, with_ties = FALSE)
    high <- by_industry |> slice_max(median_wage, n = 1, with_ties = FALSE)
    HTML(sprintf(
      "Pooling all industries, workplace size looks unrelated to pay: the black line is flat (r = %.2f; doubling size goes with %s pay). That is misleading. The lowest-paying industry, %s, runs larger workplaces (median %.1f workers) than the highest-paying one, %s (%.1f), which cancels the pattern (Simpson's paradox). <b>Within %s the line %s:</b> doubling workers per establishment goes with %s pay (r = %.2f). This is why industry has to be in the model; with industry and the number of establishments held fixed, the full model puts the effect at %s per doubling.",
      corr(qcew_clean), pct_sign(100 * (2^slope(qcew_clean) - 1)),
      low$industry, low$median_size, high$industry, high$median_size,
      input$pred_industry, if (slope(sel) > 0) "slopes up" else "does not slope up",
      pct_sign(100 * (2^slope(sel) - 1)), corr(sel),
      pct_sign(100 * (2^coefs[["log(workers_per_estab)"]] - 1))
    ))
  })

  output$lm_resid_plot <- renderPlot({
    plot_lm_resid(my_lm_aug, plot_width("lm_resid_plot"))
  }, res = 96)

  output$insight_resid <- renderUI({
    small <- my_lm_aug$annual_avg_emplvl < 50
    worst <- my_lm_aug |> slice_max(abs(.resid), n = 1, with_ties = FALSE)
    # Average residual in each tenth of the fitted values: all close to zero if there is no curve
    by_tenth <- my_lm_aug |>
      group_by(tenth = ntile(.fitted, 10)) |>
      summarise(mean_resid = mean(.resid), .groups = "drop")
    HTML(sprintf(
      "<b>Linearity:</b> the residuals center on zero along the whole range of fitted wages with no curve (the average residual stays within %.2f log points of zero in every tenth of the fitted values), so the log-log form is reasonable. The vertical stripes are the %d industries. <b>Spread:</b> it is not constant. Rows with fewer than 50 workers (orange) have a residual standard deviation of %.2f log points against %.2f for larger ones, so predictions for tiny county-industries are much less reliable. <b>Outliers:</b> %s of rows miss by more than 0.5 log points (a factor of %.2f); the largest miss is %s in %s, which paid %s a week against a predicted %s.%s <b>Limitations:</b> county-industry cells that BLS keeps confidential are missing, so the model only describes cells large enough to be published; it has no cost-of-living or regional term and uses a single year; the coefficients describe associations, not causes.",
      max(abs(by_tenth$mean_resid)), n_distinct(qcew_clean$industry), sd(my_lm_aug$.resid[small]), sd(my_lm_aug$.resid[!small]),
      pct(100 * mean(abs(my_lm_aug$.resid) > 0.5)), exp(0.5),
      worst$industry, worst$county_label, usd(worst$annual_avg_wkly_wage), usd(exp(worst$.fitted)),
      if (worst$wage_anomaly) {
        sprintf(" That is not a modelling failure: the same county and industry paid %s a week in 2023, so the 2024 figure (%s times higher) is almost certainly a reporting anomaly or a one-off payment. It is one of %d values flagged in the data audit; all are kept, and each is a single row among %s.",
                usd(worst$wkly_wage_2023), formatC(worst$wage_vs_2023, format = "f", digits = 1),
                nrow(wage_anomalies), comma(nrow(my_lm_aug)))
      } else ""
    ))
  })

  # Tab 1 "Short Answers": placed here because Q4 quotes the model fitted above
  output$key_findings <- renderUI({
    last_date <- max(ts_wide$date)
    g15  <- growth_between("2015-01-01", last_date)
    g20  <- growth_between("2020-01-01", last_date)
    top  <- task3_tbl[1, ]
    wage_range <- qcew_clean |>
      filter(industry == top$industry, annual_avg_emplvl >= 50) |>
      summarise(p10 = quantile(annual_avg_wkly_wage, 0.10), p90 = quantile(annual_avg_wkly_wage, 0.90))
    tags$ol(
      tags$li(HTML(sprintf(
        "<b>Yes, but modestly.</b> Real hourly pay rose %s over the period (%s to %s). The 2021-2025 average is %s an hour above the 2015-2019 average, a statistically significant difference (Welch t-test, %s).",
        pct(real_wage_growth), usd(first_month$Real_Wage, 0.01), usd(last_month$Real_Wage, 0.01),
        usd(my_test_summary$estimate, 0.01), p_text(my_test_summary$p.value)))),
      tags$li(HTML(sprintf(
        "<b>It depends on where you start.</b> Since Jan 2015 (pay %s): %s. Since Jan 2020 (pay %s): %s.",
        pct_sign(g15[["Avg_Hourly_Earnings_Private"]]), compare_costs_to_pay(g15),
        pct_sign(g20[["Avg_Hourly_Earnings_Private"]]), compare_costs_to_pay(g20)))),
      tags$li(HTML(sprintf(
        "<b>Strong, and over.</b> Quits per layoff peaked at %.2f in %s (2019 average: %.2f) and were back to %.2f by %s. Unemployment does tend to be lower when openings are higher (r = %.2f on monthly data), %s (r = %.2f, %s), and since 2021 the monthly link is weak (r = %.2f, %s).",
        q2l_peak$quits_to_layoffs, fmt_month(q2l_peak$date), q2l_2019, last_month$quits_to_layoffs, fmt_month(last_month$date),
        cor_all_summary$estimate,
        if (cor_annual_summary$p.value < 0.05) "and the link is still significant with one value per year"
        else "but the evidence is not conclusive: with one value per year the link is not statistically significant",
        cor_annual_summary$estimate, p_text(cor_annual_summary$p.value),
        cor_post_summary$estimate, p_text(cor_post_summary$p.value)))),
      tags$li(HTML(sprintf(
        "<b>A lot, and industry explains most of it.</b> In %s alone, a county at the 90th percentile pays %s a week against %s at the 10th (counties with at least 50 workers). Industry alone explains %s of the variation in log weekly wages across all county-industry rows; adding business size raises that to %s.",
        top$industry, usd(wage_range$p90), usd(wage_range$p10),
        pct(100 * r2_industry_only, 0), pct(100 * my_lm_glance$r.squared, 0)))),
      tags$li(HTML(sprintf(
        "<b>%s, and yes.</b> Its typical worker earns %s a week, %s more than its typical county (%s). The 100 largest of %s counties hold %s of all jobs but %s of %s jobs.",
        top$industry, usd(top$weighted_avg), pct(top$gap_pct, 0), usd(top$county_median),
        comma(n_distinct(qcew_total$area_fips)), pct(top100_total_share, 0), pct(top$top100_share, 0), top$industry)))
    )
  })
}

# ==============================================================================
# 4. LAUNCH THE APP
# ==============================================================================
shinyApp(ui, server)
