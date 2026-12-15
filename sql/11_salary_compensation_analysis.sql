
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 11_SALARY_Compensation_Analysis.sql

   PURPOSE:
   1. Salary Market Overview.
   2. Salary by Experience Level.
   3. Salary by Work Type.
   4. Salary by Company.
   5. Salary Data Quality.
   6. Job Salary Details.

   IMPORTANT:
   - Uses CORE tables only.
   - Does not modify RAW, STAGING, or CORE.
   - Keeps currencies and pay periods separate.
   - Does not convert currencies or salary periods.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: SALARY MARKET OVERVIEW
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SalaryMarketOverview
AS
WITH SalaryBase AS
(
    SELECT
        s.salary_id,
        s.job_id,
        s.currency,
        s.pay_period,
        s.compensation_type,
        s.min_salary,
        s.med_salary,
        s.max_salary,

        CAST(
            COALESCE(
                s.med_salary,

                CASE
                    WHEN s.min_salary IS NOT NULL
                     AND s.max_salary IS NOT NULL
                    THEN
                        (s.min_salary + s.max_salary) / 2.0
                    ELSE NULL
                END,

                s.max_salary,
                s.min_salary
            )
            AS DECIMAL(28,4)
        ) AS reference_salary

    FROM core.salaries s
)
SELECT
    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT(reference_salary) AS records_with_salary_value,

    COUNT(DISTINCT job_id) AS jobs_with_salary,

    MIN(min_salary) AS lowest_min_salary,

    AVG(reference_salary) AS average_reference_salary,

    AVG(med_salary) AS average_median_salary,

    MAX(max_salary) AS highest_max_salary

FROM SalaryBase

GROUP BY
    currency,
    pay_period,
    compensation_type;
GO


