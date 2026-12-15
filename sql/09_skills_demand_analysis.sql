
/* =========================================================
   PROJECT: LinkedIn Analytics
   DATABASE: LinkedInAnalyticsDB
   PAGE: 09_MARKET_INTELLIGENCE_Skills_Demand.sql

   PURPOSE:
   1. Overall Skill Market Demand.
   2. Skills Demand by Experience Level.
   3. Skills Demand by Work Type.
   4. Skills Demand by Industry.
   5. Company Skills Demand.

   IMPORTANT:
   - Analytics Views only.
   - CORE tables are read-only.
   - No changes to RAW, STAGING, or CORE.
   - COUNT(DISTINCT job_id) avoids duplicate job counting.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO


/* =========================================================
   VIEW 1: SKILL MARKET OVERVIEW
   Overall demand for each skill.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SkillMarketOverview
AS
SELECT
    s.skill_abr,
    s.skill_name,

    COUNT(DISTINCT js.job_id) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

    COUNT(DISTINCT ji.industry_id) AS total_industries,

    COUNT(DISTINCT
        CASE
            WHEN p.remote_allowed = 1 THEN p.job_id
        END
    ) AS remote_job_postings,

    COUNT(DISTINCT
        CASE
            WHEN p.sponsored = 1 THEN p.job_id
        END
    ) AS sponsored_job_postings

FROM core.skills s

LEFT JOIN core.job_skills js
    ON s.skill_abr = js.skill_abr

LEFT JOIN core.postings p
    ON js.job_id = p.job_id

LEFT JOIN core.job_industries ji
    ON p.job_id = ji.job_id

GROUP BY
    s.skill_abr,
    s.skill_name;
GO


/* =========================================================
   VIEW 2: SKILL DEMAND BY EXPERIENCE LEVEL
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SkillDemandByExperience
AS
SELECT
    s.skill_abr,
    s.skill_name,

    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_experience_level)), ''),
        'Unknown'
    ) AS experience_level,

    COUNT(DISTINCT p.job_id) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

    COUNT(DISTINCT
        CASE
            WHEN p.remote_allowed = 1 THEN p.job_id
        END
    ) AS remote_job_postings,

    COUNT(DISTINCT
        CASE
            WHEN p.sponsored = 1 THEN p.job_id
        END
    ) AS sponsored_job_postings

FROM core.job_skills js

INNER JOIN core.skills s
    ON js.skill_abr = s.skill_abr

INNER JOIN core.postings p
    ON js.job_id = p.job_id

GROUP BY
    s.skill_abr,
    s.skill_name,
    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_experience_level)), ''),
        'Unknown'
    );
GO


/* =========================================================
   VIEW 3: SKILL DEMAND BY WORK TYPE
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SkillDemandByWorkType
AS
SELECT
    s.skill_abr,
    s.skill_name,

    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_work_type)), ''),
        'Unknown'
    ) AS work_type,

    COUNT(DISTINCT p.job_id) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies,

    COUNT(DISTINCT
        CASE
            WHEN p.remote_allowed = 1 THEN p.job_id
        END
    ) AS remote_job_postings,

    COUNT(DISTINCT
        CASE
            WHEN p.sponsored = 1 THEN p.job_id
        END
    ) AS sponsored_job_postings

FROM core.job_skills js

INNER JOIN core.skills s
    ON js.skill_abr = s.skill_abr

INNER JOIN core.postings p
    ON js.job_id = p.job_id

GROUP BY
    s.skill_abr,
    s.skill_name,
    COALESCE(
        NULLIF(LTRIM(RTRIM(p.formatted_work_type)), ''),
        'Unknown'
    );
GO


/* =========================================================
   VIEW 4: SKILL DEMAND BY INDUSTRY
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_SkillDemandByIndustry
AS
SELECT
    s.skill_abr,
    s.skill_name,

    i.industry_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(i.industry_name)), ''),
        'Unknown Industry'
    ) AS industry_name,

    COUNT(DISTINCT p.job_id) AS total_job_postings,

    COUNT(DISTINCT p.company_id) AS total_companies

FROM core.job_skills js

INNER JOIN core.skills s
    ON js.skill_abr = s.skill_abr

INNER JOIN core.postings p
    ON js.job_id = p.job_id

INNER JOIN core.job_industries ji
    ON p.job_id = ji.job_id

INNER JOIN core.industries i
    ON ji.industry_id = i.industry_id

GROUP BY
    s.skill_abr,
    s.skill_name,
    i.industry_id,
    COALESCE(
        NULLIF(LTRIM(RTRIM(i.industry_name)), ''),
        'Unknown Industry'
    );
GO


/* =========================================================
   VIEW 5: COMPANY SKILLS DEMAND
   Skills requested by each company.
   ========================================================= */

