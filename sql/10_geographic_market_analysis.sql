
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 10_GEOGRAPHIC_Global_Market_Analysis.sql

   PURPOSE:
   1. Geographic Market Overview.
   2. Country Job Demand.
   3. State Job Demand.
   4. City Job Demand.
   5. Remote Work by Country.
   6. Salary Analysis by Country.

   IMPORTANT:
   - Read-only analytical views.
   - Uses CORE tables.
   - Does not modify RAW, STAGING, or CORE.
   - Unknown locations are preserved.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: GEOGRAPHIC MARKET OVERVIEW
   Overall geographic KPIs.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_GeoMarketOverview
AS
WITH GeographicBase AS
(
    SELECT
        p.job_id,
        c.country,
        c.state,
        c.city,
        p.remote_allowed
    FROM core.postings p
    LEFT JOIN core.companies c
        ON p.company_id = c.company_id
)
SELECT
    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT country) AS countries_count,
    COUNT(DISTINCT state) AS states_count,
    COUNT(DISTINCT city) AS cities_count,

    SUM(CASE
        WHEN country IS NULL THEN 1 ELSE 0
    END) AS jobs_with_unknown_country,

    SUM(CASE
        WHEN remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN remote_allowed = 0 THEN 1 ELSE 0
    END) AS non_remote_job_postings,

    SUM(CASE
        WHEN remote_allowed IS NULL THEN 1 ELSE 0
    END) AS jobs_with_unknown_remote_status

FROM GeographicBase;
GO


/* =========================================================
   VIEW 2: COUNTRY JOB DEMAND
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CountryJobDemand
AS
SELECT
    COALESCE(c.country, N'Unknown Country') AS country,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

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
        WHEN p.remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN p.sponsored = 1 THEN 1 ELSE 0
    END) AS sponsored_job_postings

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    COALESCE(c.country, N'Unknown Country');
GO


/* =========================================================
   VIEW 3: STATE JOB DEMAND
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_StateJobDemand
AS
SELECT
    COALESCE(c.country, N'Unknown Country') AS country,

    COALESCE(c.state, N'Unknown State') AS state,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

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
        WHEN p.remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    COALESCE(c.country, N'Unknown Country'),
    COALESCE(c.state, N'Unknown State');
GO


/* =========================================================
   VIEW 4: CITY JOB DEMAND
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CityJobDemand
AS
SELECT
    COALESCE(c.country, N'Unknown Country') AS country,

    COALESCE(c.state, N'Unknown State') AS state,

    COALESCE(c.city, N'Unknown City') AS city,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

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
        WHEN p.remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    COALESCE(c.country, N'Unknown Country'),
    COALESCE(c.state, N'Unknown State'),
    COALESCE(c.city, N'Unknown City');
GO


/* =========================================================
   VIEW 5: REMOTE WORK BY COUNTRY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_RemoteWorkByCountry
AS
SELECT
    COALESCE(c.country, N'Unknown Country') AS country,

    CASE
        WHEN p.remote_allowed = 1 THEN 'Remote'
        WHEN p.remote_allowed = 0 THEN 'Non-Remote'
        ELSE 'Unknown'
    END AS work_location_type,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

    SUM(COALESCE(p.views, 0)) AS total_views,

    SUM(COALESCE(p.applies, 0)) AS total_applications,

    CAST(
        100.0 * SUM(CAST(p.applies AS DECIMAL(28,4)))
        / NULLIF(
            SUM(CAST(p.views AS DECIMAL(28,4))),
            0
        )
        AS DECIMAL(10,2)
    ) AS application_to_view_rate_pct

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    COALESCE(c.country, N'Unknown Country'),

    CASE
        WHEN p.remote_allowed = 1 THEN 'Remote'
        WHEN p.remote_allowed = 0 THEN 'Non-Remote'
        ELSE 'Unknown'
    END;
GO


/* =========================================================
   VIEW 6: SALARY ANALYSIS BY COUNTRY
   Keep currencies and pay periods separate.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_GeoSalaryAnalysis
AS
WITH SalaryBase AS
(
    SELECT
        COALESCE(c.country, N'Unknown Country') AS country,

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

    LEFT JOIN core.companies c
        ON p.company_id = c.company_id
)
SELECT
    country,
    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS salary_records,

    COUNT(reference_salary) AS records_with_salary_value,

    MIN(min_salary) AS lowest_min_salary,

    AVG(reference_salary) AS average_reference_salary,

    MAX(max_salary) AS highest_max_salary

FROM SalaryBase

GROUP BY
    country,
    currency,
    pay_period,
    compensation_type;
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
      'vw_GeoMarketOverview',
      'vw_CountryJobDemand',
      'vw_StateJobDemand',
      'vw_CityJobDemand',
      'vw_RemoteWorkByCountry',
      'vw_GeoSalaryAnalysis'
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
      'vw_GeoMarketOverview',
      'vw_CountryJobDemand',
      'vw_StateJobDemand',
      'vw_CityJobDemand',
      'vw_RemoteWorkByCountry',
      'vw_GeoSalaryAnalysis'
  );
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Geographic Market Overview' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_GeoMarketOverview

UNION ALL

SELECT
    'Country Job Demand',
    COUNT_BIG(*)
FROM analytics.vw_CountryJobDemand

UNION ALL

SELECT
    'State Job Demand',
    COUNT_BIG(*)
FROM analytics.vw_StateJobDemand

UNION ALL

SELECT
    'City Job Demand',
    COUNT_BIG(*)
FROM analytics.vw_CityJobDemand

UNION ALL

SELECT
    'Remote Work By Country',
    COUNT_BIG(*)
FROM analytics.vw_RemoteWorkByCountry

UNION ALL

SELECT
    'Geographic Salary Analysis',
    COUNT_BIG(*)
FROM analytics.vw_GeoSalaryAnalysis;
GO


/* =========================================================
   VALIDATION 3: GEOGRAPHIC MARKET OVERVIEW
   ========================================================= */

