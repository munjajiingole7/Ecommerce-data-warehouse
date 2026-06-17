-- =============================================================================
-- 04_stg_dates.sql
-- Populates dim_dates with a continuous range covering the entire dataset
-- (2016-01-01 through 2018-12-31).
-- =============================================================================

INSERT INTO dim_dates (
    full_date, year, quarter, month, month_name,
    week_of_year, day_of_month, day_of_week, day_name, is_weekend
)
SELECT
    d::DATE                                        AS full_date,
    EXTRACT(YEAR FROM d)::SMALLINT                 AS year,
    EXTRACT(QUARTER FROM d)::SMALLINT              AS quarter,
    EXTRACT(MONTH FROM d)::SMALLINT                AS month,
    TO_CHAR(d, 'Month')                            AS month_name,
    EXTRACT(WEEK FROM d)::SMALLINT                 AS week_of_year,
    EXTRACT(DAY FROM d)::SMALLINT                  AS day_of_month,
    EXTRACT(DOW FROM d)::SMALLINT                  AS day_of_week,   -- 0=Sun
    TO_CHAR(d, 'Day')                              AS day_name,
    EXTRACT(DOW FROM d) IN (0, 6)                  AS is_weekend
FROM generate_series('2016-01-01'::DATE, '2018-12-31'::DATE, '1 day') AS d
ON CONFLICT (full_date) DO NOTHING;
