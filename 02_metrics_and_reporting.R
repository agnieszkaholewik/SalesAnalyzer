#' Compute Sales Metrics
#'
#' Calculates total sales, average sales, rolling average, variance, promotion share, etc.
#'
#' @param df A data frame containing at least 'date', 'sales', and 'onpromotion'.
#' @param window_size Integer. Window size for moving average (default 7).
#' @return A list of calculated metrics.
#' @import dplyr zoo
#' @export
compute_sales_metrics <- function(df, window_size = 7) {
  metrics <- list()

  df_agg <- df %>%
    group_by(date) %>%
    summarise(
      sales = sum(sales, na.rm = TRUE),
      onpromotion = sum(onpromotion, na.rm = TRUE)
    ) %>%
    arrange(date)

  metrics$total_sales <- sum(df_agg$sales, na.rm = TRUE)
  metrics$avg_sales <- mean(df_agg$sales, na.rm = TRUE)
  metrics$sales_variance <- var(df_agg$sales, na.rm = TRUE)

  # Moving average
  df_agg$moving_avg <- rollmean(df_agg$sales, k = window_size, fill = NA, align = "right")
  metrics$moving_avg <- df_agg %>% select(date, moving_avg)

  # Promotion share (promoted items vs total rows/sales approximation)
  metrics$promo_share <- sum(df_agg$onpromotion, na.rm = TRUE) / nrow(df)

  # Time between peaks (days between sales above 90th percentile)
  threshold <- quantile(df_agg$sales, 0.90, na.rm = TRUE)
  peak_dates <- df_agg$date[df_agg$sales >= threshold]
  if(length(peak_dates) > 1) {
    metrics$avg_days_between_peaks <- mean(as.numeric(diff(peak_dates)))
  } else {
    metrics$avg_days_between_peaks <- NA
  }

  return(metrics)
}

#' Plot Sales Trends
#'
#' Visualizes the sales trends over time using ggplot2.
#'
#' @param df A data frame containing 'date' and 'sales'.
#' @param title Character. Title of the plot.
#' @return A ggplot object.
#' @import ggplot2 dplyr
#' @export
plot_sales_trends <- function(df, title = "Sales Trend") {
  plot_data <- df %>%
    group_by(date) %>%
    summarise(sales = sum(sales, na.rm = TRUE))

  p <- ggplot(plot_data, aes(x = date, y = sales)) +
    geom_line(color = "steelblue") +
    geom_smooth(method = "loess", se = FALSE, color = "darkred") +
    theme_minimal() +
    labs(title = title, x = "Date", y = "Total Sales")

  return(p)
}

#' Sales Time Series Logic (Higher Order Function)
#'
#' Applies filtering based on metadata and calculates metrics and plots.
#'
#' @param df A data frame containing sales data.
#' @param target_city Character. City to filter by.
#' @param target_state Character. State to filter by.
#' @param target_type Character. Store type to filter by.
#' @param date_range A vector of two dates c(start, end).
#' @return A list containing filtered metrics and a plot.
#' @import dplyr
#' @export
sales_ts_logic <- function(df, target_city = NULL, target_state = NULL, target_type = NULL, date_range = NULL) {
  filtered_df <- df

  if(!is.null(target_city)) filtered_df <- filtered_df %>% filter(city == target_city)
  if(!is.null(target_state)) filtered_df <- filtered_df %>% filter(state == target_state)
  if(!is.null(target_type)) filtered_df <- filtered_df %>% filter(type == target_type)
  if(!is.null(date_range)) {
    filtered_df <- filtered_df %>% filter(date >= as.Date(date_range[1]) & date <= as.Date(date_range[2]))
  }

  res_metrics <- compute_sales_metrics(filtered_df)
  res_plot <- plot_sales_trends(filtered_df, title = paste("Sales Trend - Filtered"))

  return(list(metrics = res_metrics, plot = res_plot, data = filtered_df))
}

#' Create Management Summary
#'
#' Generates a high-level business summary of the sales data.
#'
#' @param df Cleaned sales data frame.
#' @return A list containing business insights (best store, worst store, etc.).
#' @import dplyr lubridate
#' @export
create_management_summary <- function(df) {
  summary <- list()

  # Best and worst store
  store_perf <- df %>%
    group_by(store_nbr) %>%
    summarise(total_sales = sum(sales, na.rm = TRUE)) %>%
    arrange(desc(total_sales))

  summary$best_store <- head(store_perf, 1)
  summary$worst_store <- tail(store_perf, 1)

  # Fastest growing category (comparing first half of date range to second half)
  mid_date <- median(df$date)
  cat_growth <- df %>%
    mutate(period = ifelse(date < mid_date, "H1", "H2")) %>%
    group_by(family, period) %>%
    summarise(sales = sum(sales, na.rm = TRUE), .groups = "drop") %>%
    tidyr::pivot_wider(names_from = period, values_from = sales, values_fill = 0) %>%
    mutate(growth_pct = (H2 - H1) / (H1 + 1)) %>%
    arrange(desc(growth_pct))

  summary$fastest_growing_category <- head(cat_growth, 1)
  summary$largest_drop_category <- tail(cat_growth, 1)

  # Recent average sales (last 30 days)
  max_date <- max(df$date)
  summary$recent_avg_sales <- df %>%
    filter(date >= max_date - days(30)) %>%
    summarise(avg = mean(sales, na.rm = TRUE)) %>%
    pull(avg)

  return(summary)
}
