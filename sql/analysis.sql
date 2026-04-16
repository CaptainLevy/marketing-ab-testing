-- =============================================================================
-- analysis.sql
-- Project  : Marketing A/B Testing Analysis
-- Dataset  : https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing
-- Purpose  : All SQL queries used in the analysis, organised by section.
--            Queries are executed via Python (pandas + sqlite3) in the notebook.
-- =============================================================================


-- =============================================================================
-- SECTION 1 — SCHEMA SETUP
-- =============================================================================

DROP TABLE IF EXISTS marketing_ab;

CREATE TABLE marketing_ab (
    row_index     INTEGER,
    user_id       INTEGER PRIMARY KEY,
    test_group    TEXT    NOT NULL CHECK (test_group IN ('ad', 'psa')),
    converted     INTEGER NOT NULL CHECK (converted IN (0, 1)),
    total_ads     INTEGER NOT NULL,
    most_ads_day  TEXT    NOT NULL,
    most_ads_hour INTEGER NOT NULL CHECK (most_ads_hour BETWEEN 0 AND 23)
);


-- =============================================================================
-- SECTION 2 — DATA VALIDATION
-- =============================================================================

-- Group split and balance
SELECT
    test_group,
    COUNT(*)                                                    AS users,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)        AS pct
FROM marketing_ab
GROUP BY test_group;

-- Null check across all columns
SELECT
    SUM(CASE WHEN user_id       IS NULL THEN 1 ELSE 0 END)  AS null_user_id,
    SUM(CASE WHEN test_group    IS NULL THEN 1 ELSE 0 END)  AS null_test_group,
    SUM(CASE WHEN converted     IS NULL THEN 1 ELSE 0 END)  AS null_converted,
    SUM(CASE WHEN total_ads     IS NULL THEN 1 ELSE 0 END)  AS null_total_ads,
    SUM(CASE WHEN most_ads_day  IS NULL THEN 1 ELSE 0 END)  AS null_most_ads_day,
    SUM(CASE WHEN most_ads_hour IS NULL THEN 1 ELSE 0 END)  AS null_most_ads_hour
FROM marketing_ab;


-- =============================================================================
-- SECTION 3 — EXPLORATORY DATA ANALYSIS
-- =============================================================================

-- 3.1 Conversion rate per group
SELECT
    test_group,
    COUNT(*)                                        AS total_users,
    SUM(converted)                                  AS conversions,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 4)    AS conv_rate_pct
FROM marketing_ab
GROUP BY test_group;

-- 3.2 Ad exposure distribution — quartile summary using window functions
WITH quartiles AS (
    SELECT
        total_ads,
        NTILE(4) OVER (ORDER BY total_ads) AS quartile
    FROM marketing_ab
    WHERE test_group = 'ad'
)
SELECT
    quartile,
    MIN(total_ads)  AS min_ads,
    MAX(total_ads)  AS max_ads,
    COUNT(*)        AS user_count
FROM quartiles
GROUP BY quartile
ORDER BY quartile;

-- 3.3 Conversion by day of week
SELECT
    most_ads_day,
    test_group,
    COUNT(*)                                        AS total_users,
    SUM(converted)                                  AS conversions,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 4)    AS conv_rate_pct
FROM marketing_ab
GROUP BY most_ads_day, test_group
ORDER BY
    CASE most_ads_day
        WHEN 'Monday'    THEN 1
        WHEN 'Tuesday'   THEN 2
        WHEN 'Wednesday' THEN 3
        WHEN 'Thursday'  THEN 4
        WHEN 'Friday'    THEN 5
        WHEN 'Saturday'  THEN 6
        WHEN 'Sunday'    THEN 7
    END,
    test_group;

-- 3.4 Conversion by hour of day
SELECT
    most_ads_hour,
    test_group,
    COUNT(*)                                        AS total_users,
    SUM(converted)                                  AS conversions,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 4)    AS conv_rate_pct
FROM marketing_ab
GROUP BY most_ads_hour, test_group
ORDER BY most_ads_hour, test_group;


-- =============================================================================
-- SECTION 4 — CONVERSION ANALYSIS
-- =============================================================================

-- 4.1 Contingency table — feeds chi-square test in Python
SELECT
    converted,
    SUM(CASE WHEN test_group = 'ad'  THEN 1 ELSE 0 END)  AS ad_group,
    SUM(CASE WHEN test_group = 'psa' THEN 1 ELSE 0 END)  AS psa_group
