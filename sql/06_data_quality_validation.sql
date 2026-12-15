
/* ============================================================
   PROJECT  : LinkedIn Analytics
   DATABASE : LinkedInAnalyticsDB
   PAGE     : 06_DATA_QUALITY_Validation.sql

   PURPOSE:
   1. Validate source-to-core reconciliation.
   2. Validate exception records.
   3. Check missing and invalid values.
   4. Validate relationships.
   5. Validate analytical views.
   6. Review known source-data limitations.
   7. Produce a final data quality report.

   SOURCE:
   staging, core, exceptions, analytics

   IMPORTANT:
   - READ ONLY AUDIT.
   - No source data is modified.
   - No records are deleted.
   - No permanent tables are created.
   - Temporary report table is dropped at the end.
   ============================================================ */

USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;
GO


/* ============================================================
   STEP 01: TEMPORARY VALIDATION REPORT
   ============================================================ */

DROP TABLE IF EXISTS #DataQualityReport;

CREATE TABLE #DataQualityReport
(
    check_category NVARCHAR(100),
    check_name NVARCHAR(200),
    actual_value BIGINT,
    expected_value BIGINT NULL,
    status NVARCHAR(20),
    details NVARCHAR(500)
);


/* ============================================================
   STEP 02: SOURCE TO CORE RECONCILIATION
   ============================================================ */

INSERT INTO #DataQualityReport
SELECT
    N'Reconciliation',
    N'Companies',
    (SELECT COUNT_BIG(*) FROM core.companies),
    (SELECT COUNT_BIG(*) FROM staging.companies),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.companies) =
        (SELECT COUNT_BIG(*) FROM staging.companies)
        THEN N'PASS' ELSE N'FAIL' END,
    N'Staging rows compared with Core rows'

UNION ALL

SELECT
    N'Reconciliation',
    N'Industries',
    (SELECT COUNT_BIG(*) FROM core.industries),
    (SELECT COUNT_BIG(*) FROM staging.industries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.industries) =
        (SELECT COUNT_BIG(*) FROM staging.industries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'Staging rows compared with Core rows'

UNION ALL

SELECT
    N'Reconciliation',
    N'Skills',
    (SELECT COUNT_BIG(*) FROM core.skills),
    (SELECT COUNT_BIG(*) FROM staging.skills),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.skills) =
        (SELECT COUNT_BIG(*) FROM staging.skills)
        THEN N'PASS' ELSE N'FAIL' END,
    N'Staging rows compared with Core rows'

UNION ALL

SELECT
    N'Reconciliation',
    N'Postings',
    (SELECT COUNT_BIG(*) FROM core.postings),
    (SELECT COUNT_BIG(*) FROM staging.postings),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.postings) =
        (SELECT COUNT_BIG(*) FROM staging.postings)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All postings must remain in Core'

UNION ALL

SELECT
    N'Reconciliation',
    N'Employee Counts',
    (SELECT COUNT_BIG(*) FROM core.employee_counts),
    (SELECT COUNT_BIG(*) FROM staging.employee_counts),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.employee_counts) =
        (SELECT COUNT_BIG(*) FROM staging.employee_counts)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All employee snapshots must be preserved'

UNION ALL

SELECT
    N'Reconciliation',
    N'Company Industries',
    (SELECT COUNT_BIG(*) FROM core.company_industries),
    (SELECT COUNT_BIG(*) FROM staging.company_industries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.company_industries) =
        (SELECT COUNT_BIG(*) FROM staging.company_industries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'Company-industry relationships'

UNION ALL

SELECT
    N'Reconciliation',
    N'Company Specialities',
    (SELECT COUNT_BIG(*) FROM core.company_specialities),
    (SELECT COUNT_BIG(*) FROM staging.company_specialities),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.company_specialities) =
        (SELECT COUNT_BIG(*) FROM staging.company_specialities)
        THEN N'PASS' ELSE N'FAIL' END,
    N'Company-speciality relationships'

UNION ALL

SELECT
    N'Reconciliation',
    N'Benefits Core + Exceptions',
    (SELECT COUNT_BIG(*) FROM core.benefits)
    + (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan),
    (SELECT COUNT_BIG(*) FROM staging.benefits),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.benefits)
        + (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan)
        =
        (SELECT COUNT_BIG(*) FROM staging.benefits)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All benefits must be accounted for'

