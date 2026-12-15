
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 12_COMPANY_Industry_Deep_Dive.sql

   PURPOSE:
   1. Company Hiring Profile.
   2. Company Hiring by Work Type.
   3. Company Industry Landscape.
   4. Industry Hiring Profile.
   5. Industry Salary Profile.
   6. Company Benefits Profile.

   DESIGN:
   - Analytics views only.
   - CORE tables are read-only.
   - Prevents duplication from bridge relationships.
   - Preserves unknown company and industry labels.
   - Keeps salary currencies and pay periods separate.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: COMPANY HIRING PROFILE
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CompanyHiringProfile
AS
SELECT
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ) AS company_name,

    COALESCE(c.country, 'Unknown Country') AS country,
    COALESCE(c.state, 'Unknown State') AS state,
    COALESCE(c.city, 'Unknown City') AS city,

    c.company_size,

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
        WHEN p.remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN p.sponsored = 1 THEN 1 ELSE 0
    END) AS sponsored_job_postings,

    COUNT(DISTINCT sj.job_id) AS jobs_with_salary

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

LEFT JOIN
(
    SELECT DISTINCT job_id
    FROM core.salaries
) sj
    ON p.job_id = sj.job_id

GROUP BY
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ),

    COALESCE(c.country, 'Unknown Country'),
    COALESCE(c.state, 'Unknown State'),
    COALESCE(c.city, 'Unknown City'),

    c.company_size;
GO


/* =========================================================
   VIEW 2: COMPANY HIRING BY WORK TYPE
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CompanyHiringByWorkType
AS
SELECT
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ) AS company_name,

    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_work_type)), ''),
        'Unknown'
    ) AS work_type,

    COUNT_BIG(*) AS total_job_postings,

    SUM(COALESCE(p.views, 0)) AS total_views,

    SUM(COALESCE(p.applies, 0)) AS total_applications,

    SUM(CASE
        WHEN p.remote_allowed = 1 THEN 1 ELSE 0
    END) AS remote_job_postings,

    SUM(CASE
        WHEN p.remote_allowed = 0 THEN 1 ELSE 0
    END) AS non_remote_job_postings

FROM core.postings p

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ),

    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_work_type)), ''),
        'Unknown'
    );
GO


/* =========================================================
   VIEW 3: COMPANY INDUSTRY LANDSCAPE

   Aggregate company postings BEFORE joining industries.
   Prevents duplicated views and applications.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CompanyIndustryLandscape
AS
WITH CompanyIndustryBase AS
(
    SELECT DISTINCT
        company_id,

        COALESCE(
            NULLIF(LTRIM(RTRIM(industry)), ''),
            'Unknown Industry'
        ) AS company_industry

    FROM core.company_industries
),
CompanyMetrics AS
(
    SELECT
        company_id,

        COUNT_BIG(*) AS total_job_postings,

        SUM(COALESCE(views, 0)) AS total_views,

        SUM(COALESCE(applies, 0)) AS total_applications

    FROM core.postings

    WHERE company_id IS NOT NULL

    GROUP BY company_id
)
SELECT
    ci.company_industry,

    COUNT(DISTINCT ci.company_id) AS total_companies,

    SUM(COALESCE(cm.total_job_postings, 0))
        AS total_job_postings,

    SUM(COALESCE(cm.total_views, 0))
        AS total_views,

    SUM(COALESCE(cm.total_applications, 0))
        AS total_applications

FROM CompanyIndustryBase ci

LEFT JOIN CompanyMetrics cm
    ON ci.company_id = cm.company_id

GROUP BY
    ci.company_industry;
GO


/* =========================================================
   VIEW 4: INDUSTRY HIRING PROFILE

   Uses distinct job-industry relationships.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_IndustryHiringProfile
AS
WITH JobIndustryBase AS
(
    SELECT DISTINCT
        job_id,
        industry_id

    FROM core.job_industries
)
SELECT
    ji.industry_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(i.industry_name)), ''),
        'Unknown Industry'
    ) AS industry_name,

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

FROM JobIndustryBase ji

INNER JOIN core.postings p
    ON ji.job_id = p.job_id

LEFT JOIN core.industries i
    ON ji.industry_id = i.industry_id

GROUP BY
    ji.industry_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(i.industry_name)), ''),
        'Unknown Industry'
    );
GO


/* =========================================================
   VIEW 5: INDUSTRY SALARY PROFILE

   Currency and pay period remain separate.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_IndustrySalaryProfile
AS
WITH JobIndustryBase AS
(
    SELECT DISTINCT
        job_id,
        industry_id

    FROM core.job_industries
),
SalaryIndustryBase AS
(
    SELECT
        ji.industry_id,

        COALESCE(
            NULLIF(LTRIM(RTRIM(i.industry_name)), ''),
            'Unknown Industry'
        ) AS industry_name,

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

    FROM JobIndustryBase ji

    INNER JOIN core.salaries s
        ON ji.job_id = s.job_id

    LEFT JOIN core.industries i
        ON ji.industry_id = i.industry_id
)
SELECT
    industry_id,
    industry_name,

    currency,
    pay_period,
    compensation_type,

    COUNT_BIG(*) AS total_salary_records,

    COUNT(DISTINCT job_id) AS total_jobs,

    AVG(reference_salary) AS average_reference_salary,

    AVG(min_salary) AS average_min_salary,

    AVG(med_salary) AS average_median_salary,

    AVG(max_salary) AS average_max_salary

FROM SalaryIndustryBase

GROUP BY
    industry_id,
    industry_name,
    currency,
    pay_period,
    compensation_type;
GO


/* =========================================================
   VIEW 6: COMPANY BENEFITS PROFILE
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CompanyBenefitsProfile
AS
SELECT
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ) AS company_name,

    COALESCE(
        NULLIF(LTRIM(RTRIM(b.type)), ''),
        'Unknown Benefit'
    ) AS benefit_type,

    COUNT_BIG(*) AS total_benefit_records,

    COUNT(DISTINCT p.job_id) AS jobs_offering_benefit,

    SUM(CASE
        WHEN b.inferred = 1 THEN 1 ELSE 0
    END) AS inferred_benefit_records,

    SUM(CASE
        WHEN b.inferred = 0 THEN 1 ELSE 0
    END) AS explicitly_listed_benefit_records

FROM core.benefits b

INNER JOIN core.postings p
    ON b.job_id = p.job_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        'Unknown Company'
    ),

    COALESCE(
        NULLIF(LTRIM(RTRIM(b.type)), ''),
        'Unknown Benefit'
    );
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
    'vw_CompanyHiringProfile',
    'vw_CompanyHiringByWorkType',
    'vw_CompanyIndustryLandscape',
    'vw_IndustryHiringProfile',
    'vw_IndustrySalaryProfile',
    'vw_CompanyBenefitsProfile'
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
    'vw_CompanyHiringProfile',
    'vw_CompanyHiringByWorkType',
    'vw_CompanyIndustryLandscape',
    'vw_IndustryHiringProfile',
    'vw_IndustrySalaryProfile',
    'vw_CompanyBenefitsProfile'
);
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Company Hiring Profile' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_CompanyHiringProfile

UNION ALL

SELECT
    'Company Hiring By Work Type',
    COUNT_BIG(*)
FROM analytics.vw_CompanyHiringByWorkType

UNION ALL

SELECT
    'Company Industry Landscape',
    COUNT_BIG(*)
FROM analytics.vw_CompanyIndustryLandscape

UNION ALL

SELECT
    'Industry Hiring Profile',
    COUNT_BIG(*)
FROM analytics.vw_IndustryHiringProfile

UNION ALL

SELECT
    'Industry Salary Profile',
    COUNT_BIG(*)
FROM analytics.vw_IndustrySalaryProfile

UNION ALL

SELECT
    'Company Benefits Profile',
    COUNT_BIG(*)
FROM analytics.vw_CompanyBenefitsProfile;
GO


/* =========================================================
   VALIDATION 3: TOP COMPANIES BY JOB POSTINGS
   ========================================================= */