FROM marketing_ab
GROUP BY converted
ORDER BY converted DESC;

-- 4.2 Absolute and relative lift
WITH group_stats AS (
    SELECT
        test_group,
        COUNT(*)                         AS total_users,
        SUM(converted) * 1.0 / COUNT(*) AS conv_rate
    FROM marketing_ab
    GROUP BY test_group
),
ad  AS (SELECT * FROM group_stats WHERE test_group = 'ad'),
psa AS (SELECT * FROM group_stats WHERE test_group = 'psa')
SELECT
    ROUND(a.conv_rate * 100, 4)                             AS ad_conv_rate_pct,
    ROUND(p.conv_rate * 100, 4)                             AS psa_conv_rate_pct,
    ROUND((a.conv_rate - p.conv_rate) * 100, 4)            AS absolute_lift_pct,
    ROUND((a.conv_rate - p.conv_rate) / p.conv_rate * 100, 2) AS relative_lift_pct
FROM ad a, psa p;


-- =============================================================================
-- SECTION 5 — SEGMENTATION
-- =============================================================================

-- 5.1 Conversion rate by ad exposure quartile
WITH quartiles AS (
    SELECT
        user_id,
        test_group,
        converted,
        total_ads,
        NTILE(4) OVER (ORDER BY total_ads) AS quartile
    FROM marketing_ab
)
SELECT
    quartile,
    MIN(total_ads)                               AS min_ads,
    MAX(total_ads)                               AS max_ads,
    test_group,
    COUNT(*)                                     AS total_users,
    SUM(converted)                               AS conversions,
    ROUND(SUM(converted) * 100.0 / COUNT(*), 4) AS conv_rate_pct
FROM quartiles
GROUP BY quartile, test_group
ORDER BY quartile, test_group;

-- 5.2 Lift by day of week
WITH daily AS (
    SELECT
        most_ads_day,
        test_group,
        COUNT(*)                         AS total_users,
        SUM(converted) * 1.0 / COUNT(*) AS conv_rate
    FROM marketing_ab
    GROUP BY most_ads_day, test_group
),
ad  AS (SELECT * FROM daily WHERE test_group = 'ad'),
psa AS (SELECT * FROM daily WHERE test_group = 'psa')
SELECT
    a.most_ads_day                                          AS day,
    ROUND(a.conv_rate * 100, 4)                            AS ad_rate,
    ROUND(p.conv_rate * 100, 4)                            AS psa_rate,
    ROUND((a.conv_rate - p.conv_rate) * 100, 4)           AS absolute_lift,
    ROUND((a.conv_rate - p.conv_rate) / p.conv_rate * 100, 2) AS relative_lift
FROM ad a JOIN psa p ON a.most_ads_day = p.most_ads_day
ORDER BY
    CASE a.most_ads_day
        WHEN 'Monday'    THEN 1
        WHEN 'Tuesday'   THEN 2
        WHEN 'Wednesday' THEN 3
        WHEN 'Thursday'  THEN 4
        WHEN 'Friday'    THEN 5
        WHEN 'Saturday'  THEN 6
        WHEN 'Sunday'    THEN 7
    END;

-- 5.3 Lift by hour bucket
WITH bucketed AS (
    SELECT
        CASE
            WHEN most_ads_hour BETWEEN 6  AND 11 THEN '06-11 Morning'
            WHEN most_ads_hour BETWEEN 12 AND 17 THEN '12-17 Afternoon'
            WHEN most_ads_hour BETWEEN 18 AND 22 THEN '18-22 Evening'
            ELSE '23-05 Night'
        END AS hour_bucket,
        test_group,
        converted
    FROM marketing_ab
),
bucket_stats AS (
    SELECT
        hour_bucket,
        test_group,
        COUNT(*)                         AS total_users,
        SUM(converted) * 1.0 / COUNT(*) AS conv_rate
    FROM bucketed
    GROUP BY hour_bucket, test_group
),
ad  AS (SELECT * FROM bucket_stats WHERE test_group = 'ad'),
psa AS (SELECT * FROM bucket_stats WHERE test_group = 'psa')
SELECT
    a.hour_bucket,
    ROUND(a.conv_rate * 100, 4)                                AS ad_rate,
    ROUND(p.conv_rate * 100, 4)                                AS psa_rate,
    ROUND((a.conv_rate - p.conv_rate) * 100, 4)               AS absolute_lift,
    ROUND((a.conv_rate - p.conv_rate) / p.conv_rate * 100, 2) AS relative_lift