UNION ALL

SELECT
    N'Reconciliation',
    N'Job Industries Core + Exceptions',
    (SELECT COUNT_BIG(*) FROM core.job_industries)
    + (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan),
    (SELECT COUNT_BIG(*) FROM staging.job_industries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.job_industries)
        + (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan)
        =
        (SELECT COUNT_BIG(*) FROM staging.job_industries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All job-industry relationships must be accounted for'

UNION ALL

SELECT
    N'Reconciliation',
    N'Job Skills Core + Exceptions',
    (SELECT COUNT_BIG(*) FROM core.job_skills)
    + (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan),
    (SELECT COUNT_BIG(*) FROM staging.job_skills),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.job_skills)
        + (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan)
        =
        (SELECT COUNT_BIG(*) FROM staging.job_skills)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All job-skill relationships must be accounted for'

UNION ALL

SELECT
    N'Reconciliation',
    N'Salaries Core + Exceptions',
    (SELECT COUNT_BIG(*) FROM core.salaries)
    + (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan),
    (SELECT COUNT_BIG(*) FROM staging.salaries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM core.salaries)
        + (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan)
        =
        (SELECT COUNT_BIG(*) FROM staging.salaries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'All salary records must be accounted for';


/* ============================================================
   STEP 03: DATA QUALITY CHECKS
   ============================================================ */

INSERT INTO #DataQualityReport
SELECT
    N'Data Quality',
    N'Companies Missing ID',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core companies with NULL company_id'
FROM core.companies
WHERE company_id IS NULL

UNION ALL

SELECT
    N'Data Quality',
    N'Companies Missing Name',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Companies without a name; source data limitation'
FROM core.companies
WHERE name IS NULL OR LTRIM(RTRIM(name)) = N''

UNION ALL

SELECT
    N'Data Quality',
    N'Postings Missing Job ID',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core postings with NULL job_id'
FROM core.postings
WHERE job_id IS NULL

UNION ALL

SELECT
    N'Data Quality',
    N'Postings Missing Job Title',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Postings without a title'
FROM core.postings
WHERE title IS NULL OR LTRIM(RTRIM(title)) = N''

UNION ALL

SELECT
    N'Data Quality',
    N'Industries Missing Name',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Industries without a name; source data limitation'
FROM core.industries
WHERE industry_name IS NULL
   OR LTRIM(RTRIM(industry_name)) = N''

UNION ALL

SELECT
    N'Data Quality',
    N'Skills Missing Name',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Skills without a name'
FROM core.skills
WHERE skill_name IS NULL
   OR LTRIM(RTRIM(skill_name)) = N''

UNION ALL

SELECT
    N'Data Quality',
    N'Postings Negative Views',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Negative views values'
FROM core.postings
WHERE views < 0

UNION ALL

SELECT
    N'Data Quality',
    N'Postings Negative Applies',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Negative applications values'
FROM core.postings
WHERE applies < 0

UNION ALL

SELECT
    N'Data Quality',
    N'Negative Salary Values',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Negative salary values in Core salaries'
FROM core.salaries
WHERE min_salary < 0
   OR med_salary < 0
   OR max_salary < 0

UNION ALL

SELECT
    N'Data Quality',
    N'Salary Minimum Greater Than Maximum',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Salary records where minimum exceeds maximum'
FROM core.salaries
WHERE min_salary IS NOT NULL
  AND max_salary IS NOT NULL
  AND min_salary > max_salary

UNION ALL

SELECT
    N'Data Quality',
    N'Median Outside Salary Range',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'CHECK' END,
    N'Median salary outside available minimum and maximum'
FROM core.salaries
WHERE min_salary IS NOT NULL
  AND med_salary IS NOT NULL
  AND max_salary IS NOT NULL
  AND
  (
      med_salary < min_salary
      OR med_salary > max_salary
  );


/* ============================================================
   STEP 04: RELATIONSHIP VALIDATION
   ============================================================ */

INSERT INTO #DataQualityReport
SELECT
    N'Relationships',
    N'Job Skills Missing Posting',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core job skills without a matching posting'
FROM core.job_skills js
LEFT JOIN core.postings p
    ON js.job_id = p.job_id
WHERE p.job_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Job Skills Missing Skill',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core job skills without a matching skill'
FROM core.job_skills js
LEFT JOIN core.skills s
    ON js.skill_abr = s.skill_abr
WHERE s.skill_abr IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Job Industries Missing Posting',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core job industries without a matching posting'
FROM core.job_industries ji
LEFT JOIN core.postings p
    ON ji.job_id = p.job_id
WHERE p.job_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Job Industries Missing Industry',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core job industries without a matching industry'
FROM core.job_industries ji
LEFT JOIN core.industries i
    ON ji.industry_id = i.industry_id
WHERE i.industry_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Benefits Missing Posting',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core benefits without a matching posting'
FROM core.benefits b
LEFT JOIN core.postings p
    ON b.job_id = p.job_id
WHERE p.job_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Salaries Missing Posting',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Core salaries without a matching posting'
FROM core.salaries s
LEFT JOIN core.postings p
    ON s.job_id = p.job_id
WHERE p.job_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Company Industries Missing Company',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Company-industry records without a matching company'
FROM core.company_industries ci
LEFT JOIN core.companies c
    ON ci.company_id = c.company_id
WHERE c.company_id IS NULL

UNION ALL

SELECT
    N'Relationships',
    N'Company Specialities Missing Company',
    COUNT_BIG(*),
    0,
    CASE WHEN COUNT_BIG(*) = 0
         THEN N'PASS' ELSE N'FAIL' END,
    N'Company-speciality records without a matching company'
FROM core.company_specialities cs
LEFT JOIN core.companies c
    ON cs.company_id = c.company_id
WHERE c.company_id IS NULL;


/* ============================================================
   STEP 05: POSTINGS COMPANY MATCH AUDIT
   Informational checks - not automatic failures.
   ============================================================ */

INSERT INTO #DataQualityReport
SELECT
    N'Company Matching',
    N'Postings With Missing Company ID',
    COUNT_BIG(*),
    NULL,
    N'INFO',
    N'Postings where company_id is NULL'
FROM core.postings
WHERE company_id IS NULL

UNION ALL

SELECT
    N'Company Matching',
    N'Postings With Unmatched Company ID',
    COUNT_BIG(*),
    NULL,
    N'INFO',
    N'Non-NULL company IDs without a matching company'
FROM core.postings p
LEFT JOIN core.companies c
    ON p.company_id = c.company_id
WHERE p.company_id IS NOT NULL
  AND c.company_id IS NULL;


/* ============================================================
   STEP 06: ANALYTICS VIEW VALIDATION
   ============================================================ */

INSERT INTO #DataQualityReport
SELECT
    N'Analytics Views',
    N'Job Overview',
    (SELECT COUNT_BIG(*) FROM analytics.vw_JobOverview),
    (SELECT COUNT_BIG(*) FROM core.postings),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_JobOverview) =
        (SELECT COUNT_BIG(*) FROM core.postings)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per posting'

