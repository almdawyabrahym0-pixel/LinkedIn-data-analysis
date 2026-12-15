
/* ============================================================
   PROJECT  : LinkedIn Analytics
   DATABASE : LinkedInAnalyticsDB
   PAGE     : 07_BUSINESS_ANALYSIS_KPIs.sql

   PURPOSE:
   1. Create executive business KPIs.
   2. Analyze monthly job posting trends.
   3. Analyze work type distribution.
   4. Analyze experience levels.
   5. Analyze remote work demand.
   6. Analyze company performance.
   7. Analyze salaries by currency and pay period.

   SOURCE:
   core schema only.

   IMPORTANT:
   - CREATE OR ALTER VIEW only.
   - No source tables are modified.
   - No records are deleted.
   - Salary currencies are analyzed separately.
   ============================================================ */

USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;
GO

/* ============================================================
   STEP 01: ENSURE ANALYTICS SCHEMA
   ============================================================ */

IF SCHEMA_ID(N'analytics') IS NULL
    EXEC(N'CREATE SCHEMA analytics');
GO


/* ============================================================
   VIEW 01: EXECUTIVE SUMMARY
   One row containing overall business KPIs.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_KPI_ExecutiveSummary
AS

SELECT
    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT company_id) AS companies_with_job_postings,

    SUM(CASE
        WHEN views IS NOT NULL THEN views
        ELSE 0
    END) AS total_views,

    SUM(CASE
        WHEN applies IS NOT NULL THEN applies
        ELSE 0
    END) AS total_applications,

    CAST(
        100.0 * SUM(CAST(applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS overall_application_to_view_rate_pct,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1
        ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings,

    SUM(CASE
        WHEN normalized_salary IS NOT NULL
          OR med_salary IS NOT NULL
          OR min_salary IS NOT NULL
          OR max_salary IS NOT NULL
        THEN 1 ELSE 0
    END) AS postings_with_salary_information,

    SUM(CASE
        WHEN listed_time_datetime_utc IS NOT NULL
        THEN 1 ELSE 0
    END) AS postings_with_listing_date,

    SUM(CASE
        WHEN company_id IS NULL
        THEN 1 ELSE 0
    END) AS postings_missing_company_id

FROM core.postings;
GO


/* ============================================================
   VIEW 02: MONTHLY JOB TRENDS
   One row per listing month.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_MonthlyJobTrends
AS

SELECT
    YEAR(listed_time_datetime_utc) AS listing_year,

    MONTH(listed_time_datetime_utc) AS listing_month,

    DATEFROMPARTS(
        YEAR(listed_time_datetime_utc),
        MONTH(listed_time_datetime_utc),
        1
    ) AS listing_month_date,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT company_id) AS companies_count,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1
        ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct

FROM core.postings

WHERE listed_time_datetime_utc IS NOT NULL

GROUP BY
    YEAR(listed_time_datetime_utc),
    MONTH(listed_time_datetime_utc);
GO


/* ============================================================
   VIEW 03: WORK TYPE ANALYSIS
   One row per work type.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_WorkTypeAnalysis
AS

SELECT
    COALESCE(
        NULLIF(LTRIM(RTRIM(formatted_work_type)), N''),
        N'Unknown'
    ) AS work_type,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT company_id) AS companies_count,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1
        ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct

FROM core.postings

GROUP BY
    COALESCE(
        NULLIF(LTRIM(RTRIM(formatted_work_type)), N''),
        N'Unknown'
    );
GO


/* ============================================================
   VIEW 04: EXPERIENCE LEVEL ANALYSIS
   One row per experience level.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_ExperienceLevelAnalysis
AS

SELECT
    COALESCE(
        NULLIF(
            LTRIM(RTRIM(formatted_experience_level)),
            N''
        ),
        N'Unknown'
    ) AS experience_level,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT company_id) AS companies_count,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1
        ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct

FROM core.postings

GROUP BY
    COALESCE(
        NULLIF(
            LTRIM(RTRIM(formatted_experience_level)),
            N''
        ),
        N'Unknown'
    );
GO


/* ============================================================
   VIEW 05: REMOTE WORK ANALYSIS
   Remote / Non-Remote / Unknown.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_RemoteWorkAnalysis
AS

SELECT
    CASE
        WHEN remote_allowed = 1 THEN N'Remote'
        WHEN remote_allowed = 0 THEN N'Non-Remote'
        ELSE N'Unknown'
    END AS remote_work_status,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT company_id) AS companies_count,

    SUM(COALESCE(views, 0)) AS total_views,

    SUM(COALESCE(applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct,

    SUM(CASE
        WHEN sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings

FROM core.postings

GROUP BY
    CASE
        WHEN remote_allowed = 1 THEN N'Remote'
        WHEN remote_allowed = 0 THEN N'Non-Remote'
        ELSE N'Unknown'
    END;
GO


/* ============================================================
   VIEW 06: COMPANY PERFORMANCE
   One row per company with at least one job posting.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_CompanyPerformance
AS

SELECT
    p.company_id,

    COALESCE(
        c.name,
        MAX(p.company_name),
        N'Unknown Company'
    ) AS company_name,

    c.country,

    c.state,

    c.city,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(p.views, 0)) AS total_views,

    SUM(COALESCE(p.applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(p.applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(p.views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct,

    SUM(CASE
        WHEN p.remote_allowed = 1 THEN 1
        ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN p.sponsored = 1 THEN 1
        ELSE 0
    END) AS sponsored_job_postings

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

WHERE p.company_id IS NOT NULL

GROUP BY
    p.company_id,
    c.name,
    c.country,
    c.state,
    c.city;
GO


/* ============================================================
   VIEW 07: SALARY BY CURRENCY
   Salary metrics grouped by currency and pay period.
   Different currencies are never combined.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_SalaryByCurrency
AS

SELECT
    COALESCE(
        NULLIF(LTRIM(RTRIM(currency)), N''),
        N'Unknown'
    ) AS currency,

    COALESCE(
        NULLIF(LTRIM(RTRIM(pay_period)), N''),
        N'Unknown'
    ) AS pay_period,

    COALESCE(
        NULLIF(LTRIM(RTRIM(compensation_type)), N''),
        N'Unknown'
    ) AS compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT_BIG(med_salary) AS records_with_median_salary,

    MIN(min_salary) AS lowest_min_salary,

    AVG(CAST(med_salary AS DECIMAL(18,2)))
        AS average_median_salary,

    MAX(max_salary) AS highest_max_salary,

    AVG(
        CAST(
            CASE
                WHEN min_salary IS NOT NULL
                 AND max_salary IS NOT NULL
                THEN (min_salary + max_salary) / 2.0
                ELSE NULL
            END
            AS DECIMAL(18,2)
        )
    ) AS average_salary_midpoint

FROM core.salaries

GROUP BY
    COALESCE(
        NULLIF(LTRIM(RTRIM(currency)), N''),
        N'Unknown'
    ),
    COALESCE(
        NULLIF(LTRIM(RTRIM(pay_period)), N''),
        N'Unknown'
    ),
    COALESCE(
        NULLIF(LTRIM(RTRIM(compensation_type)), N''),
        N'Unknown'
    );
GO


/* ============================================================
   STEP 02: VALIDATE PAGE 07 VIEWS
   ============================================================ */