FROM ad a JOIN psa p ON a.hour_bucket = p.hour_bucket
ORDER BY a.hour_bucket;


-- =============================================================================
-- SECTION 6 — BUSINESS METRICS
-- =============================================================================

-- 6.1 Incremental conversions and estimated revenue impact
--     AOV assumed at $50 — replace with actual value if available
WITH group_stats AS (
    SELECT
        test_group,
        COUNT(*)                         AS total_users,
        SUM(converted)                   AS conversions,
        SUM(converted) * 1.0 / COUNT(*) AS conv_rate
    FROM marketing_ab
    GROUP BY test_group
),
ad  AS (SELECT * FROM group_stats WHERE test_group = 'ad'),
psa AS (SELECT * FROM group_stats WHERE test_group = 'psa')
SELECT
    a.total_users                                               AS ad_group_size,
    a.conversions                                              AS ad_conversions,
    p.conversions                                              AS psa_conversions,
    ROUND(a.conv_rate * 100, 4)                               AS ad_conv_rate_pct,
    ROUND(p.conv_rate * 100, 4)                               AS psa_conv_rate_pct,
    ROUND((a.conv_rate - p.conv_rate) * 100, 4)              AS absolute_lift_pct,
    ROUND((a.conv_rate - p.conv_rate) / p.conv_rate * 100, 2) AS relative_lift_pct,
    ROUND((a.conv_rate - p.conv_rate) * a.total_users)        AS incremental_conversions,
    ROUND((a.conv_rate - p.conv_rate) * a.total_users * 50)   AS estimated_revenue_usd
FROM ad a, psa p;

-- 6.2 Executive summary — single CTE chain
WITH group_stats AS (
    SELECT
        test_group,
        COUNT(*)                         AS total_users,
        SUM(converted)                   AS conversions,
        SUM(converted) * 1.0 / COUNT(*) AS conv_rate
    FROM marketing_ab
    GROUP BY test_group
),
summary AS (
    SELECT
        a.total_users                                               AS ad_group_size,
        p.total_users                                               AS psa_group_size,
        a.conversions                                               AS ad_conversions,
        p.conversions                                               AS psa_conversions,
        ROUND(a.conv_rate * 100, 4)                                AS ad_conv_rate_pct,
        ROUND(p.conv_rate * 100, 4)                                AS psa_conv_rate_pct,
        ROUND((a.conv_rate - p.conv_rate) * 100, 4)               AS absolute_lift_pct,
        ROUND((a.conv_rate - p.conv_rate) / p.conv_rate * 100, 2) AS relative_lift_pct,
        ROUND((a.conv_rate - p.conv_rate) * a.total_users)        AS incremental_conversions,
        ROUND((a.conv_rate - p.conv_rate) * a.total_users * 50)   AS est_revenue_usd
    FROM group_stats a, group_stats p
    WHERE a.test_group = 'ad' AND p.test_group = 'psa'
)
SELECT 'Ad group size'             AS metric, CAST(ad_group_size          AS TEXT) AS value FROM summary
UNION ALL SELECT 'PSA group size',             CAST(psa_group_size         AS TEXT)          FROM summary
UNION ALL SELECT 'Ad conversions',             CAST(ad_conversions         AS TEXT)          FROM summary
UNION ALL SELECT 'PSA conversions',            CAST(psa_conversions        AS TEXT)          FROM summary
UNION ALL SELECT 'Ad conversion rate (%)',     CAST(ad_conv_rate_pct       AS TEXT)          FROM summary
UNION ALL SELECT 'PSA conversion rate (%)',    CAST(psa_conv_rate_pct      AS TEXT)          FROM summary
UNION ALL SELECT 'Absolute lift (%)',          CAST(absolute_lift_pct      AS TEXT)          FROM summary
UNION ALL SELECT 'Relative lift (%)',          CAST(relative_lift_pct      AS TEXT)          FROM summary
UNION ALL SELECT 'Incremental conversions',    CAST(incremental_conversions AS TEXT)         FROM summary
UNION ALL SELECT 'Est. revenue impact ($)',    CAST(est_revenue_usd        AS TEXT)          FROM summary;