/* =========================================================
   VIEW 2: SALARY BY EXPERIENCE LEVEL
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SalaryByExperience
AS
WITH SalaryBase AS
(
    SELECT
        COALESCE(
            NULLIF(LTRIM(RTRIM(p.formatted_experience_level)), ''),
            'Unknown'
        ) AS experience_level,

        s.currency,
        s.pay_period,
        s.compensation_type,

        s.salary_id,
        s.job_id,
        s.min_salary,
        s.med_salary,
        s.max_salary,

        CAST(
            COALESCE(
                s.med_salary,

                CASE
                    WHEN s.min_salary IS NOT NULL
                     AND s.max_salary IS NOT NULL
                    THEN
                        (s.min_salary + s.max_salary) / 2.0
                    ELSE NULL
                END,

                s.max_salary,
                s.min_salary
            )
            AS DECIMAL(28,4)
        ) AS reference_salary

    FROM core.salaries s

    INNER JOIN core.postings p
        ON s.job_id = p.job_id
)
SELECT
    experience_level,
    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT(DISTINCT job_id) AS total_jobs,

    AVG(reference_salary) AS average_reference_salary,

    AVG(min_salary) AS average_min_salary,

    AVG(med_salary) AS average_median_salary,

    AVG(max_salary) AS average_max_salary

FROM SalaryBase

GROUP BY
    experience_level,
    currency,
    pay_period,
    compensation_type;
GO


/* =========================================================
   VIEW 3: SALARY BY WORK TYPE
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SalaryByWorkType
AS
WITH SalaryBase AS
(
    SELECT
        COALESCE(
            NULLIF(LTRIM(RTRIM(p.formatted_work_type)), ''),
            'Unknown'
        ) AS work_type,

        s.currency,
        s.pay_period,
        s.compensation_type,

        s.salary_id,
        s.job_id,
        s.min_salary,
        s.med_salary,
        s.max_salary,

        CAST(
            COALESCE(
                s.med_salary,

                CASE
                    WHEN s.min_salary IS NOT NULL
                     AND s.max_salary IS NOT NULL
                    THEN
                        (s.min_salary + s.max_salary) / 2.0
                    ELSE NULL
                END,

                s.max_salary,
                s.min_salary
            )
            AS DECIMAL(28,4)
        ) AS reference_salary

    FROM core.salaries s

    INNER JOIN core.postings p
        ON s.job_id = p.job_id
)
SELECT
    work_type,
    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT(DISTINCT job_id) AS total_jobs,

    AVG(reference_salary) AS average_reference_salary,

    AVG(min_salary) AS average_min_salary,

    AVG(med_salary) AS average_median_salary,

    AVG(max_salary) AS average_max_salary

FROM SalaryBase

GROUP BY
    work_type,
    currency,
    pay_period,
    compensation_type;
GO


/* =========================================================
   VIEW 4: SALARY BY COMPANY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SalaryByCompany
AS
WITH SalaryBase AS
(
    SELECT
        p.company_id,

        COALESCE(
            NULLIF(LTRIM(RTRIM(c.name)), ''),
            'Unknown Company'
        ) AS company_name,

        s.currency,
        s.pay_period,
        s.compensation_type,

        s.salary_id,
        s.job_id,

        CAST(
            COALESCE(
                s.med_salary,

                CASE
                    WHEN s.min_salary IS NOT NULL
                     AND s.max_salary IS NOT NULL
                    THEN
                        (s.min_salary + s.max_salary) / 2.0
                    ELSE NULL
                END,

                s.max_salary,
                s.min_salary
            )
            AS DECIMAL(28,4)
        ) AS reference_salary

    FROM core.salaries s

    INNER JOIN core.postings p
        ON s.job_id = p.job_id

    LEFT JOIN core.companies c
        ON p.company_id = c.company_id
)
SELECT
    company_id,
    company_name,
    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT(DISTINCT job_id) AS total_jobs,

    AVG(reference_salary) AS average_reference_salary,

    MIN(reference_salary) AS lowest_reference_salary,

    MAX(reference_salary) AS highest_reference_salary

FROM SalaryBase

GROUP BY
    company_id,
    company_name,
    currency,
    pay_period,
    compensation_type;
GO


/* =========================================================
   VIEW 5: SALARY DATA QUALITY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SalaryDataQuality
AS
SELECT
    s.salary_id,
    s.job_id,

    s.min_salary,
    s.med_salary,
    s.max_salary,

    s.currency,
    s.pay_period,
    s.compensation_type,

    CASE
        WHEN s.min_salary IS NULL
         AND s.med_salary IS NULL
         AND s.max_salary IS NULL
            THEN 'Missing Salary Values'

        WHEN
            (s.min_salary IS NOT NULL AND s.min_salary <= 0)
            OR
            (s.med_salary IS NOT NULL AND s.med_salary <= 0)
            OR
            (s.max_salary IS NOT NULL AND s.max_salary <= 0)
            THEN 'Invalid or Non-Positive Salary'

        WHEN s.min_salary IS NOT NULL
         AND s.med_salary IS NOT NULL
         AND s.min_salary > s.med_salary
            THEN 'Minimum Greater Than Median'

        WHEN s.med_salary IS NOT NULL
         AND s.max_salary IS NOT NULL
         AND s.med_salary > s.max_salary
            THEN 'Median Greater Than Maximum'

        WHEN s.min_salary IS NOT NULL
         AND s.max_salary IS NOT NULL
         AND s.min_salary > s.max_salary
            THEN 'Minimum Greater Than Maximum'

        ELSE 'Valid Salary Record'
    END AS salary_quality_status

FROM core.salaries s;
GO


/* =========================================================
   VIEW 6: JOB SALARY DETAILS
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_JobSalaryDetails
AS
SELECT
    s.salary_id,
    s.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ) AS company_name,

    p.formatted_experience_level AS experience_level,

    p.formatted_work_type AS work_type,

    p.location,

    s.min_salary,
    s.med_salary,
    s.max_salary,

    CAST(
        COALESCE(
            s.med_salary,

            CASE
                WHEN s.min_salary IS NOT NULL
                 AND s.max_salary IS NOT NULL
                THEN
                    (s.min_salary + s.max_salary) / 2.0
                ELSE NULL
            END,

            s.max_salary,
            s.min_salary
        )
        AS DECIMAL(28,4)
    ) AS reference_salary,

    s.currency,
    s.pay_period,
    s.compensation_type

FROM core.salaries s

INNER JOIN core.postings p
    ON s.job_id = p.job_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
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
      'vw_SalaryMarketOverview',
      'vw_SalaryByExperience',
      'vw_SalaryByWorkType',
      'vw_SalaryByCompany',
      'vw_SalaryDataQuality',
      'vw_JobSalaryDetails'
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
      'vw_SalaryMarketOverview',
      'vw_SalaryByExperience',
      'vw_SalaryByWorkType',
      'vw_SalaryByCompany',
      'vw_SalaryDataQuality',
      'vw_JobSalaryDetails'
  );
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Salary Market Overview' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_SalaryMarketOverview

UNION ALL

SELECT
    'Salary By Experience',
    COUNT_BIG(*)
FROM analytics.vw_SalaryByExperience

UNION ALL

SELECT
    'Salary By Work Type',
    COUNT_BIG(*)
FROM analytics.vw_SalaryByWorkType

UNION ALL

SELECT
    'Salary By Company',
    COUNT_BIG(*)
FROM analytics.vw_SalaryByCompany

UNION ALL

SELECT
    'Salary Data Quality',
    COUNT_BIG(*)
FROM analytics.vw_SalaryDataQuality

UNION ALL

SELECT
    'Job Salary Details',
    COUNT_BIG(*)
FROM analytics.vw_JobSalaryDetails;
GO


/* =========================================================
   VALIDATION 3: SALARY MARKET OVERVIEW
   ========================================================= */