SELECT
    s.name AS schema_name,
    v.name AS view_name,
    v.create_date,
    v.modify_date
FROM sys.views v
INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id
WHERE s.name = N'analytics'
  AND v.name IN
  (
      N'vw_KPI_ExecutiveSummary',
      N'vw_MonthlyJobTrends',
      N'vw_WorkTypeAnalysis',
      N'vw_ExperienceLevelAnalysis',
      N'vw_RemoteWorkAnalysis',
      N'vw_CompanyPerformance',
      N'vw_SalaryByCurrency'
  )
ORDER BY v.name;
GO


/* ============================================================
   STEP 03: VIEW COUNT VALIDATION
   ============================================================ */

SELECT
    COUNT(*) AS page_07_views,

    CASE
        WHEN COUNT(*) = 7 THEN N'PASS'
        ELSE N'CHECK'
    END AS validation_status

FROM sys.views v
INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id
WHERE s.name = N'analytics'
  AND v.name IN
  (
      N'vw_KPI_ExecutiveSummary',
      N'vw_MonthlyJobTrends',
      N'vw_WorkTypeAnalysis',
      N'vw_ExperienceLevelAnalysis',
      N'vw_RemoteWorkAnalysis',
      N'vw_CompanyPerformance',
      N'vw_SalaryByCurrency'
  );
GO


/* ============================================================
   STEP 04: KPI EXECUTIVE SUMMARY
   ============================================================ */

SELECT *
FROM analytics.vw_KPI_ExecutiveSummary;
GO


/* ============================================================
   STEP 05: BUSINESS ANALYSIS ROW COUNTS
   ============================================================ */

SELECT
    N'Monthly Job Trends' AS view_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_MonthlyJobTrends

UNION ALL

SELECT
    N'Work Type Analysis',
    COUNT_BIG(*)
FROM analytics.vw_WorkTypeAnalysis

UNION ALL

SELECT
    N'Experience Level Analysis',
    COUNT_BIG(*)
FROM analytics.vw_ExperienceLevelAnalysis

UNION ALL

SELECT
    N'Remote Work Analysis',
    COUNT_BIG(*)
FROM analytics.vw_RemoteWorkAnalysis

UNION ALL

SELECT
    N'Company Performance',
    COUNT_BIG(*)
FROM analytics.vw_CompanyPerformance

UNION ALL

SELECT
    N'Salary By Currency',
    COUNT_BIG(*)
FROM analytics.vw_SalaryByCurrency;
GO


/* ============================================================
   STEP 06: BUSINESS ANALYSIS SAMPLE DATA
   ============================================================ */

SELECT TOP (20) *
FROM analytics.vw_WorkTypeAnalysis
ORDER BY total_job_postings DESC;
GO

SELECT TOP (20) *
FROM analytics.vw_ExperienceLevelAnalysis
ORDER BY total_job_postings DESC;
GO

SELECT TOP (20) *
FROM analytics.vw_CompanyPerformance
ORDER BY total_job_postings DESC;
GO

SELECT *
FROM analytics.vw_SalaryByCurrency
ORDER BY total_salary_records DESC;
GO


/* ============================================================
   STEP 07: FINAL PAGE SUMMARY
   ============================================================ */

SELECT
    N'PAGE 07 - BUSINESS ANALYSIS & KPIs' AS page_name,
    COUNT(*) AS created_views,
    N'COMPLETED' AS execution_status
FROM sys.views v
INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id
WHERE s.name = N'analytics'
  AND v.name IN
  (
      N'vw_KPI_ExecutiveSummary',
      N'vw_MonthlyJobTrends',
      N'vw_WorkTypeAnalysis',
      N'vw_ExperienceLevelAnalysis',
      N'vw_RemoteWorkAnalysis',
      N'vw_CompanyPerformance',
      N'vw_SalaryByCurrency'
  );
GO

PRINT '=============================================';
PRINT 'PAGE 07 BUSINESS ANALYSIS COMPLETED';
PRINT '7 BUSINESS ANALYTICS VIEWS CREATED';
PRINT 'CORE DATA WAS NOT MODIFIED';
PRINT 'READY FOR BUSINESS ANALYSIS';
PRINT '=============================================';
GO
