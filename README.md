
# SalesAnalyzer

The goal of SalesAnalyzer is to provide an internal analytical team with
tools to transform raw retails sales data into actionable business
insights, visual trends, and future forecasts.

## Installation

You can install the development version of SalesAnalyzer from
[GitHub](https://github.com/) with:

``` r
# install.packages("pak")
pak::pak("agnieszkaholewik/SalesAnalyzer")
```

## Example

This is a complete example showing how to use the package for a
full-time series analysis workflow:

``` r
library(SalesAnalyzer)
library(ggplot2)
library(dplyr)

# 1. Load Data
raw_data <- load_sales_data(
  train_path = "data/train.csv",
  stores_path = "data/stores.csv",
  holidays_path = "data/holidays_events.csv"
)

# 2. Validate Data
validation_report <- validate_sales_ts(raw_data)
print(validation_report)

# 3. Clean Data (Weekly aggregation)
clean_data <- clean_sales_ts(raw_data, agg_level = "week")

# 4. Compute Base Metrics
base_metrics <- compute_sales_metrics(clean_data)
print(base_metrics$total_sales)

# 5. Management Summary
management_report <- create_management_summary(clean_data)
print(management_report)

# 6. Prognosis / Forecasting
forecasts <- create_prognosis(clean_data, periods = 30)

# Plot ARIMA forecast
plot(forecasts$arima, main = "ARIMA Forecast")## basic example code
```
