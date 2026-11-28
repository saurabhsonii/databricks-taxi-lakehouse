CREATE OR REFRESH STREAMING TABLE trips_bronze
COMMENT 'Raw taxi trips ingested from CSV files'
AS SELECT
  *,
  current_timestamp()  AS _ingested_at,
  _metadata.file_path  AS _source_file
FROM STREAM read_files(
  '/Volumes/taxi_project/bronze/landing/raw',
  format => 'csv',
  header => true
);

CREATE OR REFRESH MATERIALIZED VIEW trips_silver (
  CONSTRAINT valid_fare     EXPECT (fare_amount > 0)                ON VIOLATION DROP ROW,
  CONSTRAINT valid_distance EXPECT (trip_distance > 0)              ON VIOLATION DROP ROW,
  CONSTRAINT valid_duration EXPECT (trip_minutes BETWEEN 1 AND 300) ON VIOLATION DROP ROW
)
AS SELECT DISTINCT
  CAST(tpep_pickup_datetime  AS TIMESTAMP) AS tpep_pickup_datetime,
  CAST(tpep_dropoff_datetime AS TIMESTAMP) AS tpep_dropoff_datetime,
  CAST(trip_distance AS DOUBLE)            AS trip_distance,
  CAST(fare_amount   AS DOUBLE)            AS fare_amount,
  CAST(pickup_zip    AS INT)               AS pickup_zip,
  CAST(dropoff_zip   AS INT)               AS dropoff_zip,
  (unix_timestamp(CAST(tpep_dropoff_datetime AS TIMESTAMP))
   - unix_timestamp(CAST(tpep_pickup_datetime AS TIMESTAMP))) / 60 AS trip_minutes,
  to_date(CAST(tpep_pickup_datetime AS TIMESTAMP))               AS pickup_date,
  hour(CAST(tpep_pickup_datetime AS TIMESTAMP))                  AS pickup_hour
FROM trips_bronze;


CREATE OR REFRESH MATERIALIZED VIEW daily_summary_gold AS
SELECT pickup_date,
       COUNT(*)                   AS total_trips,
       ROUND(SUM(fare_amount), 2) AS total_revenue,
       ROUND(AVG(fare_amount), 2) AS avg_fare
FROM trips_silver
GROUP BY pickup_date;

CREATE OR REFRESH MATERIALIZED VIEW hourly_demand_gold AS
SELECT pickup_hour, COUNT(*) AS trips, ROUND(AVG(fare_amount), 2) AS avg_fare
FROM trips_silver
GROUP BY pickup_hour;

