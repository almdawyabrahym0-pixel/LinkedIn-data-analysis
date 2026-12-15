
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 13_JOB_MARKET_TRENDS.sql

   PURPOSE:
   1. Monthly Job Market Trends.
   2. Weekly Job Market Trends.
   3. Daily Job Market Trends.
   4. Job Posting Activity by Weekday.
   5. Job Posting Lifecycle Analysis.
   6. Job Posting Date Quality.

   IMPORTANT:
   - Uses CORE tables only.
   - Does not modify RAW, STAGING, or CORE.
   - Uses UTC listing dates.
   - Does not assume that missing dates indicate errors.
   - Does not classify old expiry dates using today's date.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: MONTHLY JOB MARKET TRENDS
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobMarketMonthlyTrends
AS
SELECT
    YEAR(listed_time_datetime_utc) AS listing_year,

    MONTH(listed_time_datetime_utc) AS listing_month,

    DATEFROMPARTS(
        YEAR(listed_time_datetime_utc),
        MONTH(listed_time_datetime_utc),
        1
    ) AS month_start,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    AVG(CAST(views AS DECIMAL(28,4))) AS average_views,

    AVG(CAST(applies AS DECIMAL(28,4))) AS average_applications,

    COUNT_BIG(CASE
        WHEN remote_allowed = 1 THEN 1
    END) AS remote_job_postings,

    COUNT_BIG(CASE
        WHEN sponsored = 1 THEN 1
    END) AS sponsored_job_postings,

    COUNT_BIG(CASE
        WHEN normalized_salary IS NOT NULL THEN 1
    END) AS jobs_with_salary

FROM core.postings

WHERE listed_time_datetime_utc IS NOT NULL

GROUP BY
    YEAR(listed_time_datetime_utc),
    MONTH(listed_time_datetime_utc);
GO


/* =========================================================
   VIEW 2: WEEKLY JOB MARKET TRENDS
   Week starts on Monday.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobMarketWeeklyTrends
AS
WITH WeeklyBase AS
(
    SELECT
        DATEADD(
            DAY,
            -(DATEDIFF(
                DAY,
                '19000101',
                CAST(listed_time_datetime_utc AS DATE)
            ) % 7),
            CAST(listed_time_datetime_utc AS DATE)
        ) AS week_start,

        job_id,
        views,
        applies,
        remote_allowed,
        sponsored,
        normalized_salary

    FROM core.postings

    WHERE listed_time_datetime_utc IS NOT NULL
)
SELECT
    week_start,

    DATEADD(DAY, 6, week_start) AS week_end,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    AVG(CAST(views AS DECIMAL(28,4))) AS average_views,

    AVG(CAST(applies AS DECIMAL(28,4))) AS average_applications,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1 ELSE 0
    END) AS sponsored_job_postings,

    COUNT_BIG(CASE
        WHEN normalized_salary IS NOT NULL THEN 1
    END) AS jobs_with_salary

FROM WeeklyBase

GROUP BY week_start;
GO


/* =========================================================
   VIEW 3: DAILY JOB MARKET TRENDS
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobMarketDailyTrends
AS
SELECT
    CAST(listed_time_datetime_utc AS DATE) AS listing_date,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    AVG(CAST(views AS DECIMAL(28,4))) AS average_views,

    AVG(CAST(applies AS DECIMAL(28,4))) AS average_applications,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1 ELSE 0
    END) AS sponsored_job_postings

FROM core.postings

WHERE listed_time_datetime_utc IS NOT NULL

GROUP BY
    CAST(listed_time_datetime_utc AS DATE);
GO


/* =========================================================
   VIEW 4: JOB POSTING ACTIVITY BY WEEKDAY
   Monday = 1, Sunday = 7.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobPostingWeekdayTrends
AS
WITH WeekdayBase AS
(
    SELECT
        (
            DATEDIFF(
                DAY,
                '19000101',
                CAST(listed_time_datetime_utc AS DATE)
            ) % 7
        ) + 1 AS weekday_number,

        views,
        applies,
        remote_allowed

    FROM core.postings

    WHERE listed_time_datetime_utc IS NOT NULL
)
SELECT
    weekday_number,

    CASE weekday_number
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        WHEN 7 THEN 'Sunday'
    END AS weekday_name,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    AVG(CAST(views AS DECIMAL(28,4))) AS average_views,

    AVG(CAST(applies AS DECIMAL(28,4))) AS average_applications,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings

FROM WeekdayBase

GROUP BY weekday_number;
GO


/* =========================================================
   VIEW 5: JOB POSTING LIFECYCLE
   Measures listing-to-expiry and listing-to-closure duration.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobPostingLifecycle
AS
SELECT
    job_id,

    title,

    company_id,

    listed_time_datetime_utc,

    expiry_datetime_utc,

    closed_time_datetime_utc,

    DATEDIFF_BIG(
        DAY,
        listed_time_datetime_utc,
        expiry_datetime_utc
    ) AS days_from_listing_to_expiry,

    DATEDIFF_BIG(
        DAY,
        listed_time_datetime_utc,
        closed_time_datetime_utc
    ) AS days_from_listing_to_closure,

    CASE
        WHEN listed_time_datetime_utc IS NULL
            THEN 'Missing Listing Date'

        WHEN closed_time_datetime_utc IS NOT NULL
            THEN 'Closed Date Available'

        WHEN expiry_datetime_utc IS NOT NULL
            THEN 'Expiry Date Available'

        ELSE 'No Closure or Expiry Date'
    END AS lifecycle_status,

    CASE
        WHEN listed_time_datetime_utc IS NULL
            THEN 'Missing Listing Date'

        WHEN expiry_datetime_utc < listed_time_datetime_utc
            THEN 'Expiry Before Listing'

        WHEN closed_time_datetime_utc < listed_time_datetime_utc
            THEN 'Closure Before Listing'

        ELSE 'Valid or Incomplete Dates'
    END AS date_sequence_status

FROM core.postings;
GO


/* =========================================================
   VIEW 6: JOB POSTING DATE QUALITY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobPostingDateQuality
AS
SELECT
    job_id,

    listed_time_datetime_utc,

    expiry_datetime_utc,

    closed_time_datetime_utc,

    CASE
        WHEN listed_time_datetime_utc IS NULL
            THEN 'Missing Listing Date'

        WHEN expiry_datetime_utc < listed_time_datetime_utc
            THEN 'Expiry Before Listing'

        WHEN closed_time_datetime_utc < listed_time_datetime_utc
            THEN 'Closure Before Listing'

        WHEN expiry_datetime_utc IS NOT NULL
         AND closed_time_datetime_utc IS NOT NULL
         AND closed_time_datetime_utc > expiry_datetime_utc
            THEN 'Closure After Expiry'

        WHEN expiry_datetime_utc IS NULL
         AND closed_time_datetime_utc IS NULL
            THEN 'Missing Expiry and Closure Dates'

        WHEN expiry_datetime_utc IS NULL
            THEN 'Missing Expiry Date'

        WHEN closed_time_datetime_utc IS NULL
            THEN 'Missing Closure Date'

        ELSE 'Valid Date Sequence'
    END AS date_quality_status

FROM core.postings;
GO


/* =========================================================
   VALIDATION 1: CHECK CREATED VIEWS
   Expected = 6
   ========================================================= */

