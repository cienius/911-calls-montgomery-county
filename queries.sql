-- 01_exploratory_analysis.sql
-- SQL exploration of 911 emergency calls in PostgreSQL
-- Assumes table: calls_911 (loaded from 911_clean_full.csv)

--------------------------------------------------------
-- 1. Ranking of townships by number of Traffic incidents
--    + share in total Traffic volume
--------------------------------------------------------

WITH traffic_by_twp AS (
    SELECT 
        twp,
        COUNT(*) AS traffic_calls
    FROM calls_911
    WHERE category = 'Traffic'
    GROUP BY twp
),
total_traffic AS (
    SELECT COUNT(*) AS total_calls
    FROM calls_911
    WHERE category = 'Traffic'
)
SELECT 
    twp,
    traffic_calls,
    ROUND(100.0 * traffic_calls / total_calls, 2) AS pct_of_total,
    RANK() OVER (ORDER BY traffic_calls DESC) AS rank
FROM traffic_by_twp, total_traffic
ORDER BY rank
LIMIT 10;


--------------------------------------------------------
-- 2. Daily totals + 7-day moving average
--    (smoothing out short-term fluctuations)
--------------------------------------------------------

SELECT 
    date,
    COUNT(*) AS daily_calls,
    AVG(COUNT(*)) OVER (
        ORDER BY date 
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) AS moving_avg_7d
FROM calls_911
GROUP BY date
ORDER BY date;


--------------------------------------------------------
-- 3. Busiest day in each month
--    (day with max number of calls per month)
--------------------------------------------------------

WITH daily_counts AS (
    SELECT 
        date,
        month,
        COUNT(*) AS daily_calls
    FROM calls_911
    GROUP BY date, month
),
ranked AS (
    SELECT 
        date,
        month,
        daily_calls,
        ROW_NUMBER() OVER (PARTITION BY month ORDER BY daily_calls DESC) AS rn
    FROM daily_counts
)
SELECT 
    month,
    date,
    daily_calls
FROM ranked
WHERE rn = 1
ORDER BY month;


--------------------------------------------------------
-- 4. Day-over-day change in call volume
--    (absolute and percentage change vs previous day)
--------------------------------------------------------

WITH daily_counts AS (
    SELECT 
        date,
        COUNT(*) AS daily_calls
    FROM calls_911
    GROUP BY date
)
SELECT 
    date,
    daily_calls,
    LAG(daily_calls, 1) OVER (ORDER BY date) AS prev_day_calls,
    daily_calls - LAG(daily_calls, 1) OVER (ORDER BY date) AS day_over_day_change,
    ROUND(
        100.0 * (daily_calls - LAG(daily_calls, 1) OVER (ORDER BY date)) 
        / NULLIF(LAG(daily_calls, 1) OVER (ORDER BY date), 0), 
        2
    ) AS pct_change
FROM daily_counts
ORDER BY date;


--------------------------------------------------------
-- 5. Peak hours for each category (EMS / Fire / Traffic)
--    Top 3 hours per category by call volume
--------------------------------------------------------

WITH hourly_by_category AS (
    SELECT 
        category,
        hour,
        COUNT(*) AS calls
    FROM calls_911
    GROUP BY category, hour
),
ranked AS (
    SELECT 
        category,
        hour,
        calls,
        RANK() OVER (PARTITION BY category ORDER BY calls DESC) AS rank
    FROM hourly_by_category
)
SELECT 
    category,
    hour,
    calls
FROM ranked
WHERE rank <= 3
ORDER BY category, rank;


--------------------------------------------------------
-- 6. Cumulative call volume over time
--    (running total of calls since the start of the period)
--------------------------------------------------------

WITH daily_counts AS (
    SELECT 
        date,
        COUNT(*) AS daily_calls
    FROM calls_911
    GROUP BY date
)
SELECT 
    date,
    daily_calls,
    SUM(daily_calls) OVER (ORDER BY date) AS cumulative_calls
FROM daily_counts
ORDER BY date;


--------------------------------------------------------
-- 7. Top townships by "bad days" for Traffic
--    90th percentile of daily Traffic incidents per township
--------------------------------------------------------

WITH daily_traffic_by_twp AS (
    SELECT 
        twp,
        date,
        COUNT(*) AS daily_traffic
    FROM calls_911
    WHERE category = 'Traffic'
    GROUP BY twp, date
)
SELECT 
    twp,
    PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY daily_traffic) AS p90_daily_traffic,
    MAX(daily_traffic) AS max_daily_traffic,
    AVG(daily_traffic) AS avg_daily_traffic
FROM daily_traffic_by_twp
GROUP BY twp
ORDER BY p90_daily_traffic DESC
LIMIT 10;


--------------------------------------------------------
-- 8. Top day-of-week + hour combinations for Traffic
--    (where roads are most risky)
--------------------------------------------------------

WITH traffic_by_day_hour AS (
    SELECT 
        dayofweek,
        hour,
        COUNT(*) AS traffic_calls
    FROM calls_911
    WHERE category = 'Traffic'
    GROUP BY dayofweek, hour
)
SELECT 
    dayofweek,
    hour,
    traffic_calls,
    RANK() OVER (ORDER BY traffic_calls DESC) AS rank
FROM traffic_by_day_hour
ORDER BY rank
LIMIT 10;