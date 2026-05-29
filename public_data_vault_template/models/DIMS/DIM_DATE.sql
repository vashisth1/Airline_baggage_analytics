{{ config(
    materialized='table',
    schema='analytical',
    tags='example_dim'
) }}

{#-
DIMENSION TABLE - DIM_DATE
Purpose: Conformed date dimension for time-based analysis
This is a static/reference dimension that's built once and rarely changes

Key Features:
  - Uses dbt_utils.date_spine macro to generate date range
  - Pre-computed attributes for performance (day of week, quarter, etc.)
  - Supports 5 years of future dates
  - Useful for joining with fact tables on date columns

Materialized as TABLE (not view) for performance in large joins
-#}

WITH dates_raw AS (
  -- Generate date spine from 2018 to 5 years in future
  {{ dbt_utils.date_spine(
    datepart="day",
    start_date="cast('2018-01-01' as date)",
    end_date="cast(concat(year(CURRENT_DATE) + 5, '-01-01') as date)"
  ) }}
)

SELECT
  -- Core date columns
  date_day AS DATE_DT,
  date_day::STRING AS DATE_NAME,
  
  -- Day of week attributes
  EXTRACT(DAYOFWEEK FROM date_day) + 1 AS DAY_OF_WEEK,
  CASE
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 1 THEN 'Sunday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 2 THEN 'Monday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 3 THEN 'Tuesday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 4 THEN 'Wednesday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 5 THEN 'Thursday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 6 THEN 'Friday'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 = 7 THEN 'Saturday'
    ELSE 'Unknown'
  END AS DAY_OF_WEEK_NAME,
  CASE
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 IN (7, 1) THEN 'Weekend'
    WHEN EXTRACT(DAYOFWEEK FROM date_day) + 1 IN (2, 3, 4, 5, 6) THEN 'Weekday'
    ELSE 'Unknown'
  END AS WEEKDAY_WEEKEND,
  
  -- Month attributes
  EXTRACT(DAYOFMONTH FROM date_day) AS DAY_OF_MONTH,
  EXTRACT(MONTH FROM date_day) AS MONTH_OF_YEAR,
  TO_CHAR(date_day, 'MMMM') AS MONTH_NAME,
  EXTRACT(DAYOFYEAR FROM date_day) AS DAY_OF_YEAR,
  MOD(EXTRACT(MONTH FROM date_day) - 1, 3) + 1 AS MONTH_OF_QUARTER,
  CASE
    WHEN LAST_DAY(date_day, 'month') = date_day THEN 'Yes'
    ELSE 'No'
  END AS IS_LAST_DAY_OF_MONTH,
  
  -- Quarter attributes
  EXTRACT(QUARTER FROM date_day) AS CALENDAR_QUARTER_OF_YEAR,
  CAST(date_day - DATE_TRUNC('quarter', date_day) + 1 AS INT) AS DAY_OF_QUARTER,
  
  -- Year attributes
  EXTRACT(YEAR FROM date_day) AS CALENDAR_YEAR,
  
  -- Period strings for grouping
  TO_CHAR(date_day, 'YYYY-MM') AS CALENDAR_YEAR_MONTH,
  CONCAT(TO_CHAR(date_day, 'YYYY'), '-Q', EXTRACT(QUARTER FROM date_day)) AS CALENDAR_YEAR_QTR,
  EXTRACT(WEEKOFYEAR FROM date_day) AS WEEK_OF_YEAR,
  
  -- First/Last day of periods
  DATE_TRUNC('week', date_day) AS FIRST_DAY_OF_WEEK,
  LAST_DAY(date_day, 'week') AS LAST_DAY_OF_WEEK,
  DATE_TRUNC('month', date_day) AS FIRST_DAY_OF_MONTH,
  LAST_DAY(date_day, 'month') AS LAST_DAY_OF_MONTH,
  DATE_TRUNC('quarter', date_day) AS FIRST_DAY_OF_QUARTER,
  LAST_DAY(date_day, 'quarter') AS LAST_DAY_OF_QUARTER,
  DATE_TRUNC('year', date_day) AS FIRST_DAY_OF_YEAR,
  LAST_DAY(date_day, 'year') AS LAST_DAY_OF_YEAR,
  
  -- Business period indicators
  CASE
    WHEN date_day BETWEEN '2021-03-21' AND '2022-12-31' THEN 'Yes'
    ELSE 'No'
  END AS IS_COVID_PERIOD_IND,
  
  -- Audit columns
  TO_TIMESTAMP_NTZ(CURRENT_TIMESTAMP()) AS INSERT_DTML,
  TO_TIMESTAMP_NTZ(CURRENT_TIMESTAMP()) AS LASTUPDATE_DTML

FROM dates_raw
