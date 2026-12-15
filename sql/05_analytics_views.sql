/* ============================================================
   PROJECT  : LinkedIn Analytics
   DATABASE : LinkedInAnalyticsDB
   PAGE     : 05_ANALYTICS_Views.sql

   PURPOSE:
   1. Create analytical views.
   2. Prepare business-ready datasets.
   3. Analyze job postings.
   4. Analyze companies and industries.
   5. Analyze skill demand.
   6. Analyze salaries and compensation.
   7. Analyze job benefits.
   8. Analyze geographic distribution.
   9. Validate analytical views.

   SOURCE:
   core schema only.

   IMPORTANT:
   - No source tables are modified.
   - No records are deleted.
   - Views are created using CREATE OR ALTER.
   - Orphan records remain preserved in exceptions.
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
   VIEW 01: JOB OVERVIEW
   One row per job posting.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_JobOverview
AS

SELECT
    p.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(c.name, p.company_name) AS company_name,

    CASE
        WHEN c.company_id IS NOT NULL THEN N'Matched'
        WHEN p.company_id IS NULL THEN N'Missing Company ID'
        ELSE N'Unmatched Company ID'
    END AS company_match_status,

    c.country,
    c.state,
    c.city,

    p.location,

    p.formatted_work_type,
    p.work_type,

    p.formatted_experience_level,

    p.remote_allowed,

    p.sponsored,

    p.views,
    p.applies,

    CASE
        WHEN p.views > 0
        THEN CAST(
            100.0 * p.applies / NULLIF(p.views, 0)
            AS DECIMAL(10,2)
        )
        ELSE NULL
    END AS application_to_view_rate_pct,

    p.max_salary,
    p.med_salary,
    p.min_salary,
    p.normalized_salary,

    COALESCE(
        p.normalized_salary,
        p.med_salary,
        CASE
            WHEN p.min_salary IS NOT NULL
             AND p.max_salary IS NOT NULL
            THEN (p.min_salary + p.max_salary) / 2.0
            ELSE NULL
        END,
        p.max_salary,
        p.min_salary
    ) AS estimated_salary,

    p.pay_period,
    p.currency,
    p.compensation_type,

    p.original_listed_time_datetime_utc,
    p.listed_time_datetime_utc,
    p.expiry_datetime_utc,
    p.closed_time_datetime_utc,

    p.application_type,
    p.job_posting_url,
    p.application_url_clean,
    p.url_cleaning_action,

    p.posting_domain

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 02: COMPANY OVERVIEW
   One row per company.
   Includes latest employee snapshot.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_CompanyOverview
AS

WITH LatestEmployeeCounts AS
(
    SELECT
        ec.company_id,
        ec.employee_count,
        ec.follower_count,
        ec.time_recorded,
        ec.time_recorded_datetime_utc,

        ROW_NUMBER() OVER
        (
            PARTITION BY ec.company_id
            ORDER BY
                ec.time_recorded_datetime_utc DESC,
                ec.time_recorded DESC,
                ec.employee_count_id DESC
        ) AS rn

    FROM core.employee_counts ec
),

CompanyIndustryList AS
(
    SELECT
        x.company_id,

        STRING_AGG(
            CONVERT(NVARCHAR(MAX), x.industry),
            N' | '
        ) AS industries

    FROM
    (
        SELECT DISTINCT
            company_id,
            industry
        FROM core.company_industries
        WHERE industry IS NOT NULL
    ) x

    GROUP BY x.company_id
),

CompanySpecialityList AS
(
    SELECT
        x.company_id,

        STRING_AGG(
            CONVERT(NVARCHAR(MAX), x.speciality),
            N' | '
        ) AS specialities

    FROM
    (
        SELECT DISTINCT
            company_id,
            speciality
        FROM core.company_specialities
        WHERE speciality IS NOT NULL
    ) x

    GROUP BY x.company_id
),

CompanyJobStats AS
(
    SELECT
        company_id,

        COUNT_BIG(*) AS total_job_postings,

        SUM(
            CASE
                WHEN remote_allowed = 1 THEN 1
                ELSE 0
            END
        ) AS remote_job_postings,

        AVG(
            CAST(
                COALESCE(
                    normalized_salary,
                    med_salary,
                    CASE
                        WHEN min_salary IS NOT NULL
                         AND max_salary IS NOT NULL
                        THEN (min_salary + max_salary) / 2.0
                        ELSE NULL
                    END
                )
                AS DECIMAL(18,2)
            )
        ) AS average_estimated_salary

    FROM core.postings

    WHERE company_id IS NOT NULL

    GROUP BY company_id
)

SELECT
    c.company_id,
    c.name AS company_name,

    c.description,

    c.company_size,

    c.country,
    c.state,
    c.city,
    c.zip_code,
    c.address,

    c.url,
    c.url_type,

    cil.industries,
    csl.specialities,

    lec.employee_count AS latest_employee_count,
    lec.follower_count AS latest_follower_count,

    lec.time_recorded_datetime_utc AS employee_data_recorded_at,

    COALESCE(cjs.total_job_postings, 0)
        AS total_job_postings,

    COALESCE(cjs.remote_job_postings, 0)
        AS remote_job_postings,

    cjs.average_estimated_salary

FROM core.companies c

LEFT JOIN LatestEmployeeCounts lec
    ON c.company_id = lec.company_id
    AND lec.rn = 1

LEFT JOIN CompanyIndustryList cil
    ON c.company_id = cil.company_id

LEFT JOIN CompanySpecialityList csl
    ON c.company_id = csl.company_id

LEFT JOIN CompanyJobStats cjs
    ON c.company_id = cjs.company_id;
GO


/* ============================================================
   VIEW 03: INDUSTRY DEMAND
   One row per industry.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_IndustryDemand
AS

SELECT
    i.industry_id,

    i.industry_name,

    COUNT_BIG(DISTINCT ji.job_id)
        AS total_job_postings,

    COUNT(DISTINCT p.company_id)
        AS companies_count,

    SUM(
        CASE
            WHEN p.remote_allowed = 1 THEN 1
            ELSE 0
        END
    ) AS remote_job_postings,

    SUM(
        CASE
            WHEN p.sponsored = 1 THEN 1
            ELSE 0
        END
    ) AS sponsored_job_postings,

    AVG(
        CAST(
            COALESCE(
                p.normalized_salary,
                p.med_salary,
                CASE
                    WHEN p.min_salary IS NOT NULL
                     AND p.max_salary IS NOT NULL
                    THEN (p.min_salary + p.max_salary) / 2.0
                    ELSE NULL
                END
            )
            AS DECIMAL(18,2)
        )
    ) AS average_estimated_salary

FROM core.industries i

LEFT JOIN core.job_industries ji
    ON i.industry_id = ji.industry_id

LEFT JOIN core.postings p
    ON ji.job_id = p.job_id

GROUP BY
    i.industry_id,
    i.industry_name;
GO


/* ============================================================
   VIEW 04: SKILL DEMAND
   One row per skill.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_SkillDemand
AS

SELECT
    s.skill_abr,

    s.skill_name,

    COUNT(DISTINCT js.job_id)
        AS total_job_postings

FROM core.skills s

LEFT JOIN core.job_skills js
    ON s.skill_abr = js.skill_abr

GROUP BY
    s.skill_abr,
    s.skill_name;
GO


/* ============================================================
   VIEW 05: JOB INDUSTRY DETAILS
   One row per job-industry relationship.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_JobIndustryDetails
AS

SELECT
    ji.job_industry_id,

    ji.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(c.name, p.company_name) AS company_name,

    ji.industry_id,

    i.industry_name,

    p.location,

    c.country,

    p.remote_allowed,

    p.normalized_salary,

    p.currency

FROM core.job_industries ji

INNER JOIN core.postings p
    ON ji.job_id = p.job_id

INNER JOIN core.industries i
    ON ji.industry_id = i.industry_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 06: JOB SKILL DETAILS
   One row per job-skill relationship.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_JobSkillDetails
AS

SELECT
    js.job_skill_id,

    js.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(c.name, p.company_name) AS company_name,

    js.skill_abr,

    s.skill_name,

    p.location,

    c.country,

    p.formatted_experience_level,

    p.formatted_work_type,

    p.remote_allowed,

    p.normalized_salary,

    p.currency

FROM core.job_skills js

INNER JOIN core.postings p
    ON js.job_id = p.job_id

INNER JOIN core.skills s
    ON js.skill_abr = s.skill_abr

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 07: SALARY ANALYSIS
   One row per salary record.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_SalaryAnalysis
AS

SELECT
    s.salary_id,

    s.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(c.name, p.company_name) AS company_name,

    c.country,

    p.location,

    s.min_salary,
    s.med_salary,
    s.max_salary,

    COALESCE(
        s.med_salary,

        CASE
            WHEN s.min_salary IS NOT NULL
             AND s.max_salary IS NOT NULL
            THEN (s.min_salary + s.max_salary) / 2.0
            ELSE NULL
        END,

        s.max_salary,
        s.min_salary
    ) AS estimated_salary,

    CASE
        WHEN s.min_salary IS NOT NULL
         AND s.max_salary IS NOT NULL
        THEN s.max_salary - s.min_salary
        ELSE NULL
    END AS salary_range,

    s.pay_period,
    s.currency,
    s.compensation_type,

    p.formatted_experience_level,
    p.formatted_work_type,

    p.remote_allowed

FROM core.salaries s

INNER JOIN core.postings p
    ON s.job_id = p.job_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 08: JOB BENEFITS
   One row per benefit record.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_JobBenefits
AS

SELECT
    b.benefit_id,

    b.job_id,

    p.title AS job_title,

    p.company_id,

    COALESCE(c.name, p.company_name) AS company_name,

    b.inferred,

    b.[type] AS benefit_type,

    p.location,

    c.country,

    p.formatted_experience_level,

    p.formatted_work_type

FROM core.benefits b

INNER JOIN core.postings p
    ON b.job_id = p.job_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 09: GEOGRAPHIC JOB DEMAND
   Aggregated by country, state, city and posting location.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_GeographicDemand
AS

SELECT
    COALESCE(c.country, N'Unknown') AS country,

    COALESCE(c.state, N'Unknown') AS state,

    COALESCE(c.city, N'Unknown') AS city,

    COALESCE(p.location, N'Unknown') AS job_location,

    COUNT_BIG(*) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS companies_count,

    SUM(
        CASE
            WHEN p.remote_allowed = 1 THEN 1
            ELSE 0
        END
    ) AS remote_job_postings,

    SUM(
        CASE
            WHEN p.sponsored = 1 THEN 1
            ELSE 0
        END
    ) AS sponsored_job_postings,

    AVG(
        CAST(
            COALESCE(
                p.normalized_salary,
                p.med_salary,
                CASE
                    WHEN p.min_salary IS NOT NULL
                     AND p.max_salary IS NOT NULL
                    THEN (p.min_salary + p.max_salary) / 2.0
                    ELSE NULL
                END
            )
            AS DECIMAL(18,2)
        )
    ) AS average_estimated_salary

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    COALESCE(c.country, N'Unknown'),
    COALESCE(c.state, N'Unknown'),
    COALESCE(c.city, N'Unknown'),
    COALESCE(p.location, N'Unknown');
GO


/* ============================================================
   VIEW 10: JOB POSTING PERFORMANCE
   Focus on views, applications and engagement.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_JobPostingPerformance
AS

SELECT
    p.job_id,

    p.title AS job_title,

    COALESCE(c.name, p.company_name) AS company_name,

    c.country,

    p.location,

    p.views,

    p.applies,

    CASE
        WHEN p.views > 0
        THEN CAST(
            100.0 * p.applies / NULLIF(p.views, 0)
            AS DECIMAL(10,2)
        )
        ELSE NULL
    END AS application_to_view_rate_pct,

    CASE
        WHEN p.views IS NULL THEN N'Unknown'
        WHEN p.views = 0 THEN N'No Views'
        WHEN p.views < 100 THEN N'Low Views'
        WHEN p.views < 1000 THEN N'Medium Views'
        ELSE N'High Views'
    END AS views_category,

    p.sponsored,

    p.remote_allowed,

    p.formatted_work_type,

    p.formatted_experience_level,

    p.listed_time_datetime_utc

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id;
GO


/* ============================================================
   VIEW 11: COMPANY INDUSTRY DETAILS
   One row per company-industry relationship.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_CompanyIndustryDetails
AS

SELECT
    ci.company_industry_id,

    ci.company_id,

    c.name AS company_name,

    ci.industry,

    c.country,

    c.state,

    c.city

FROM core.company_industries ci

INNER JOIN core.companies c
    ON ci.company_id = c.company_id;
GO


/* ============================================================
   VIEW 12: COMPANY SPECIALITY DETAILS
   One row per company-speciality relationship.
   ============================================================ */

