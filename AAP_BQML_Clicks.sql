  # Visualize the time series you want to forecast
  #standardSQL
  # This is the query to retrieve the latest results
SELECT
  date,
  SUM(clicks_to_forecast) AS total_visits
FROM
  `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
GROUP BY
  date
ORDER BY
  date;
  # Create the time series model (one for every metric)
  #standardSQL
CREATE OR REPLACE MODEL
  `AA.AAP_Model_Clicks` OPTIONS (model_type = 'ARIMA_PLUS',
    time_series_timestamp_col = 'date',
    time_series_data_col = 'total_clicks',
    auto_arima = TRUE,
    clean_spikes_and_dips = FALSE,
    adjust_step_changes = FALSE,
    data_frequency = 'AUTO_FREQUENCY',
    decompose_time_series = TRUE) AS
SELECT
  date AS date,
  SUM(clicks_to_forecast) AS total_clicks
FROM
  `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
WHERE
  date BETWEEN DATE('2023-06-07')
  AND DATE('2024-02-29')
GROUP BY
  date;
  # Inspect the evaluation metrics of all evaluated models
  #standardSQL
SELECT
  *
FROM
  ML.ARIMA_EVALUATE(MODEL `AA.AAP_Model_Clicks`);
  # Inspect the coefficients of your model
  #standardSQL
SELECT
  *
FROM
  ML.ARIMA_COEFFICIENTS(MODEL `AA.AAP_Model_Clicks`);
  # Use your model to forecast the time series
  #standardSQL
SELECT
  *
FROM
  ML.FORECAST(MODEL `AA.AAP_Model_Clicks`,
    STRUCT(30 AS horizon,
      0.8 AS confidence_level));
  # Evaluate forecasting accuracy with actual data with aggregation
  #standardSQL
SELECT
  *
FROM
  ML.evaluate(MODEL `AA.AAP_Model_Clicks`,
    (
    SELECT
      date,
      SUM(clicks_to_forecast) AS total_clicks
    FROM
      `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
    WHERE
      date > DATE('2024-02-29')
    GROUP BY
      date),
    STRUCT( TRUE AS perform_aggregation,
      30 AS horizon));

        # Evaluate forecasting accuracy with actual data with no aggregation
  #standardSQL
SELECT
  *
FROM
  ML.evaluate(MODEL `AA.AAP_Model_Clicks`,
    (
    SELECT
      date,
      SUM(clicks_to_forecast) AS total_clicks
    FROM
      `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
    WHERE
      date > DATE('2024-02-29')
    GROUP BY
      date),
    STRUCT( false AS perform_aggregation,
      30 AS horizon));

  # Explain the forecasting results
  #standardSQL
SELECT
  *
FROM
  ML.explain_forecast(MODEL `AA.AAP_Model_Clicks`,
    STRUCT(30 AS horizon,
      0.8 AS confidence_level));
  # Optional detect anomalies
SELECT
  *
FROM
  ML.DETECT_ANOMALIES( MODEL `AA.AAP_Model_Clicks`,
    STRUCT( 0.8 AS anomaly_prob_threshold),
    (
    SELECT
      date AS date,
      SUM(clicks_to_forecast) AS total_clicks
    FROM
      `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
    WHERE
      date > DATE('2024-02-29')
    GROUP BY
      date))
ORDER BY
  date;

  -- Contribution Analysis
select * 
  FROM
  `gilbertos-project-340619.AA.AAP_SA360_Actual_Data` limit 20;

CREATE OR REPLACE MODEL `AAP.SA360_contribution_analysis_model`
  OPTIONS (
    MODEL_TYPE = 'CONTRIBUTION_ANALYSIS',
    CONTRIBUTION_METRIC = 'SUM(total_clicks)',
    DIMENSION_ID_COLS =
      ['account', 'accountType', 'campaignType', 'month'],
    IS_TEST_COL = 'is_test',
    MIN_APRIORI_SUPPORT = 0.05)
  AS
SELECT
  account,
  accountType,
  campaignType, 
  extract(month from date) as month,
  AVG(clicks_to_forecast) AS total_clicks,
  FALSE as is_test
FROM
  `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
WHERE
  extract(year from date) = 2023 and extract(month from date) = 6
  group by account,
  accountType,
  campaignType, 
  month,
  is_test
  UNION ALL 
SELECT
  account,
  accountType,
  campaignType, 
  extract(month from date) as month,
  AVG(clicks_to_forecast) AS total_clicks,
  TRUE as is_test
FROM
  `gilbertos-project-340619.AA.AAP_SA360_Actual_Data`
WHERE
  extract(year from date) = 2024 and extract(month from date) = 6
  group by account,
  accountType,
  campaignType, 
  month,
  is_test;


  CREATE OR REPLACE TABLE bqml_tutorial.taxi_control_and_test
AS (
  SELECT
    vendor_id,
    passenger_count,
    payment_type,
    pickup_location_id,
    EXTRACT(MONTH FROM pickup_datetime) AS month,
    AVG(total_amount) AS avg_total_fare,
    FALSE AS is_test
  FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2011`
  WHERE total_amount > 0
  GROUP BY vendor_id, passenger_count, payment_type, pickup_location_id, month, is_test
)
UNION ALL
(
  SELECT
    vendor_id,
    passenger_count,
    payment_type,
    pickup_location_id,
    EXTRACT(MONTH FROM pickup_datetime) AS month,
    AVG(total_amount) AS avg_total_fare,
    TRUE AS is_test
  FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2012`
  WHERE total_amount > 0
  GROUP BY vendor_id, passenger_count, payment_type, pickup_location_id, month, is_test
);