# =============================================================================
# Cyclistic bike-share case study: how do annual members and casual riders
# use Cyclistic bikes differently?  (full year 2024)
#
# Steps follow the case study roadmap: Prepare -> Process -> Analyze -> Share
#   1. Download and import the 12 monthly trip files
#   2. Combine them into one data frame
#   3. Clean the data and add ride_length, day_of_week, month, hour
#   4. Descriptive analysis (members vs. casual riders)
#   5. Visualizations
#   6. Export summary files
#
# Run from the folder where you want data/, output/ and visuals/ to be created
# (check with getwd()).
# =============================================================================

# ---- 0. Setup ---------------------------------------------------------------
packages <- c("tidyverse", "lubridate", "scales")
to_install <- setdiff(packages, rownames(installed.packages()))
if (length(to_install) > 0) install.packages(to_install)

library(tidyverse)
library(lubridate)
library(scales)

for (d in c("data", "output", "visuals")) dir.create(d, showWarnings = FALSE)

# Cleaning thresholds (change here if you want different rules)
MIN_RIDE_SECONDS <- 60          # drop rides shorter than 1 minute (false starts/tests)
MAX_RIDE_HOURS   <- 24          # drop rides longer than 24 hours (lost or unreturned bikes)

# Colours: casual vs. member (colour-blind friendly)
rider_colours <- c(casual = "#E69F00", member = "#0072B2")

# ---- 1. Prepare: download the 2024 monthly files ----------------------------
# Source: https://divvy-tripdata.s3.amazonaws.com/index.html
# Data provided by Motivate International Inc. under the Divvy data license.
months   <- sprintf("2024%02d", 1:12)
base_url <- "https://divvy-tripdata.s3.amazonaws.com/"

for (m in months) {
  zip_file <- file.path("data", paste0(m, "-divvy-tripdata.zip"))
  csv_file <- file.path("data", paste0(m, "-divvy-tripdata.csv"))
  if (!file.exists(csv_file)) {
    message("Downloading ", m, " ...")
    download.file(paste0(base_url, m, "-divvy-tripdata.zip"),
                  destfile = zip_file, mode = "wb", quiet = TRUE)
    unzip(zip_file, exdir = "data")
    unlink(file.path("data", "__MACOSX"), recursive = TRUE)
  }
}

# ---- 2. Import and combine --------------------------------------------------
# Only the columns needed for the analysis are read, to save memory.
keep_cols <- cols_only(
  ride_id            = col_character(),
  rideable_type      = col_character(),
  started_at         = col_datetime(),
  ended_at           = col_datetime(),
  start_station_name = col_character(),
  end_station_name   = col_character(),
  member_casual      = col_character()
)

csv_files <- list.files("data", pattern = "^2024.*divvy-tripdata\\.csv$", full.names = TRUE)
stopifnot("Expected 12 monthly files in data/" = length(csv_files) == 12)

trips_raw <- map_dfr(csv_files, read_csv, col_types = keep_cols)

cat("\nRows imported:", comma(nrow(trips_raw)), "\n")

# ---- 3. Process: clean and transform ----------------------------------------
# Quick data checks before cleaning
cat("\nMissing values per column (raw):\n")
print(colSums(is.na(trips_raw)))
cat("\nrider types:", paste(unique(trips_raw$member_casual), collapse = ", "), "\n")
cat("bike types:", paste(unique(trips_raw$rideable_type), collapse = ", "), "\n")

trips <- trips_raw |>
  distinct(ride_id, .keep_all = TRUE) |>                       # remove duplicate rides
  filter(!is.na(started_at), !is.na(ended_at),
         !is.na(member_casual)) |>                             # drop rows missing key fields
  mutate(
    ride_length_min = as.numeric(difftime(ended_at, started_at, units = "mins")),
    day_of_week     = wday(started_at, label = TRUE, abbr = FALSE, week_start = 1),
    month           = month(started_at, label = TRUE, abbr = TRUE),
    hour            = hour(started_at),
    is_weekend      = day_of_week %in% c("Saturday", "Sunday"),
    member_casual   = factor(member_casual, levels = c("casual", "member")),
    rideable_type   = str_replace(rideable_type, "_bike$", "")  # classic / electric / docked
  ) |>
  filter(ride_length_min >= MIN_RIDE_SECONDS / 60,             # remove negative / very short rides
         ride_length_min <= MAX_RIDE_HOURS * 60)               # remove extremely long rides

# Document what was removed
cleaning_log <- tibble(
  step = c("Rows imported", "Rows after cleaning", "Rows removed", "Percent removed"),
  value = c(nrow(trips_raw), nrow(trips), nrow(trips_raw) - nrow(trips),
            round(100 * (nrow(trips_raw) - nrow(trips)) / nrow(trips_raw), 2))
)
print(cleaning_log)
write_csv(cleaning_log, "output/cleaning_log.csv")

# Verify the clean data
glimpse(trips)
summary(trips$ride_length_min)
stopifnot(!anyDuplicated(trips$ride_id), all(trips$ride_length_min > 0))

# ---- 4. Analyze: descriptive analysis ---------------------------------------
# 4a. Overall: rides, mean, median, max ride length by rider type
overall <- trips |>
  group_by(member_casual) |>
  summarise(
    rides            = n(),
    share_of_rides   = n() / nrow(trips),
    mean_length_min  = mean(ride_length_min),
    median_length_min = median(ride_length_min),
    max_length_min   = max(ride_length_min),
    .groups = "drop"
  )
