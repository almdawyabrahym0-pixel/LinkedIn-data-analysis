
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 08_ADVANCED_INSIGHTS_Anomaly_Detection.sql

   PURPOSE:
   1. Salary Anomaly Detection.
   2. Job Engagement Anomaly Detection.
   3. Posting Date Quality Review.
   4. Company Performance Anomaly Detection.
   5. Advanced Anomaly Summary.

   METHOD:
   - Interquartile Range (IQR).
   - Separate salary analysis by currency and pay period.
   - No automatic deletion or modification of data.

   IMPORTANT:
   - Creates 5 Analytics Views.
   - Reads from CORE and existing ANALYTICS views.
   - Does not modify RAW, STAGING, or CORE.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: SALARY ANOMALY REVIEW
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_AnomalySalaryReview
AS
WITH SalaryBase AS
(
    SELECT
        salary_id,
        job_id,
        currency,
        pay_period,
        compensation_type,
        min_salary,
        med_salary,
        max_salary,

        CAST(
            COALESCE(
                med_salary,
                CASE
                    WHEN min_salary IS NOT NULL
                     AND max_salary IS NOT NULL
                    THEN (min_salary + max_salary) / 2.0
                    ELSE NULL
                END,
                max_salary,
                min_salary
            ) AS DECIMAL(28,4)
        ) AS reference_salary

    FROM core.salaries
),
SalaryPercentiles AS
(
    SELECT
        *,
        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY reference_salary)
            OVER (
                PARTITION BY
                    currency,
                    pay_period,
                    compensation_type
            ) AS q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY reference_salary)
            OVER (
                PARTITION BY
                    currency,
                    pay_period,
                    compensation_type
            ) AS q3

    FROM SalaryBase
    WHERE reference_salary > 0
),
SalaryBounds AS
(
    SELECT
        *,
        q1 - (1.5 * (q3 - q1)) AS lower_bound,
        q3 + (1.5 * (q3 - q1)) AS upper_bound

    FROM SalaryPercentiles
)
SELECT
    salary_id,
    job_id,
    currency,
    pay_period,
    compensation_type,
    min_salary,
    med_salary,
    max_salary,
    reference_salary,

    CAST(q1 AS DECIMAL(28,4)) AS q1,
    CAST(q3 AS DECIMAL(28,4)) AS q3,
    CAST(lower_bound AS DECIMAL(28,4)) AS lower_bound,
    CAST(upper_bound AS DECIMAL(28,4)) AS upper_bound,

    CASE
        WHEN reference_salary < lower_bound
            THEN 'Low Salary Outlier'

        WHEN reference_salary > upper_bound
            THEN 'High Salary Outlier'

        ELSE 'Normal'
    END AS anomaly_status

FROM SalaryBounds

UNION ALL

SELECT
    salary_id,
    job_id,
    currency,
    pay_period,
    compensation_type,
    min_salary,
    med_salary,
    max_salary,
    reference_salary,
    NULL,
    NULL,
    NULL,
    NULL,

    CASE
        WHEN reference_salary IS NULL
            THEN 'Missing Salary Value'

        ELSE 'Invalid or Non-Positive Salary'
    END

FROM SalaryBase
WHERE reference_salary IS NULL
   OR reference_salary <= 0;
GO