SELECT
    s.name AS schema_name,
    v.name AS view_name

FROM sys.views v

INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id

WHERE s.name = 'analytics'

AND v.name IN
(
    'vw_JobMarketMonthlyTrends',
    'vw_JobMarketWeeklyTrends',
    'vw_JobMarketDailyTrends',
    'vw_JobPostingWeekdayTrends',
    'vw_JobPostingLifecycle',
    'vw_JobPostingDateQuality'
)

ORDER BY v.name;


SELECT
    COUNT(*) AS created_views,

    CASE
        WHEN COUNT(*) = 6 THEN 'PASS'
        ELSE 'CHECK'
    END AS validation_status

FROM sys.views v

INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id

WHERE s.name = 'analytics'

AND v.name IN
(
    'vw_JobMarketMonthlyTrends',
    'vw_JobMarketWeeklyTrends',
    'vw_JobMarketDailyTrends',
    'vw_JobPostingWeekdayTrends',
    'vw_JobPostingLifecycle',
    'vw_JobPostingDateQuality'
);
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Monthly Job Market Trends' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_JobMarketMonthlyTrends

UNION ALL

SELECT
    'Weekly Job Market Trends',
    COUNT_BIG(*)
FROM analytics.vw_JobMarketWeeklyTrends

UNION ALL

SELECT
    'Daily Job Market Trends',
    COUNT_BIG(*)
FROM analytics.vw_JobMarketDailyTrends

UNION ALL

SELECT
    'Job Posting Weekday Trends',
    COUNT_BIG(*)
FROM analytics.vw_JobPostingWeekdayTrends

UNION ALL

SELECT
    'Job Posting Lifecycle',
    COUNT_BIG(*)
FROM analytics.vw_JobPostingLifecycle

UNION ALL

SELECT
    'Job Posting Date Quality',
    COUNT_BIG(*)
FROM analytics.vw_JobPostingDateQuality;
GO


/* =========================================================
   VALIDATION 3: MONTHLY TRENDS
   ========================================================= */

SELECT *
FROM analytics.vw_JobMarketMonthlyTrends
ORDER BY month_start;
GO


/* =========================================================
   VALIDATION 4: WEEKLY TRENDS
   ========================================================= */

SELECT TOP 30 *
FROM analytics.vw_JobMarketWeeklyTrends
ORDER BY week_start;
GO


/* =========================================================
   VALIDATION 5: TOP ACTIVE DAYS
   ========================================================= */

SELECT TOP 30 *
FROM analytics.vw_JobMarketDailyTrends
ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 6: WEEKDAY DISTRIBUTION
   ========================================================= */

SELECT *
FROM analytics.vw_JobPostingWeekdayTrends
ORDER BY weekday_number;
GO


/* =========================================================
   VALIDATION 7: LIFECYCLE SUMMARY
   ========================================================= */

SELECT
    lifecycle_status,
    date_sequence_status,
    COUNT_BIG(*) AS total_postings,

    AVG(
        CAST(days_from_listing_to_expiry AS DECIMAL(18,2))
    ) AS average_days_to_expiry,

    AVG(
        CAST(days_from_listing_to_closure AS DECIMAL(18,2))
    ) AS average_days_to_closure

FROM analytics.vw_JobPostingLifecycle

GROUP BY
    lifecycle_status,
    date_sequence_status

ORDER BY total_postings DESC;
GO


/* =========================================================
   VALIDATION 8: DATE QUALITY SUMMARY
   ========================================================= */

SELECT
    date_quality_status,

    COUNT_BIG(*) AS total_postings

FROM analytics.vw_JobPostingDateQuality

GROUP BY date_quality_status

ORDER BY total_postings DESC;
GO


/* =========================================================
   PAGE 13 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 13 - JOB MARKET TRENDS COMPLETED';
GO