SELECT *
FROM analytics.vw_GeoMarketOverview;
GO


/* =========================================================
   VALIDATION 4: TOP COUNTRIES
   ========================================================= */

SELECT TOP 20
    country,
    total_job_postings,
    total_companies,
    total_views,
    total_applications,
    application_to_view_rate_pct,
    remote_job_postings,
    sponsored_job_postings

FROM analytics.vw_CountryJobDemand

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 5: TOP STATES
   ========================================================= */

SELECT TOP 20
    country,
    state,
    total_job_postings,
    total_companies,
    total_views,
    total_applications,
    application_to_view_rate_pct

FROM analytics.vw_StateJobDemand

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 6: TOP CITIES
   ========================================================= */

SELECT TOP 20
    country,
    state,
    city,
    total_job_postings,
    total_companies,
    total_views,
    total_applications

FROM analytics.vw_CityJobDemand

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 7: REMOTE WORK BY COUNTRY
   ========================================================= */

SELECT TOP 30
    country,
    work_location_type,
    total_job_postings,
    total_companies,
    total_views,
    total_applications,
    application_to_view_rate_pct

FROM analytics.vw_RemoteWorkByCountry

ORDER BY
    country,
    total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 8: SALARY BY COUNTRY
   ========================================================= */

SELECT TOP 30
    country,
    currency,
    pay_period,
    compensation_type,
    salary_records,
    records_with_salary_value,
    lowest_min_salary,
    average_reference_salary,
    highest_max_salary

FROM analytics.vw_GeoSalaryAnalysis

ORDER BY salary_records DESC;
GO


/* =========================================================
   PAGE 10 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 10 - GEOGRAPHIC & GLOBAL MARKET ANALYSIS COMPLETED';
GO