/* =========================================================
   VIEW 2: JOB ENGAGEMENT ANOMALIES
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_AnomalyJobEngagement
AS
WITH JobMetrics AS
(
    SELECT
        p.job_id,
        p.company_id,
        p.title,
        p.location,
        p.views,
        p.applies,
        v.metric_name,
        v.metric_value

    FROM core.postings p

    CROSS APPLY
    (
        VALUES
            ('Views', p.views),
            ('Applications', p.applies)
    ) v(metric_name, metric_value)

    WHERE v.metric_value IS NOT NULL
),
MetricPercentiles AS
(
    SELECT
        *,
        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY metric_value)
            OVER (
                PARTITION BY metric_name
            ) AS q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY metric_value)
            OVER (
                PARTITION BY metric_name
            ) AS q3

    FROM JobMetrics
),
MetricBounds AS
(
    SELECT
        *,
        q1 - (1.5 * (q3 - q1)) AS lower_bound,
        q3 + (1.5 * (q3 - q1)) AS upper_bound

    FROM MetricPercentiles
)
SELECT
    job_id,
    company_id,
    title,
    location,
    views,
    applies,
    metric_name,
    metric_value,

    CAST(q1 AS DECIMAL(28,2)) AS q1,
    CAST(q3 AS DECIMAL(28,2)) AS q3,
    CAST(lower_bound AS DECIMAL(28,2)) AS lower_bound,
    CAST(upper_bound AS DECIMAL(28,2)) AS upper_bound,

    CASE
        WHEN metric_value < lower_bound
            THEN 'Low Outlier'

        WHEN metric_value > upper_bound
            THEN 'High Outlier'

        ELSE 'Normal'
    END AS anomaly_status

FROM MetricBounds;
GO


/* =========================================================
   VIEW 3: POSTING DATE QUALITY REVIEW
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_AnomalyPostingDates
AS
SELECT
    job_id,
    company_id,
    title,
    original_listed_time_datetime_utc,
    listed_time_datetime_utc,
    expiry_datetime_utc,
    closed_time_datetime_utc,

    CASE
        WHEN listed_time_datetime_utc IS NULL
            THEN 'Missing Listed Date'

        WHEN expiry_datetime_utc IS NOT NULL
         AND expiry_datetime_utc < listed_time_datetime_utc
            THEN 'Expiry Before Listed Date'

        WHEN closed_time_datetime_utc IS NOT NULL
         AND closed_time_datetime_utc < listed_time_datetime_utc
            THEN 'Closed Before Listed Date'

        WHEN expiry_datetime_utc IS NOT NULL
         AND closed_time_datetime_utc IS NOT NULL
         AND expiry_datetime_utc < closed_time_datetime_utc
            THEN 'Expiry Before Closed Date'

        ELSE 'Normal'
    END AS date_quality_status

FROM core.postings;
GO


/* =========================================================
   VIEW 4: COMPANY PERFORMANCE ANOMALIES
   Correct source column names:
   total_job_postings
   remote_job_postings
   sponsored_job_postings
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_AnomalyCompanyPerformance
AS
WITH CompanyMetrics AS
(
    SELECT
        company_id,
        company_name,
        country,
        state,
        city,
        total_job_postings,
        total_views,
        total_applications,
        application_to_view_rate_pct,
        remote_job_postings,
        sponsored_job_postings,

        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY total_job_postings)
            OVER () AS jobs_q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY total_job_postings)
            OVER () AS jobs_q3,

        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY total_applications)
            OVER () AS applications_q1,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY total_applications)
            OVER () AS applications_q3

    FROM analytics.vw_CompanyPerformance
),
CompanyBounds AS
(
    SELECT
        *,
        jobs_q3 + (1.5 * (jobs_q3 - jobs_q1))
            AS jobs_upper_bound,

        applications_q3 +
            (1.5 * (applications_q3 - applications_q1))
            AS applications_upper_bound

    FROM CompanyMetrics
)
SELECT
    company_id,
    company_name,
    country,
    state,
    city,
    total_job_postings,
    total_views,
    total_applications,
    application_to_view_rate_pct,
    remote_job_postings,
    sponsored_job_postings,

    CAST(jobs_upper_bound AS DECIMAL(28,2))
        AS jobs_upper_bound,

    CAST(applications_upper_bound AS DECIMAL(28,2))
        AS applications_upper_bound,

    CASE
        WHEN total_job_postings > jobs_upper_bound
         AND total_applications > applications_upper_bound
            THEN 'High Jobs and Applications'

        WHEN total_job_postings > jobs_upper_bound
            THEN 'Unusually High Job Count'

        WHEN total_applications > applications_upper_bound
            THEN 'Unusually High Applications'

        ELSE 'Normal'
    END AS anomaly_status

FROM CompanyBounds;
GO


/* =========================================================
   VIEW 5: ADVANCED ANOMALY SUMMARY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_AnomalySummary
AS

SELECT
    'Salary' AS analysis_area,
    anomaly_status,
    COUNT_BIG(*) AS records_count

FROM analytics.vw_AnomalySalaryReview

WHERE anomaly_status <> 'Normal'

GROUP BY anomaly_status

UNION ALL

SELECT
    'Job Engagement',
    metric_name + ' - ' + anomaly_status,
    COUNT_BIG(*)

FROM analytics.vw_AnomalyJobEngagement

WHERE anomaly_status <> 'Normal'

GROUP BY
    metric_name,
    anomaly_status

UNION ALL

SELECT
    'Posting Dates',
    date_quality_status,
    COUNT_BIG(*)

FROM analytics.vw_AnomalyPostingDates

WHERE date_quality_status <> 'Normal'

GROUP BY date_quality_status

UNION ALL

SELECT
    'Company Performance',
    anomaly_status,
    COUNT_BIG(*)

FROM analytics.vw_AnomalyCompanyPerformance

WHERE anomaly_status <> 'Normal'

GROUP BY anomaly_status;
GO


/* =========================================================
   VALIDATION 1: CREATED VIEWS
   Expected = 5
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
      'vw_AnomalySalaryReview',
      'vw_AnomalyJobEngagement',
      'vw_AnomalyPostingDates',
      'vw_AnomalyCompanyPerformance',
      'vw_AnomalySummary'
  )

ORDER BY v.name;


SELECT
    COUNT(*) AS created_views,

    CASE
        WHEN COUNT(*) = 5
            THEN 'PASS'
        ELSE 'CHECK'
    END AS validation_status

FROM sys.views v

INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id

WHERE s.name = 'analytics'
  AND v.name IN
  (
      'vw_AnomalySalaryReview',
      'vw_AnomalyJobEngagement',
      'vw_AnomalyPostingDates',
      'vw_AnomalyCompanyPerformance',
      'vw_AnomalySummary'
  );
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Salary Anomaly Review' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_AnomalySalaryReview

UNION ALL

SELECT
    'Job Engagement Anomalies',
    COUNT_BIG(*)
FROM analytics.vw_AnomalyJobEngagement

UNION ALL

SELECT
    'Posting Date Review',
    COUNT_BIG(*)
FROM analytics.vw_AnomalyPostingDates

UNION ALL

SELECT
    'Company Performance Anomalies',
    COUNT_BIG(*)
FROM analytics.vw_AnomalyCompanyPerformance

UNION ALL

SELECT
    'Anomaly Summary',
    COUNT_BIG(*)
FROM analytics.vw_AnomalySummary;
GO


/* =========================================================
   VALIDATION 3: SALARY ANOMALIES
   ========================================================= */