SELECT *
FROM analytics.vw_SalaryMarketOverview
ORDER BY total_salary_records DESC;
GO


/* =========================================================
   VALIDATION 4: SALARY BY EXPERIENCE
   ========================================================= */

SELECT TOP 30
    experience_level,
    currency,
    pay_period,
    compensation_type,
    total_salary_records,
    total_jobs,
    average_reference_salary,
    average_min_salary,
    average_median_salary,
    average_max_salary

FROM analytics.vw_SalaryByExperience

ORDER BY total_salary_records DESC;
GO


/* =========================================================
   VALIDATION 5: SALARY BY WORK TYPE
   ========================================================= */

SELECT TOP 30
    work_type,
    currency,
    pay_period,
    compensation_type,
    total_salary_records,
    total_jobs,
    average_reference_salary,
    average_min_salary,
    average_median_salary,
    average_max_salary

FROM analytics.vw_SalaryByWorkType

ORDER BY total_salary_records DESC;
GO


/* =========================================================
   VALIDATION 6: TOP COMPANIES BY SALARY RECORDS
   ========================================================= */

SELECT TOP 30
    company_id,
    company_name,
    currency,
    pay_period,
    compensation_type,
    total_salary_records,
    total_jobs,
    average_reference_salary,
    lowest_reference_salary,
    highest_reference_salary

FROM analytics.vw_SalaryByCompany

ORDER BY total_salary_records DESC;
GO


/* =========================================================
   VALIDATION 7: SALARY DATA QUALITY SUMMARY
   ========================================================= */

SELECT
    salary_quality_status,
    COUNT_BIG(*) AS total_records

FROM analytics.vw_SalaryDataQuality

GROUP BY salary_quality_status

ORDER BY total_records DESC;
GO


/* =========================================================
   VALIDATION 8: SALARY DATA QUALITY DETAILS
   ========================================================= */

SELECT TOP 100
    salary_id,
    job_id,
    min_salary,
    med_salary,
    max_salary,
    currency,
    pay_period,
    salary_quality_status

FROM analytics.vw_SalaryDataQuality

WHERE salary_quality_status <> 'Valid Salary Record'

ORDER BY salary_id;
GO


/* =========================================================
   VALIDATION 9: JOB SALARY DETAILS SAMPLE
   ========================================================= */

SELECT TOP 100
    salary_id,
    job_id,
    job_title,
    company_name,
    experience_level,
    work_type,
    location,
    min_salary,
    med_salary,
    max_salary,
    reference_salary,
    currency,
    pay_period

FROM analytics.vw_JobSalaryDetails

ORDER BY salary_id;
GO


/* =========================================================
   PAGE 11 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 11 - SALARY & COMPENSATION ANALYSIS COMPLETED';
GO