UNION ALL

SELECT
    N'Analytics Views',
    N'Company Overview',
    (SELECT COUNT_BIG(*) FROM analytics.vw_CompanyOverview),
    (SELECT COUNT_BIG(*) FROM core.companies),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_CompanyOverview) =
        (SELECT COUNT_BIG(*) FROM core.companies)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per company'

UNION ALL

SELECT
    N'Analytics Views',
    N'Industry Demand',
    (SELECT COUNT_BIG(*) FROM analytics.vw_IndustryDemand),
    (SELECT COUNT_BIG(*) FROM core.industries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_IndustryDemand) =
        (SELECT COUNT_BIG(*) FROM core.industries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per industry'

UNION ALL

SELECT
    N'Analytics Views',
    N'Skill Demand',
    (SELECT COUNT_BIG(*) FROM analytics.vw_SkillDemand),
    (SELECT COUNT_BIG(*) FROM core.skills),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_SkillDemand) =
        (SELECT COUNT_BIG(*) FROM core.skills)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per skill'

UNION ALL

SELECT
    N'Analytics Views',
    N'Job Skill Details',
    (SELECT COUNT_BIG(*) FROM analytics.vw_JobSkillDetails),
    (SELECT COUNT_BIG(*) FROM core.job_skills),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_JobSkillDetails) =
        (SELECT COUNT_BIG(*) FROM core.job_skills)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per valid job-skill relationship'

UNION ALL