CREATE OR ALTER VIEW analytics.vw_CompanySpecialityDetails
AS

SELECT
    cs.company_speciality_id,

    cs.company_id,

    c.name AS company_name,

    cs.speciality,

    c.country,

    c.state,

    c.city

FROM core.company_specialities cs

INNER JOIN core.companies c
    ON cs.company_id = c.company_id;
GO


/* ============================================================
   STEP 02: VALIDATE CREATED VIEWS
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

ORDER BY v.name;
GO


/* ============================================================
   STEP 03: VIEW COUNT SUMMARY
   ============================================================ */

SELECT
    COUNT(*) AS total_analytics_views,

    CASE
        WHEN COUNT(*) = 12
        THEN N'PASS'
        ELSE N'CHECK VIEW COUNT'
    END AS validation_status

FROM sys.views v

INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id

WHERE s.name = N'analytics';
GO


/* ============================================================
   STEP 04: DATA VALIDATION
   ============================================================ */

SELECT
    N'Job Overview' AS view_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_JobOverview

UNION ALL

SELECT
    N'Company Overview',
    COUNT_BIG(*)
FROM analytics.vw_CompanyOverview

UNION ALL

SELECT
    N'Industry Demand',
    COUNT_BIG(*)
FROM analytics.vw_IndustryDemand