CREATE OR ALTER VIEW analytics.vw_CompanySkillDemand
AS
SELECT
    p.company_id,

    COALESCE(
        NULLIF(LTRIM(RTRIM(c.name)), ''),
        NULLIF(MAX(p.company_name), ''),
        'Unknown Company'
    ) AS company_name,

    s.skill_abr,
    s.skill_name,

    COUNT(DISTINCT p.job_id) AS total_job_postings,

    COUNT(DISTINCT
        CASE
            WHEN p.remote_allowed = 1 THEN p.job_id
        END
    ) AS remote_job_postings,

    COUNT(DISTINCT
        CASE
            WHEN p.sponsored = 1 THEN p.job_id
        END
    ) AS sponsored_job_postings

FROM core.job_skills js

INNER JOIN core.skills s
    ON js.skill_abr = s.skill_abr

INNER JOIN core.postings p
    ON js.job_id = p.job_id

LEFT JOIN core.companies c
    ON p.company_id = c.company_id

GROUP BY
    p.company_id,
    c.name,
    s.skill_abr,
    s.skill_name;
GO


/* =========================================================
   VALIDATION 1: CREATED VIEWS
   Expected = 5
   ========================================================= */

SELECT
    sc.name AS schema_name,
    v.name AS view_name

FROM sys.views v

INNER JOIN sys.schemas sc
    ON v.schema_id = sc.schema_id

WHERE sc.name = 'analytics'
  AND v.name IN
  (
      'vw_SkillMarketOverview',
      'vw_SkillDemandByExperience',
      'vw_SkillDemandByWorkType',
      'vw_SkillDemandByIndustry',
      'vw_CompanySkillDemand'
  )

ORDER BY v.name;


SELECT
    COUNT(*) AS created_views,

    CASE
        WHEN COUNT(*) = 5 THEN 'PASS'
        ELSE 'CHECK'
    END AS validation_status

FROM sys.views v

INNER JOIN sys.schemas sc
    ON v.schema_id = sc.schema_id

WHERE sc.name = 'analytics'
  AND v.name IN
  (
      'vw_SkillMarketOverview',
      'vw_SkillDemandByExperience',
      'vw_SkillDemandByWorkType',
      'vw_SkillDemandByIndustry',
      'vw_CompanySkillDemand'
  );
GO


/* =========================================================
   VALIDATION 2: ROW COUNTS
   ========================================================= */

SELECT
    'Skill Market Overview' AS analysis_name,
    COUNT_BIG(*) AS total_rows
FROM analytics.vw_SkillMarketOverview

UNION ALL

SELECT
    'Skill Demand By Experience',
    COUNT_BIG(*)
FROM analytics.vw_SkillDemandByExperience

UNION ALL

SELECT
    'Skill Demand By Work Type',
    COUNT_BIG(*)
FROM analytics.vw_SkillDemandByWorkType

UNION ALL

SELECT
    'Skill Demand By Industry',
    COUNT_BIG(*)
FROM analytics.vw_SkillDemandByIndustry

UNION ALL

SELECT
    'Company Skill Demand',
    COUNT_BIG(*)
FROM analytics.vw_CompanySkillDemand;
GO


/* =========================================================
   VALIDATION 3: TOP 20 MOST DEMANDED SKILLS
   ========================================================= */

SELECT TOP 20
    skill_abr,
    skill_name,
    total_job_postings,
    total_companies,
    total_industries,
    remote_job_postings,
    sponsored_job_postings

FROM analytics.vw_SkillMarketOverview

ORDER BY total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 4: SKILLS BY EXPERIENCE LEVEL
   ========================================================= */

SELECT TOP 30
    skill_name,
    experience_level,
    total_job_postings,
    total_companies

FROM analytics.vw_SkillDemandByExperience

ORDER BY
    total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 5: SKILLS BY WORK TYPE
   ========================================================= */

SELECT TOP 30
    skill_name,
    work_type,
    total_job_postings,
    total_companies

FROM analytics.vw_SkillDemandByWorkType

ORDER BY
    total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 6: SKILLS BY INDUSTRY
   ========================================================= */

SELECT TOP 30
    skill_name,
    industry_name,
    total_job_postings,
    total_companies

FROM analytics.vw_SkillDemandByIndustry

ORDER BY
    total_job_postings DESC;
GO


/* =========================================================
   VALIDATION 7: COMPANY SKILLS DEMAND
   ========================================================= */

SELECT TOP 30
    company_id,
    company_name,
    skill_name,
    total_job_postings,
    remote_job_postings

FROM analytics.vw_CompanySkillDemand

ORDER BY
    total_job_postings DESC;
GO


/* =========================================================
   PAGE 09 FINAL STATUS
   ========================================================= */

PRINT 'PAGE 09 - MARKET INTELLIGENCE & SKILLS DEMAND COMPLETED';
GO
