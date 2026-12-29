# Cyclistic Bike-Share Case Study: How Do Members and Casual Riders Use Bikes Differently?

A capstone-style analysis of one full year (2024) of Cyclistic trip data, done in **R**. The project follows the six-step data analysis process: **Ask, Prepare, Process, Analyze, Share, Act**.

> Cyclistic is a fictional company. The trip data is real public data from Divvy (Chicago), provided by Motivate International Inc. under its [data license](https://divvybikes.com/data-license-agreement).

---

## Table of contents

1. [Scenario](#scenario)
2. [Ask: business task](#ask-business-task)
3. [Prepare: data sources](#prepare-data-sources)
4. [Process: cleaning and transformation](#process-cleaning-and-transformation)
5. [Analyze: approach](#analyze-approach)
6. [Share: visualizations and key findings](#share-visualizations-and-key-findings)
7. [Act: recommendations](#act-recommendations)
8. [Repository structure](#repository-structure)
9. [How to run](#how-to-run)
10. [Tools](#tools)

---

## Scenario

I am a junior data analyst on the marketing analytics team at Cyclistic, a bike-share company in Chicago. Cyclistic launched in 2016 and now runs a fleet of 5,824 geotracked bikes across 692 stations. Bikes can be unlocked at one station and returned to any other.

Cyclistic has three pricing plans:

- **Casual riders** buy single-ride or full-day passes.
- **Annual members** buy an annual membership.

Finance has found that annual members are much more profitable than casual riders. Lily Moreno, the director of marketing, believes future growth depends on **converting casual riders into annual members**. Casual riders already know the program and have chosen it for their trips, so they are a better target than all-new customers.

The Cyclistic executive team must approve any recommendation, so findings need to be backed by data and clear visualizations.

## Ask: business task

Three questions guide the marketing program:

1. How do annual members and casual riders use Cyclistic bikes differently?
2. Why would casual riders buy annual memberships?
3. How can Cyclistic use digital media to influence casual riders to become members?

**This project answers question 1.**

**Business task:** Identify how annual members and casual riders differ in their use of Cyclistic bikes, using 2024 trip data, so the marketing team can design strategies to convert casual riders into members.

**Stakeholders:**

- Lily Moreno, director of marketing
- Cyclistic marketing analytics team
- Cyclistic executive team (final approval)

## Prepare: data sources

- **Source:** Cyclistic (Divvy) historical trip data, published by Motivate International Inc. at <https://divvy-tripdata.s3.amazonaws.com/index.html>.
- **Period:** January to December 2024, twelve monthly files.
- **Format:** one CSV per month.
- **Key fields:** `ride_id`, `rideable_type`, `started_at`, `ended_at`, start and end station names and IDs, start and end coordinates, and `member_casual` (rider type).
- **Privacy:** the data has no personally identifiable information. It is not possible to link rides to individuals, check where casual riders live, or tell whether they bought multiple single passes.
- **Credibility (ROCCC):** the data is first-party, public and comprehensive for the period. Known limits are listed in the cleaning section below.

> Raw data files are not stored in this repository because of their size. See [How to run](#how-to-run) for where to download them.

## Process: cleaning and transformation

Done in R, in [r_script.R](r_script.R):

1. Download the 12 monthly files and import the columns needed for the analysis, with fixed column types.
2. Combine them into one data frame for the full year.
3. Read `started_at` and `ended_at` as date-times.
4. Remove bad records:
   - duplicate `ride_id` values
   - rows missing `started_at`, `ended_at` or `member_casual`
   - rides shorter than 1 minute or longer than 24 hours
5. Create derived columns:
   - `ride_length_min`: `ended_at` minus `started_at`, in minutes
   - `day_of_week`: day the ride started
   - `month`: month the ride started
   - `hour`: hour the ride started
   - `is_weekend`: whether the ride started on a Saturday or Sunday
6. Keep rides with missing station names, which are excluded only from the station ranking.
7. Verify the clean data and log row counts before and after in `output/cleaning_log.csv`.

## Analyze: approach

Descriptive analysis comparing `member_casual` groups:

- Number of rides by rider type
- Mean, median and max `ride_length` by rider type
- Rides by day of week and by hour of day
- Rides by month (seasonality across 2024)
- Preferred `rideable_type`
- Most popular start stations for casual riders
- Weekday vs. weekend patterns

Summary tables are exported from R to `output/` for further use.

## Share: visualizations and key findings

| 2024 measure | Casual riders | Members |
| --- | --- | --- |
| Rides | 2.08 million (36%) | 3.64 million (64%) |
| Average / median ride length | 21.6 / 12.4 min | 12.4 / 8.8 min |
| Weekend share of rides | 38% | 24% |
| Busiest day | Saturday | Wednesday |
| September rides compared with January | about 14 times | about 4 times |

- Time of day: on weekdays, members peak sharply at 8 am and 5 pm. Casual riders also peak at 5 pm, but have only a small morning bump. On weekends both groups ride mostly around midday and afternoon.
- Ride length: casual rides are longer every day of the week, especially at weekends (about 25 minutes). Member rides stay between about 12 and 14 minutes.
- Bike type: this barely separates the groups, as about half of each group's rides are electric. Casual riders do keep classic bikes much longer (29 minutes against 13).

Charts are saved in the `visuals/` folder and embedded here:

![Rides by time of day](visuals/rides_by_hour.png)

![Average length of rides by day of week](visuals/avg_length_by_day.png)

![Bikes' type share](visuals/bike_type_share.png)

## Act: recommendations

Top three recommendations to convert casual riders into annual members:

1. **Offer a membership that fits weekend and leisure riding**, such as a weekend or summer-season membership with longer included ride times.
   - *Finding:* 38% of casual rides are on weekends, against 24% for members, and casual rides average 21.6 minutes against 12.4.
2. **Time the conversion campaign for spring and early summer.** Start around March or April, so riders can join before the busiest months.
   - *Finding:* casual rides climb from about 24,000 in January to 334,000 in September.
3. **Target casual riders where and when they ride.** Use station signage and location-based digital ads at the top casual stations, such as Streeter Dr & Grand Ave, and send a separate commuting message to riders active around 5 pm on weekdays.
   - *Finding:* the busiest casual start stations are mostly lakefront and visitor spots, and casual riding has a clear weekday 5 pm peak.

These are ideas to test. The data shows how people ride, but not why, what they pay or whether they live locally. Many riders at visitor spots may be tourists, so check pricing and survey casual riders before spending much.

**Possible next steps:** extra data such as pricing or rider surveys, to answer why casual riders would buy a membership (question 2).

## Repository structure

```text
.
├── README.md
├── r_script.R          # full analysis: download, clean, analyze, chart, export
├── data/               # monthly 2024 CSVs, downloaded by the script (not committed)
├── visuals/            # exported charts (PNG)
└── output/             # summary tables exported from R (CSV)
```

## How to run

1. Install R (4.x) and, optionally, RStudio or VS Code with the R extension.
2. Run the analysis script. It installs any missing packages (`tidyverse`, `lubridate`, `scales`) and downloads the 2024 data into `data/`. From a local clone:

   ```r
   source("r_script.R")
   ```

   Or straight from GitHub:

   ```r
   source("https://raw.githubusercontent.com/aabdelhamid-dot/cyclistic-bikeshare-case-study/main/r_script.R")
   ```

The script creates `data/`, `output/` and `visuals/` in the current working directory (check it with `getwd()`).

## Tools

- **R**: `tidyverse` (`dplyr`, `readr`, `ggplot2`), `lubridate`, `scales`
- **Git and GitHub**: version control and sharing

## Author

Prepared as a portfolio case study following the Ask, Prepare, Process, Analyze, Share, Act framework.