SELECT TOP 30
    company_id,
    company_name,
    country,
    state,
    city,
    company_size,
    total_job_postings,
    total_views,
    total_applications,
    application_to_view_rate_pct,
    remote_job_postings,
    jobs_with_salary

FROM analytics.vw_CompanyHiringProfile

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 4: COMPANY HIRING BY WORK TYPE
   ========================================================= */

SELECT TOP 50
    company_name,
    work_type,
    total_job_postings,
    total_views,
    total_applications,
    remote_job_postings,
    non_remote_job_postings

FROM analytics.vw_CompanyHiringByWorkType

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 5: COMPANY INDUSTRY LANDSCAPE
   ========================================================= */

SELECT TOP 30
    company_industry,
    total_companies,
    total_job_postings,
    total_views,
    total_applications

FROM analytics.vw_CompanyIndustryLandscape

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 6: INDUSTRY HIRING PROFILE
   ========================================================= */

SELECT TOP 30
    industry_id,
    industry_name,
    total_job_postings,
    total_companies,
    total_views,
    total_applications,
    application_to_view_rate_pct,
    remote_job_postings

FROM analytics.vw_IndustryHiringProfile

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 7: INDUSTRY SALARY PROFILE
   ========================================================= */

SELECT TOP 30
    industry_id,
    industry_name,
    currency,
    pay_period,
    compensation_type,
    total_salary_records,
    total_jobs,
    average_reference_salary,
    average_median_salary

FROM analytics.vw_IndustrySalaryProfile

ORDER BY total_salary_records DESC;
GO


/* =========================================================
   VALIDATION 8: COMPANY BENEFITS PROFILE
   ========================================================= */

SELECT TOP 50
    company_name,
    benefit_type,
    total_benefit_records,
    jobs_offering_benefit,
    inferred_benefit_records,
    explicitly_listed_benefit_records

FROM analytics.vw_CompanyBenefitsProfile

ORDER BY total_benefit_records DESC;
GO


/* =========================================================
   PAGE 12 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 12 - COMPANY & INDUSTRY DEEP DIVE COMPLETED';
GO