UNION ALL

SELECT
    N'Skill Demand',
    COUNT_BIG(*)
FROM analytics.vw_SkillDemand

UNION ALL

SELECT
    N'Job Industry Details',
    COUNT_BIG(*)
FROM analytics.vw_JobIndustryDetails

UNION ALL

SELECT
    N'Job Skill Details',
    COUNT_BIG(*)
FROM analytics.vw_JobSkillDetails

UNION ALL

SELECT
    N'Salary Analysis',
    COUNT_BIG(*)
FROM analytics.vw_SalaryAnalysis

UNION ALL

SELECT
    N'Job Benefits',
    COUNT_BIG(*)
FROM analytics.vw_JobBenefits

UNION ALL

SELECT
    N'Geographic Demand',
    COUNT_BIG(*)
FROM analytics.vw_GeographicDemand

UNION ALL

SELECT
    N'Job Posting Performance',
    COUNT_BIG(*)
FROM analytics.vw_JobPostingPerformance

UNION ALL

SELECT
    N'Company Industry Details',
    COUNT_BIG(*)
FROM analytics.vw_CompanyIndustryDetails

UNION ALL

SELECT
    N'Company Speciality Details',
    COUNT_BIG(*)
FROM analytics.vw_CompanySpecialityDetails;
GO