SELECT TOP 30
    salary_id,
    job_id,
    currency,
    pay_period,
    min_salary,
    med_salary,
    max_salary,
    reference_salary,
    lower_bound,
    upper_bound,
    anomaly_status

FROM analytics.vw_AnomalySalaryReview

WHERE anomaly_status <> 'Normal'

ORDER BY reference_salary DESC;
GO


/* =========================================================
   VALIDATION 4: JOB ENGAGEMENT ANOMALIES
   ========================================================= */

SELECT TOP 30
    job_id,
    title,
    views,
    applies,
    metric_name,
    metric_value,
    lower_bound,
    upper_bound,
    anomaly_status

FROM analytics.vw_AnomalyJobEngagement

WHERE anomaly_status <> 'Normal'

ORDER BY metric_value DESC;
GO


/* =========================================================
   VALIDATION 5: POSTING DATE QUALITY
   ========================================================= */

SELECT
    date_quality_status,
    COUNT_BIG(*) AS records_count

FROM analytics.vw_AnomalyPostingDates

GROUP BY date_quality_status

ORDER BY records_count DESC;
GO


/* =========================================================
   VALIDATION 6: COMPANY PERFORMANCE ANOMALIES
   ========================================================= */

SELECT TOP 30
    company_id,
    company_name,
    country,
    total_job_postings,
    total_views,
    total_applications,
    application_to_view_rate_pct,
    anomaly_status

FROM analytics.vw_AnomalyCompanyPerformance

WHERE anomaly_status <> 'Normal'

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 7: FINAL ANOMALY SUMMARY
   ========================================================= */

SELECT
    analysis_area,
    anomaly_status,
    records_count

FROM analytics.vw_AnomalySummary

ORDER BY
    analysis_area,
    records_count DESC;
GO


/* =========================================================
   PAGE 08 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 08 - ADVANCED INSIGHTS & ANOMALY DETECTION COMPLETED';
GO
