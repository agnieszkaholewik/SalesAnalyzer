#' Load Sales Data
#'
#' Reads the train, stores, and holidays datasets and joins them into a single tibble.
#'
#' @param train_path Character string. Path to train.csv.
#' @param stores_path Character string. Path to stores.csv.
#' @param holidays_path Character string. Path to holidays_events.csv.
#' @return A joined tibble containing sales, store, and holiday information.
#' @import dplyr readr
#' @export
load_sales_data <- function(train_path, stores_path, holidays_path) {
  train <- read_csv(train_path, show_col_types = FALSE)
  stores <- read_csv(stores_path, show_col_types = FALSE)
  holidays <- read_csv(holidays_path, show_col_types = FALSE) %>%
    rename(holiday_type = type)

  # Join datasets
  joined_data <- train %>%
    left_join(stores, by = "store_nbr") %>%
    left_join(holidays, by = "date")

  return(joined_data)
}

#' Validate Sales Time Series
#'
#' Checks data quality: missing values, duplicates, date formats, and negative sales.
#'
#' @param df A data frame containing sales data.
#' @return A list with validation report elements.
#' @import dplyr
#' @export
validate_sales_ts <- function(df) {
  report <- list()

  # Check for missing values
  report$missing_values <- sum(is.na(df))

  # Check for duplicated rows
  report$duplicates <- sum(duplicated(df))

  # Check date formatting
  report$is_date_valid <- inherits(df$date, "Date") || inherits(df$date, "POSIXt")

  # Check value ranges (sales shouldn't be negative)
  if("sales" %in% colnames(df)) {
    report$negative_sales <- sum(df$sales < 0, na.rm = TRUE)
  }

  # Check frequency consistency (simple check for gaps)
  dates_sorted <- sort(unique(df$date))
  expected_diff <- diff(dates_sorted)
  report$inconsistent_frequency <- length(unique(expected_diff)) > 1

  return(report)
}

#' Clean Sales Time Series
#'
#' Handles NAs, removes duplicates, sorts data, and aggregates by time if specified.
#'
#' @param df A data frame with sales data.
#' @param agg_level Character. Time aggregation level: "day", "week", or "month".
#' @return A cleaned and optionally aggregated data frame.
#' @import dplyr lubridate tidyr
#' @export
clean_sales_ts <- function(df, agg_level = "day") {
  # Remove duplicates and sort
  df_clean <- df %>%
    distinct() %>%
    arrange(date)

  # Handle NAs (fill numeric with 0, or use more advanced imputation)
  df_clean <- df_clean %>%
    mutate(sales = replace_na(sales, 0))

  # Time aggregation
  if (agg_level != "day") {
    df_clean <- df_clean %>%
      mutate(date = floor_date(date, unit = agg_level)) %>%
      group_by(date, store_nbr, family, city, state, type) %>%
      summarise(
        sales = sum(sales, na.rm = TRUE),
        onpromotion = sum(onpromotion, na.rm = TRUE),
        .groups = "drop"
      )
  }

  return(df_clean)
}