/* ============================================================
   STEP 05: FINAL PAGE SUMMARY
   ============================================================ */

SELECT
    N'PAGE 05 - ANALYTICS VIEWS' AS page_name,

    COUNT(*) AS created_views,

    N'COMPLETED' AS execution_status

FROM sys.views v

INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id

WHERE s.name = N'analytics';
GO

PRINT '=============================================';
PRINT 'PAGE 05 ANALYTICS VIEWS COMPLETED';
PRINT '12 ANALYTICAL VIEWS CREATED';
PRINT 'CORE DATA WAS NOT MODIFIED';
PRINT 'READY FOR ANALYTICAL VALIDATION';
PRINT '=============================================';
GO

USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;

-- ==========================================
-- PAGE 05 FINAL VALIDATION
-- ==========================================

SELECT
    N'Analytics Views' AS validation_name,
    COUNT(*) AS actual_rows,
    12 AS expected_rows,
    CASE
        WHEN COUNT(*) = 12 THEN N'PASS'
        ELSE N'FAIL'
    END AS status
FROM sys.views v
INNER JOIN sys.schemas s
    ON v.schema_id = s.schema_id
WHERE s.name = N'analytics'

UNION ALL

SELECT
    N'Job Overview',
    COUNT_BIG(*),
    123849,
    CASE WHEN COUNT_BIG(*) = 123849
         THEN N'PASS' ELSE N'CHECK' END
FROM analytics.vw_JobOverview

UNION ALL

SELECT
    N'Company Overview',
    COUNT_BIG(*),
    24473,
    CASE WHEN COUNT_BIG(*) = 24473
         THEN N'PASS' ELSE N'CHECK' END
FROM analytics.vw_CompanyOverview

UNION ALL

SELECT
    N'Skill Demand',
    COUNT_BIG(*),
    35,
    CASE WHEN COUNT_BIG(*) = 35
         THEN N'PASS' ELSE N'CHECK' END
FROM analytics.vw_SkillDemand

UNION ALL

SELECT
    N'Job Skill Details',
    COUNT_BIG(*),
    205778,
    CASE WHEN COUNT_BIG(*) = 205778
         THEN N'PASS' ELSE N'CHECK' END
FROM analytics.vw_JobSkillDetails;

-- ==========================================
-- JOB SKILLS RECONCILIATION
-- ==========================================

SELECT
    (SELECT COUNT_BIG(*) FROM staging.job_skills)
        AS staging_rows,

    (SELECT COUNT_BIG(*) FROM core.job_skills)
        AS core_rows,

    (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan)
        AS exception_rows,

    (SELECT COUNT_BIG(*) FROM staging.job_skills)
    -
    (SELECT COUNT_BIG(*) FROM core.job_skills)
    -
    (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan)
        AS reconciliation_difference;

GO