SELECT
    N'Analytics Views',
    N'Job Industry Details',
    (SELECT COUNT_BIG(*) FROM analytics.vw_JobIndustryDetails),
    (SELECT COUNT_BIG(*) FROM core.job_industries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_JobIndustryDetails) =
        (SELECT COUNT_BIG(*) FROM core.job_industries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per valid job-industry relationship'

UNION ALL

SELECT
    N'Analytics Views',
    N'Salary Analysis',
    (SELECT COUNT_BIG(*) FROM analytics.vw_SalaryAnalysis),
    (SELECT COUNT_BIG(*) FROM core.salaries),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_SalaryAnalysis) =
        (SELECT COUNT_BIG(*) FROM core.salaries)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per valid salary record'

UNION ALL

SELECT
    N'Analytics Views',
    N'Job Benefits',
    (SELECT COUNT_BIG(*) FROM analytics.vw_JobBenefits),
    (SELECT COUNT_BIG(*) FROM core.benefits),
    CASE WHEN
        (SELECT COUNT_BIG(*) FROM analytics.vw_JobBenefits) =
        (SELECT COUNT_BIG(*) FROM core.benefits)
        THEN N'PASS' ELSE N'FAIL' END,
    N'One row per valid benefit record';


/* ============================================================
   STEP 07: DETAILED SOURCE DATA LIMITATIONS
   ============================================================ */

-- Companies without names
SELECT
    company_id,
    name,
    country,
    state,
    city
FROM core.companies
WHERE name IS NULL
   OR LTRIM(RTRIM(name)) = N''
ORDER BY company_id;


-- Industries without names
SELECT
    industry_id,
    industry_name
FROM core.industries
WHERE industry_name IS NULL
   OR LTRIM(RTRIM(industry_name)) = N''
ORDER BY industry_id;


-- Postings without company ID
SELECT
    COUNT_BIG(*) AS postings_missing_company_id
FROM core.postings
WHERE company_id IS NULL;


-- Postings with unmatched company ID
SELECT
    COUNT_BIG(*) AS postings_unmatched_company_id
FROM core.postings p
LEFT JOIN core.companies c
    ON p.company_id = c.company_id
WHERE p.company_id IS NOT NULL
  AND c.company_id IS NULL;


/* ============================================================
   STEP 08: FINAL DETAILED VALIDATION REPORT
   ============================================================ */

SELECT
    check_category,
    check_name,
    actual_value,
    expected_value,
    status,
    details
FROM #DataQualityReport
ORDER BY
    CASE status
        WHEN N'FAIL' THEN 1
        WHEN N'CHECK' THEN 2
        WHEN N'PASS' THEN 3
        ELSE 4
    END,
    check_category,
    check_name;


/* ============================================================
   STEP 09: FINAL STATUS SUMMARY
   ============================================================ */

SELECT
    COUNT_BIG(*) AS total_checks,

    SUM(CASE WHEN status = N'PASS'
        THEN 1 ELSE 0 END) AS passed_checks,

    SUM(CASE WHEN status = N'FAIL'
        THEN 1 ELSE 0 END) AS failed_checks,

    SUM(CASE WHEN status = N'CHECK'
        THEN 1 ELSE 0 END) AS checks_requiring_review,

    SUM(CASE WHEN status = N'INFO'
        THEN 1 ELSE 0 END) AS informational_checks,

    CASE
        WHEN SUM(CASE WHEN status = N'FAIL'
                      THEN 1 ELSE 0 END) > 0
        THEN N'FAIL - REVIEW REQUIRED'

        WHEN SUM(CASE WHEN status = N'CHECK'
                      THEN 1 ELSE 0 END) > 0
        THEN N'PASS WITH DATA QUALITY NOTES'

        ELSE N'PASS'
    END AS final_status

FROM #DataQualityReport;


/* ============================================================
   STEP 10: CLEAN TEMPORARY REPORT
   ============================================================ */

DROP TABLE IF EXISTS #DataQualityReport;

PRINT '=============================================';
PRINT 'PAGE 06 DATA QUALITY VALIDATION COMPLETED';
PRINT 'DATA RECONCILIATION CHECKED';
PRINT 'RELATIONSHIPS VALIDATED';
PRINT 'ANALYTICS VIEWS VALIDATED';
PRINT 'SOURCE DATA LIMITATIONS DOCUMENTED';
PRINT 'NO PERMANENT DATA WAS MODIFIED';
PRINT '=============================================';
GO