print(overall)

# 4b. By day of week
by_day <- trips |>
  group_by(member_casual, day_of_week) |>
  summarise(rides = n(), avg_length_min = mean(ride_length_min), .groups = "drop")

# 4c. By month (seasonality)
by_month <- trips |>
  group_by(member_casual, month) |>
  summarise(rides = n(), avg_length_min = mean(ride_length_min), .groups = "drop")

# 4d. By hour of day, weekday vs. weekend
by_hour <- trips |>
  mutate(period = if_else(is_weekend, "Weekend", "Weekday")) |>
  group_by(member_casual, period, hour) |>
  summarise(rides = n(), .groups = "drop")

# 4e. By bike type
by_bike <- trips |>
  group_by(member_casual, rideable_type) |>
  summarise(rides = n(), avg_length_min = mean(ride_length_min), .groups = "drop") |>
  group_by(member_casual) |>
  mutate(share = rides / sum(rides)) |>
  ungroup()

# 4f. Most popular start stations for casual riders (rides with a station name only)
top_casual_stations <- trips |>
  filter(member_casual == "casual", !is.na(start_station_name)) |>
  count(start_station_name, sort = TRUE, name = "rides") |>
  slice_head(n = 15)

# 4g. Weekend share
weekend_share <- trips |>
  group_by(member_casual) |>
  summarise(weekend_share = mean(is_weekend), .groups = "drop")

print(weekend_share)
print(top_casual_stations)

# ---- 5. Share: visualizations -----------------------------------------------
theme_cyclistic <- theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "top",
        panel.grid.minor = element_blank())

caption_text <- "Source: Cyclistic (Divvy) trip data, Jan-Dec 2024"

save_plot <- function(p, name, w = 9, h = 5.5) {
  ggsave(file.path("visuals", paste0(name, ".png")), p, width = w, height = h, dpi = 150, bg = "white")
  p
}

# 5a. Rides by day of week
p1 <- ggplot(by_day, aes(day_of_week, rides, fill = member_casual)) +
  geom_col(position = "dodge") +
  scale_fill_manual(values = rider_colours, name = NULL) +
  scale_y_continuous(labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Number of rides by day of week",
       subtitle = "Members ride most on weekdays; casual riders peak at weekends",
       x = NULL, y = "Rides", caption = caption_text) +
  theme_cyclistic
save_plot(p1, "rides_by_day")

# 5b. Average ride length by day of week
p2 <- ggplot(by_day, aes(day_of_week, avg_length_min, fill = member_casual)) +
  geom_col(position = "dodge") +
  scale_fill_manual(values = rider_colours, name = NULL) +
  labs(title = "Average ride length by day of week",
       x = NULL, y = "Minutes", caption = caption_text) +
  theme_cyclistic
save_plot(p2, "avg_length_by_day")

# 5c. Rides by month
p3 <- ggplot(by_month, aes(month, rides, colour = member_casual, group = member_casual)) +
  geom_line(linewidth = 1.2) + geom_point(size = 2) +
  scale_colour_manual(values = rider_colours, name = NULL) +
  scale_y_continuous(labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Monthly rides in 2024", x = NULL, y = "Rides", caption = caption_text) +
  theme_cyclistic
save_plot(p3, "rides_by_month")

# 5d. Rides by hour, weekday vs. weekend
p4 <- ggplot(by_hour, aes(hour, rides, colour = member_casual)) +
  geom_line(linewidth = 1.1) +
  facet_wrap(~period) +
  scale_colour_manual(values = rider_colours, name = NULL) +
  scale_x_continuous(breaks = seq(0, 23, 3)) +
  scale_y_continuous(labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Rides by hour of day", x = "Hour of day", y = "Rides", caption = caption_text) +
  theme_cyclistic
save_plot(p4, "rides_by_hour", w = 10)

# 5e. Bike type share
p5 <- ggplot(by_bike, aes(member_casual, share, fill = rideable_type)) +
  geom_col() +
  scale_y_continuous(labels = label_percent()) +
  scale_fill_brewer(palette = "Set2", name = "Bike type") +
  labs(title = "Bike type used", x = NULL, y = "Share of rides", caption = caption_text) +
  theme_cyclistic
save_plot(p5, "bike_type_share", w = 7)

# 5f. Top start stations for casual riders
p6 <- top_casual_stations |>
  mutate(start_station_name = fct_reorder(start_station_name, rides)) |>
  ggplot(aes(rides, start_station_name)) +
  geom_col(fill = rider_colours[["casual"]]) +
  scale_x_continuous(labels = label_number(scale_cut = cut_short_scale())) +
  labs(title = "Top 15 start stations for casual riders",
       x = "Rides", y = NULL, caption = caption_text) +
  theme_cyclistic
save_plot(p6, "top_casual_stations", w = 10, h = 6)

# ---- 6. Export summary files ------------------------------------------------
write_csv(overall,             "output/summary_overall.csv")
write_csv(by_day,              "output/summary_by_day.csv")
write_csv(by_month,            "output/summary_by_month.csv")
write_csv(by_hour,             "output/summary_by_hour.csv")
write_csv(by_bike,             "output/summary_by_bike_type.csv")
write_csv(top_casual_stations, "output/top_casual_start_stations.csv")
write_csv(weekend_share,       "output/weekend_share.csv")

message("\nDone. Summary tables are in output/, charts are in visuals/.")
