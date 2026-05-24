#' Create Prognosis
#'
#' Generates forecasts using ARIMA and Prophet models.
#'
#' @param df Cleaned sales data frame.
#' @param periods Integer. Number of days to forecast.
#' @return A list containing ARIMA and Prophet forecast objects.
#' @import dplyr forecast prophet
#' @export
create_prognosis <- function(df, periods = 30) {
  forecasts <- list()

  # Aggregate data daily
  daily_sales <- df %>%
    group_by(date) %>%
    summarise(sales = sum(sales, na.rm = TRUE)) %>%
    arrange(date)

  # 1. ARIMA Forecast
  # Convert to ts object
  ts_data <- ts(daily_sales$sales, frequency = 7)
  arima_model <- auto.arima(ts_data)
  forecasts$arima <- forecast(arima_model, h = periods)

  # 2. Prophet Forecast
  # Prophet requires columns to be named 'ds' (date) and 'y' (value)
  prophet_df <- daily_sales %>%
    rename(ds = date, y = sales)

  prophet_model <- prophet(prophet_df, daily.seasonality = TRUE)
  future <- make_future_dataframe(prophet_model, periods = periods)
  forecasts$prophet <- predict(prophet_model, future)

  return(forecasts)
}
